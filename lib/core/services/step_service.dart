import 'dart:async';
import 'dart:convert';
import 'package:pedometer/pedometer.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:home_widget/home_widget.dart';
import 'database_service.dart';
import 'native_step_tracker.dart';
import 'calorie_service.dart';
import '../utils/data_sanitizer.dart';

class StepService {
  static final StepService _instance = StepService._internal();
  factory StepService() => _instance;
  StepService._internal();

  final DatabaseService _db = DatabaseService();
  StreamSubscription? _subscription;
  
  int _lastSensorValue = 0;
  int _initialStepCount = -1;
  int _todaySteps = 0;
  Map<int, int> _hourlySteps = {};
  DateTime _lastUpdateTimestamp = DateTime.fromMillisecondsSinceEpoch(0);
  
  Function(int steps)? onStepUpdate;

  Future<void> initService() async {
    await _loadState();
    await _checkMidnightReset();
    _startListening();
  }

  Future<void> _loadState() async {
    final today = _getTodayDate();
    final savedDate = await _db.getSensorState('last_saved_date');
    
    if (savedDate == today) {
      _lastSensorValue = int.tryParse(await _db.getSensorState('last_sensor_value') ?? '0') ?? 0;
      
      // Try to get baseline from HomeWidget (shared with Native)
      final dynamic baseline = await HomeWidget.getWidgetData('steps_baseline');
      if (baseline != null) {
        _initialStepCount = (baseline as num).toInt();
      } else {
        _initialStepCount = int.tryParse(await _db.getSensorState('initial_step_count') ?? '-1') ?? -1;
      }
      
      final stepsData = await _db.getSteps(today);
      if (stepsData != null) {
        _todaySteps = (stepsData['steps'] ?? 0) as int;
        if (stepsData['hourly_steps'] != null) {
          try {
            Map<String, dynamic> decoded = jsonDecode(stepsData['hourly_steps']);
            _hourlySteps = decoded.map((k, v) => MapEntry(int.parse(k), v as int));
          } catch (e) {
            _initHourlySteps();
          }
        } else {
          _initHourlySteps();
        }
      } else {
        _todaySteps = 0;
        _initHourlySteps();
      }
    } else {
      // New day or first time
      await _handleMidnightReset();
    }
    
    await _syncWithNative();
  }

  Future<void> _syncWithNative() async {
    try {
      final nativeSteps = await NativeStepTracker.getSteps();
      final nativeRaw = await NativeStepTracker.getRawSteps();
      
      if (nativeRaw > 0 && _lastSensorValue == 0) {
        _lastSensorValue = nativeRaw;
      }

      if (nativeSteps > _todaySteps) {
        _todaySteps = nativeSteps;
        
        // IMPORTANT: Adjust baseline so future sensor events are consistent
        // todaySteps = currentSensorValue - initialStepCount
        // Therefore: initialStepCount = currentSensorValue - todaySteps
        if (_lastSensorValue > 0) {
           _initialStepCount = _lastSensorValue - _todaySteps;
           await _db.saveSensorState('initial_step_count', _initialStepCount.toString());
           await HomeWidget.saveWidgetData('steps_baseline', _initialStepCount.toDouble());
        }
        
        await _saveToDb();
        onStepUpdate?.call(_todaySteps);
      }
    } catch (e) {
      print("Sync error: $e");
    }
  }

  void _initHourlySteps() {
    _hourlySteps = {for (var i = 0; i < 24; i++) i: 0};
  }

  Future<void> _checkMidnightReset() async {
    final today = _getTodayDate();
    final savedDate = await _db.getSensorState('last_saved_date');
    if (savedDate != null && savedDate != today) {
      await _handleMidnightReset();
    }
  }

  Future<void> _handleMidnightReset() async {
    final today = _getTodayDate();
    
    // Save current sensor value as the new initial count for the new day
    if (_lastSensorValue > 0) {
      _initialStepCount = _lastSensorValue;
    } else {
      _initialStepCount = -1; // Will be set on next sensor event
    }
    
    _todaySteps = 0;
    _initHourlySteps();
    
    await _db.saveSensorState('last_saved_date', today);
    await _db.saveSensorState('initial_step_count', _initialStepCount.toString());
    await HomeWidget.saveWidgetData('steps_baseline', _initialStepCount.toDouble());
    await _db.saveSensorState('last_sensor_value', _lastSensorValue.toString());
    
    await _saveToDb();
  }

