import 'dart:async';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../../../../core/providers/fitness_provider.dart';
import '../../../../core/services/heart_rate_service.dart';

class HeartRateMeasureScreen extends StatefulWidget {
  const HeartRateMeasureScreen({super.key});

  @override
  State<HeartRateMeasureScreen> createState() => _HeartRateMeasureScreenState();
}

class _HeartRateMeasureScreenState extends State<HeartRateMeasureScreen> {
  final HeartRateService _hrService = HeartRateService();
  bool _isMeasuring = false;
  bool _isFingerDetected = false;
  double _currentSignalValue = 0;
  final List<double> _chartData = [];
  int _countdown = 15;
  Timer? _timer;
  int? _finalBpm;
  String? _errorMessage;
  String _statusMessage = "Place your finger";

  @override
  void initState() {
    super.initState();
    // We don't init the camera here anymore to prevent flash turning on too early
  }

  void _initService() async {
    _cameras = await availableCameras();
    if (_cameras.isEmpty) {
      setState(() => _errorMessage = "No camera found");
      return;
    }

    _hrService.onUpdate = (val, status) {
      if (!mounted) return;
      setState(() {
        _currentSignalValue = val;
        _statusMessage = status;
        _isFingerDetected = status != "Place your finger";
        
        if (_isFingerDetected && val != 0) {
          _chartData.add(val);
          if (_chartData.length > 100) _chartData.removeAt(0);
        }
      });
    };

    _hrService.onError = (err) {
      if (mounted) {
        setState(() {
          _errorMessage = err;
          _isMeasuring = false;
        });
        _stopMeasurement();
      }
    };

    await _hrService.initCamera(_cameras);
    if (mounted) setState(() {});
  }

  List<CameraDescription> _cameras = [];

