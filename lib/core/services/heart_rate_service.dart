import 'dart:async';
import 'dart:math';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import '../utils/data_sanitizer.dart';

class SensorValue {
  final DateTime time;
  final double value;
  SensorValue(this.time, this.value);
}

class HeartRateService {
  CameraController? _controller;
  bool _isProcessing = false;
  final List<SensorValue> _signalBuffer = [];
  final List<double> _bpmHistory = [];
  
  // Callback for real-time visualization and status
  Function(double signalValue, String status)? onUpdate;
  Function(int bpm)? onFinished;
  Function(String error)? onError;

  bool get isInitialized => _controller != null && _controller!.value.isInitialized;
  CameraController? get controller => _controller;

  Future<void> initCamera(List<CameraDescription> cameras) async {
    if (cameras.isEmpty) {
        onError?.call("No camera found");
        return;
    }

    // Attempt to find back camera
    CameraDescription backCamera = cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
    );

    _controller = CameraController(
      backCamera,
      ResolutionPreset.low, // Low resolution is enough for PPG and saves CPU
      enableAudio: false,
      imageFormatGroup: kIsWeb ? ImageFormatGroup.unknown : (defaultTargetPlatform == TargetPlatform.android ? ImageFormatGroup.yuv420 : ImageFormatGroup.bgra8888),
    );