  void _startListening() {
    _subscription?.cancel();
    _subscription = Pedometer.stepCountStream.listen(
      _onStepCountEvent,
      onError: (error) => print("Pedometer Error: $error"),
    );
  }

  void _onStepCountEvent(StepCount event) async {
    final int rawSensorValue = event.steps;
    final int currentSensorValue = DataSanitizer.sanitizeSteps(rawSensorValue);
    
    // If sanitized value is 0 but raw was valid, it means it overflowed or was invalid
    if (currentSensorValue == 0 && rawSensorValue > 0) return;

    final now = DateTime.now();
    
    // Debounce: Update UI at max 1Hz (1000ms)
    bool shouldNotify = now.difference(_lastUpdateTimestamp).inMilliseconds >= 1000;

    // First time initialization: Factor in existing todaySteps if any (e.g., from sync or DB)
    if (_initialStepCount == -1) {
      _initialStepCount = currentSensorValue - _todaySteps;
      _lastSensorValue = currentSensorValue;
      await _db.saveSensorState('initial_step_count', _initialStepCount.toString());
      await HomeWidget.saveWidgetData('steps_baseline', _initialStepCount.toDouble());
      await _db.saveSensorState('last_sensor_value', _lastSensorValue.toString());
      return;
    }

    // Reboot detection: Detect drop in sensor value
    if (currentSensorValue < _lastSensorValue) {
      print("Device reboot detected. Resetting initialStepCount.");
      _initialStepCount = currentSensorValue;
      _lastSensorValue = currentSensorValue;
      await _db.saveSensorState('initial_step_count', _initialStepCount.toString());
      await HomeWidget.saveWidgetData('steps_baseline', _initialStepCount.toDouble());
      await _db.saveSensorState('last_sensor_value', _lastSensorValue.toString());
      return;
    }

    // Step increase validation: If > 200 steps in 1 second -> IGNORE
    int delta = currentSensorValue - _lastSensorValue;
    if (delta > 200) {
      print("Ignoring fake step jump: $delta steps");
      // Adjust initialStepCount to keep todaySteps consistent
      _initialStepCount += delta;
      _lastSensorValue = currentSensorValue; 
      await _db.saveSensorState('initial_step_count', _initialStepCount.toString());
      await HomeWidget.saveWidgetData('steps_baseline', _initialStepCount.toDouble());
      await _db.saveSensorState('last_sensor_value', _lastSensorValue.toString());
      return;
    }

    if (delta > 0) {
      // Calculate todaySteps correctly
      _todaySteps = currentSensorValue - _initialStepCount;
      if (_todaySteps < 0) _todaySteps = 0; // Should not happen with reboot logic

      // Hourly Bucket System
      int currentHour = now.hour;
      _hourlySteps[currentHour] = (_hourlySteps[currentHour] ?? 0) + delta;

      _lastSensorValue = currentSensorValue;
      _lastUpdateTimestamp = now;

      await _db.saveSensorState('last_sensor_value', _lastSensorValue.toString());
      await _saveToDb();
      
      if (shouldNotify) {
        onStepUpdate?.call(_todaySteps);
        await NativeStepTracker.setSteps(_todaySteps);
      }
    } else {
        // Even if delta is 0, we might want to check for midnight reset if the app was in background a long time
        await _checkMidnightReset();
    }
  }

  Future<void> _saveToDb() async {
    final today = _getTodayDate();
    await _db.saveDailyActivity(
      date: today,
      steps: _todaySteps,
      distance: CalorieService.calculateDistanceFromSteps(_todaySteps),
      burned: CalorieService.calculateCaloriesFromSteps(_todaySteps),
      hourlySteps: jsonEncode(_hourlySteps.map((k, v) => MapEntry(k.toString(), v))),
    );
  }

  Future<int> refreshStepCount() async {
    await _checkMidnightReset();
    
    // Sync with native if it has more steps (from background service)
    await _syncWithNative();
    
    return _todaySteps;
  }

  String _getTodayDate() {
    final now = DateTime.now();
    return "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";
  }

  void resetBaseline() {
    // This is used for new day or manual resets
    _initialStepCount = -1;
  }

  Future<Map<int, int>> getHourlyStepsFromHealth() async {
    // Keep this for some compatibility if needed, but the primary is now the internal bucket
    return _hourlySteps;
  }

  Future<int> getStepGoal() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt('step_goal') ?? 10000;
  }

  int get todaySteps => _todaySteps;
  Map<int, int> get hourlySteps => _hourlySteps;
}