  Future<void> _startMeasurement() async {
    if (!_hrService.isInitialized) {
       setState(() => _statusMessage = "Initializing camera...");
       _cameras = await availableCameras();
       if (_cameras.isEmpty) {
         setState(() => _errorMessage = "No camera found");
         return;
       }
       
       _hrService.onUpdate = (val, status) {
         if (!mounted) return;
         setState(() {
           _currentSignalValue = val;
           _statusMessage = status;
           _isFingerDetected = status != "Place your finger";
           
           if (_isFingerDetected && val != 0) {
             _chartData.add(val);
             if (_chartData.length > 100) _chartData.removeAt(0);
           }
         });
       };

       _hrService.onError = (err) {
         if (mounted) {
           setState(() {
             _errorMessage = err;
             _isMeasuring = false;
           });
           _stopMeasurement();
         }
       };

       await _hrService.initCamera(_cameras);
    }

    setState(() {
      _isMeasuring = true;
      _finalBpm = null;
      _errorMessage = null;
      _chartData.clear();
      _countdown = 15;
      _statusMessage = "Place your finger";
    });

    _hrService.startProcessing();

    // The timer should only start counting down once a pulse is being detected
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      
      if (_isFingerDetected && _statusMessage != "Detecting pulse...") {
        setState(() {
          if (_countdown > 0) {
            _countdown--;
          } else {
            _finishMeasurement();
          }
        });
      } else {
        // Reset countdown if finger removed
        setState(() => _countdown = 15);
      }
    });
  }

  Future<void> _stopMeasurement() async {
    _timer?.cancel();
    await _hrService.stop();
    if (mounted) setState(() => _isMeasuring = false);
  }

  Future<void> _finishMeasurement() async {
    _timer?.cancel();
    final bpm = _hrService.getAverageBPM();
    await _hrService.stop();

    if (mounted) {
      setState(() {
        _isMeasuring = false;
        if (bpm > 30) {
          _finalBpm = bpm;
          context.read<FitnessProvider>().addHeartRateLog(bpm);
        } else {
          _errorMessage = "Could not detect pulse. Please stay still and try again.";
        }
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _hrService.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF000000), // Pure black for premium look
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text("Heart Rate", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600)),
        centerTitle: true,
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: Column(
                    children: [
                      const SizedBox(height: 10),
                      _buildCameraPreview(),
                      const SizedBox(height: 20),
                      
                      if (!_isMeasuring && _finalBpm == null) _buildInstruction(),
                      if (_isMeasuring) _buildMeasuringView(),
                      if (_finalBpm != null) _buildResultView(),
                      
                      const Spacer(),

                      if (_errorMessage != null) 
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 10),
                          child: Text(_errorMessage!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w500)),
                        ),

                      Padding(
                        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                        child: _isMeasuring 
                          ? _buildStopButton() 
                          : _buildActionButton(),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }
        ),
      ),
    );
  }

  Widget _buildCameraPreview() {
    return Center(
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Outer Glow (Heart Shaped)
          if (_isFingerDetected)
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 1.0, end: 1.15),
              duration: const Duration(milliseconds: 800),
              curve: Curves.easeInOut,
              builder: (context, value, child) {
                return Opacity(
                  opacity: 0.3 * (1.2 - value),
                  child: Transform.scale(
                    scale: value,
                    child: ClipPath(
                      clipper: HeartClipper(),
                      child: Container(
                        width: 260,
                        height: 260,
                        color: Colors.redAccent,
                      ),
                    ),
                  ),
                );
              },
            ).animate(onPlay: (c) => c.repeat(reverse: true)),
            
          // Heart Shadow & Glow (Custom Painted)
          if (_isFingerDetected)
            SizedBox(
              width: 190,
              height: 190,
              child: CustomPaint(
                painter: HeartShadowPainter(Colors.redAccent.withOpacity(0.4)),
              ),
            ),
            
          // Heart Shape Container (Clipped Content)
          SizedBox(
            width: 180,
            height: 180,
            child: ClipPath(
              clipper: HeartClipper(),
              child: Container(
                color: Colors.white10,
                child: _hrService.isInitialized
                  ? AspectRatio(
                      aspectRatio: 1,
                      child: CameraPreview(_hrService.controller!),
                    )
                  : Container(color: Colors.black),
              ),
            ),
          ),
          
          // Border overlay
          SizedBox(
            width: 180,
            height: 180,
            child: CustomPaint(
              painter: HeartBorderPainter(_isFingerDetected ? Colors.redAccent : Colors.white24),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInstruction() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.touch_app_rounded, color: Colors.redAccent, size: 64)
          .animate(onPlay: (c) => c.repeat())
          .shimmer(duration: 2.seconds),
        const SizedBox(height: 32),
        const Text(
          "Ready to Measure?",
          style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 48),
          child: Text(
            "Place your finger on the camera lens and flash to start your measurement.",
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 16, height: 1.5),
          ),
        ),
      ],
    ).animate().fadeIn();
  }

  Widget _buildMeasuringView() {
    return Column(
      children: [
        const SizedBox(height: 20),
        Text(
          _statusMessage.toUpperCase(),
          style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold, letterSpacing: 2, fontSize: 14),
        ).animate(target: _isFingerDetected ? 1 : 0).fadeIn().scale(),
        
        const SizedBox(height: 20),
        
        // Timer Circle
        Stack(
          alignment: Alignment.center,
          children: [
            SizedBox(
              width: 160,
              height: 160,
              child: CircularProgressIndicator(
                value: _countdown / 15,
                strokeWidth: 4,
                color: Colors.redAccent,
                backgroundColor: Colors.white10,
              ),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.favorite, color: Colors.redAccent, size: 28)
                  .animate(onPlay: (c) => c.repeat())
                  .scale(begin: const Offset(1.0, 1.0), end: const Offset(1.3, 1.3), duration: 600.ms, curve: Curves.easeInOut),
                const SizedBox(height: 4),
                Text(
                  "$_countdown",
                  style: const TextStyle(color: Colors.white, fontSize: 42, fontWeight: FontWeight.bold),
                ),
                Text(
                  "SECONDS LEFT",
                  style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 1),
                ),
              ],
            ),
          ],
        ),
        
        const SizedBox(height: 20),
        
        // Waveform
        Container(
          height: 100,
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: CustomPaint(
            painter: WaveformPainter(_chartData, Colors.redAccent),
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _buildResultView() {
    final status = _finalBpm! < 60 ? "Low" : (_finalBpm! <= 100 ? "Normal" : "High");
    final statusColor = status == "Normal" ? Colors.greenAccent : (status == "Low" ? Colors.blueAccent : Colors.orangeAccent);

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Text(
          "MEASUREMENT COMPLETE",
          style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold, letterSpacing: 2, fontSize: 12),
        ).animate().fadeIn(),
        const SizedBox(height: 24),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text("$_finalBpm", style: const TextStyle(color: Colors.white, fontSize: 84, fontWeight: FontWeight.bold)),
            const Padding(
              padding: EdgeInsets.only(bottom: 20, left: 8),
              child: Text("BPM", style: TextStyle(color: Colors.white38, fontSize: 24, fontWeight: FontWeight.w600)),
            ),
          ],
        ).animate().scale(begin: const Offset(0.7, 0.7), curve: Curves.elasticOut, duration: 800.ms),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          decoration: BoxDecoration(
            color: statusColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: statusColor.withOpacity(0.3)),
          ),
          child: Text(
            status.toUpperCase(),
            style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 14),
          ),
        ).animate().fadeIn(delay: 400.ms),
      ],
    );
  }

  Widget _buildActionButton() {
    return SizedBox(
      width: double.infinity,
      height: 60,
      child: ElevatedButton(
        onPressed: _startMeasurement,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: Colors.black,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          elevation: 0,
        ),
        child: Text(
          _finalBpm != null ? "MEASURE AGAIN" : "START MEASURING",
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, letterSpacing: 1),
        ),
      ),
    );
  }

  Widget _buildStopButton() {
    return SizedBox(
      width: double.infinity,
      height: 60,
      child: OutlinedButton(
        onPressed: _stopMeasurement,
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: Colors.white24),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        child: const Text(
          "STOP MEASUREMENT",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16, letterSpacing: 1),
        ),
      ),
    );
  }
}