    try {
      await _controller!.initialize();
      await _controller!.setFlashMode(FlashMode.torch);
      await _controller!.setExposureMode(ExposureMode.locked);
      await _controller!.setFocusMode(FocusMode.locked);
    } catch (e) {
      onError?.call("Camera initialization failed: $e");
    }
  }

  void startProcessing() {
    if (_controller == null || !_controller!.value.isInitialized) return;
    
    _signalBuffer.clear();
    _bpmHistory.clear();
    _isProcessing = true;
    
    _controller!.startImageStream((CameraImage image) {
      if (!_isProcessing) return;
      _processImage(image);
    });
  }

  void _processImage(CameraImage image) {
    // 1. Extract ROI (Center 50x50)
    final int width = image.width;
    final int height = image.height;
    final int roiSize = 50;
    
    final int startX = (width - roiSize) ~/ 2;
    final int startY = (height - roiSize) ~/ 2;

    double totalR = 0;
    double totalG = 0;
    double totalB = 0;
    int pixelCount = 0;

    // Handle different formats
    if (image.format.group == ImageFormatGroup.yuv420) {
      // Android YUV
      final planeY = image.planes[0].bytes;
      final planeU = image.planes[1].bytes;
      final planeV = image.planes[2].bytes;
      
      final int uvRowStride = image.planes[1].bytesPerRow;
      final int uvPixelStride = image.planes[1].bytesPerPixel!;

      for (int y = startY; y < startY + roiSize; y++) {
        for (int x = startX; x < startX + roiSize; x++) {
          final int yIndex = y * width + x;
          final int uvIndex = (y ~/ 2) * uvRowStride + (x ~/ 2) * uvPixelStride;

          final int yp = planeY[yIndex];
          final int up = planeU[uvIndex];
          final int vp = planeV[uvIndex];

          // YUV to RGB Conversion
          double r = yp + 1.402 * (vp - 128);
          double g = yp - 0.344136 * (up - 128) - 0.714136 * (vp - 128);
          double b = yp + 1.772 * (up - 128);
          
          totalR += r.clamp(0, 255);
          totalG += g.clamp(0, 255);
          totalB += b.clamp(0, 255);
          pixelCount++;
        }
      }
    } else {
      // iOS BGRA usually
      final bytes = image.planes[0].bytes;
      final int bytesPerRow = image.planes[0].bytesPerRow;
      final int bytesPerPixel = 4; // BGRA

      for (int y = startY; y < startY + roiSize; y++) {
        for (int x = startX; x < startX + roiSize; x++) {
          final int index = y * bytesPerRow + x * bytesPerPixel;
          totalB += bytes[index];
          totalG += bytes[index + 1];
          totalR += bytes[index + 2];
          pixelCount++;
        }
      }
    }

    double avgR = totalR / pixelCount;
    double avgG = totalG / pixelCount;
    double avgB = totalB / pixelCount;

    // 2. Finger Detection Logic
    String status = "Detecting pulse...";
    
    // Red dominance: R > G and R > B significantly
    bool isRedDominant = avgR > (avgG * 1.5) && avgR > (avgB * 1.5);
    // Low brightness (finger blocks light) + Uniform color
    bool isFingerPlaced = avgR > 100 && avgG < 100 && avgB < 100 && isRedDominant;

    if (!isFingerPlaced) {
      status = "Place your finger";
      _signalBuffer.clear(); // Reset buffer if finger removed
      onUpdate?.call(0, status);
      return;
    }

    // 3. Signal extraction (Red intensity)
    final now = DateTime.now();
    _signalBuffer.add(SensorValue(now, avgR));
    
    if (_signalBuffer.length > 450) { // ~15 seconds at 30 fps
      _signalBuffer.removeAt(0);
    }

    // 4. Processing and Filtering
    if (_signalBuffer.length > 30) { // Wait for some data
      double processedValue = _applyFilters(_signalBuffer);
      
      // Check signal quality (variance)
      double variance = _calculateVariance(_signalBuffer.map((e) => e.value).toList());
      if (variance < 0.5) {
        status = "Adjust finger";
      } else if (variance > 50) {
        status = "Hold still";
      } else {
        status = "Hold still...";
      }

      onUpdate?.call(processedValue, status);
      
      // Calculate real-time BPM if enough data
      if (_signalBuffer.length > 150) { // 5 seconds
        _calculateRealTimeBPM();
      }
    } else {
        onUpdate?.call(0, "Detecting pulse...");
    }
  }

  double _applyFilters(List<SensorValue> buffer) {
    if (buffer.length < 5) return buffer.last.value;

    // Moving average (Smoothing)
    int window = 5;
    double sum = 0;
    for (int i = buffer.length - window; i < buffer.length; i++) {
      sum += buffer[i].value;
    }
    double smoothed = sum / window;

    // Simple Bandpass (Detrending + Smoothing)
    // We can simulate bandpass by subtracting a long-term moving average (High-pass)
    // from a short-term moving average (Low-pass)
    int longWindow = 30; // ~1 second
    if (buffer.length >= longWindow) {
        double longSum = 0;
        for (int i = buffer.length - longWindow; i < buffer.length; i++) {
            longSum += buffer[i].value;
        }
        double longAvg = longSum / longWindow;
        return smoothed - longAvg; // Detrended signal
    }

    return smoothed;
  }

  void _calculateRealTimeBPM() {
    List<double> values = [];
    // Extract detrended values for the whole buffer
    if (_signalBuffer.length < 100) return;

    // Apply filters to entire buffer for peak detection
    List<double> signal = [];
    int window = 5;
    for (int i = 30; i < _signalBuffer.length; i++) {
        double currentSmoothed = 0;
        for(int j = 0; j < window; j++) currentSmoothed += _signalBuffer[i-j].value;
        currentSmoothed /= window;

        double longAvg = 0;
        for(int j = 0; j < 30; j++) longAvg += _signalBuffer[i-j].value;
        longAvg /= 30;

        signal.add(currentSmoothed - longAvg);
    }

    // Peak detection
    int peaks = 0;
    List<int> peakIndices = [];
    
    double max = signal.reduce((a, b) => a > b ? a : b);
    double min = signal.reduce((a, b) => a < b ? a : b);
    double threshold = (max - min) * 0.6 + min;

    for (int i = 1; i < signal.length - 1; i++) {
        if (signal[i] > threshold && signal[i] > signal[i-1] && signal[i] > signal[i+1]) {
            // Ensure minimum distance between peaks (at 30fps, 40-200bpm)
            // 200bpm = 3.3 Hz -> ~9 frames
            // 40bpm = 0.66 Hz -> ~45 frames
            if (peakIndices.isEmpty || (i - peakIndices.last) > 10) {
               peakIndices.add(i);
               peaks++;
            }
        }
    }

    if (peakIndices.length >= 2) {
        double durationSeconds = (_signalBuffer.last.time.difference(_signalBuffer[30 + peakIndices.first].time).inMilliseconds) / 1000.0;
        if (durationSeconds > 0) {
            double bpm = (peakIndices.length - 1) / durationSeconds * 60;
            final sanitizedBpm = DataSanitizer.sanitizeHeartRate(bpm);
            if (sanitizedBpm != null) {
              _bpmHistory.add(sanitizedBpm.toDouble());
              if (_bpmHistory.length > 5) _bpmHistory.removeAt(0);
            }
        }
    }
  }

  double _calculateVariance(List<double> data) {
    if (data.isEmpty) return 0;
    double mean = data.reduce((a, b) => a + b) / data.length;
    double sumSqDiff = data.map((x) => pow(x - mean, 2).toDouble()).reduce((a, b) => a + b);
    return sumSqDiff / data.length;
  }

  int getAverageBPM() {
    if (_bpmHistory.isEmpty) return 0;
    return (_bpmHistory.reduce((a, b) => a + b) / _bpmHistory.length).round();
  }

  Future<void> stop() async {
    _isProcessing = false;
    final controllerToDispose = _controller;
    _controller = null; // Important: set to null first so UI knows not to use it
    
    if (controllerToDispose != null) {
      try {
        if (controllerToDispose.value.isInitialized) {
          if (controllerToDispose.value.isStreamingImages) {
            await controllerToDispose.stopImageStream();
          }
          await controllerToDispose.setFlashMode(FlashMode.off);
        }
        await controllerToDispose.dispose();
      } catch (e) {
        debugPrint("Error stopping camera: $e");
      }
    }
  }
}
