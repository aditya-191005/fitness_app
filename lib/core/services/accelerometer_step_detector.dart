import 'dart:async';
import 'dart:math';
import 'package:sensors_plus/sensors_plus.dart';

class AccelerometerStepDetector {
  static final AccelerometerStepDetector _instance = AccelerometerStepDetector._internal();
  factory AccelerometerStepDetector() => _instance;
  AccelerometerStepDetector._internal();

  StreamSubscription<UserAccelerometerEvent>? _subscription;
  final StreamController<int> _stepController = StreamController<int>.broadcast();
  Stream<int> get stepStream => _stepController.stream;

  // Algorithm parameters
  static const double _threshold = 1.5; // Threshold above gravity (UserAccelerometer excludes gravity)
  static const int _stepDelayMs = 300; // Minimum time between steps
  
  DateTime _lastStepTime = DateTime.now();
  int _steps = 0;
  bool _isAboveThreshold = false;

  void start() {
    if (_subscription != null) return;

    _subscription = userAccelerometerEventStream().listen((event) {
      _processEvent(event);
    });
  }

  void stop() {
    _subscription?.cancel();
    _subscription = null;
  }

  void _processEvent(UserAccelerometerEvent event) {
    // Calculate magnitude (UserAccelerometer already removes gravity 9.8)
    // So we look for peaks in the combined acceleration
    double magnitude = sqrt(event.x * event.x + event.y * event.y + event.z * event.z);

    if (magnitude > _threshold && !_isAboveThreshold) {
      DateTime now = DateTime.now();
      if (now.difference(_lastStepTime).inMilliseconds > _stepDelayMs) {
        _steps++;
        _stepController.add(_steps);
        _lastStepTime = now;
        _isAboveThreshold = true;
      }
    } else if (magnitude < _threshold * 0.8) {
      _isAboveThreshold = false;
    }
  }

  int get steps => _steps;
  
  void reset() {
    _steps = 0;
  }
}