class WaveformPainter extends CustomPainter {
  final List<double> data;
  final Color color;
  WaveformPainter(this.data, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    if (data.length < 2) return;
    
    final paint = Paint()
      ..color = color
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final path = Path();
    final double stepX = size.width / 100;
    
    // Normalize values for better visualization
    double mean = data.reduce((a, b) => a + b) / data.length;
    double maxAbs = data.map((e) => (e - mean).abs()).reduce((a, b) => a > b ? a : b);
    if (maxAbs < 1) maxAbs = 1;

    for (int i = 0; i < data.length; i++) {
        double x = i * stepX;
        // Center the waveform
        double normalizedY = (data[i] - mean) / (maxAbs * 1.5); 
        double y = size.height / 2 - (normalizedY * size.height / 2);
        
        if (i == 0) {
            path.moveTo(x, y);
        } else {
            path.lineTo(x, y);
        }
    }
    
    canvas.drawPath(path, paint);

    // Add a glowing effect to the waveform
    final glowPaint = Paint()
      ..color = color.withOpacity(0.2)
      ..strokeWidth = 8
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
    
    canvas.drawPath(path, glowPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class HeartClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    return _getHeartPath(size);
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}

class HeartShadowPainter extends CustomPainter {
  final Color color;
  HeartShadowPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 20);

    canvas.drawPath(_getHeartPath(size), paint);
  }

  @override
  bool shouldRepaint(covariant HeartShadowPainter oldDelegate) => oldDelegate.color != color;
}

class HeartBorderPainter extends CustomPainter {
  final Color color;
  HeartBorderPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(_getHeartPath(size), paint);
  }

  @override
  bool shouldRepaint(covariant HeartBorderPainter oldDelegate) => oldDelegate.color != color;
}

Path _getHeartPath(Size size) {
  final double width = size.width;
  final double height = size.height;
  final path = Path();

  // Coordinates for a vertically elongated heart
  path.moveTo(0.5 * width, height * 0.3);
  
  // Left half
  path.cubicTo(
    0.2 * width, height * 0.05, 
    -0.2 * width, height * 0.5, 
    0.5 * width, height * 1.0
  );
  
  // Right half
  path.moveTo(0.5 * width, height * 0.3);
  path.cubicTo(
    0.8 * width, height * 0.05, 
    1.2 * width, height * 0.5, 
    0.5 * width, height * 1.0
  );

  return path;
}
