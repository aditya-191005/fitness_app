import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/permission_service.dart';
import '../services/step_service.dart';

enum WarningLevel {
  none,
  soft,      // Some permissions missing
  persistent, // Critical permissions missing
  critical   // Tracking stopped or 0 steps abnormally
}

class StepTrackingMonitor extends ChangeNotifier {
  final PermissionService _permissionService = PermissionService();
  final StepService _stepService = StepService();
  
  WarningLevel _currentLevel = WarningLevel.none;
  WarningLevel get currentLevel => _currentLevel;
  
  String _message = '';
  String get message => _message;
  
  bool _isDismissed = false;
  bool get isDismissed => _isDismissed;

  Future<void> checkStatus() async {
    bool hasCriticalPerms = await _permissionService.hasAllCriticalPermissions();
    int todaySteps = await _stepService.refreshStepCount();
    
    final prefs = await SharedPreferences.getInstance();
    final lastTime = prefs.getInt('last_step_detected_timestamp') ?? 0;
    final now = DateTime.now().millisecondsSinceEpoch;
    
    // Check for Critical Level first
    final hour = DateTime.now().hour;
    if (hour > 10 && hour < 22) { // During active day
      if (todaySteps == 0 || (lastTime != 0 && (now - lastTime) > 1000 * 60 * 60 * 4)) {
        _currentLevel = WarningLevel.critical;
        _message = 'Step tracking may be inaccurate. Please allow all required permissions and check battery settings.';
        notifyListeners();
        return;
      }
    }

    // Check for Persistent Level
    if (!hasCriticalPerms) {
      _currentLevel = WarningLevel.persistent;
      _message = 'Tracking limited. Some background permissions are missing.';
      notifyListeners();
      return;
    }

    // Check for Soft Level (e.g. OEM restrictions check)
    if (await _permissionService.isOemWithRestrictions()) {
      bool onboarding = await _permissionService.isOnboardingComplete();
      if (!onboarding) {
        _currentLevel = WarningLevel.soft;
        _message = 'Device detected with background restrictions. Complete setup for accurate tracking.';
        notifyListeners();
        return;
      }
    }

    _currentLevel = WarningLevel.none;
    _message = '';
    _isDismissed = false; // Reset dismissal when everything is fine
    notifyListeners();
  }

  void dismissWarning() {
    _isDismissed = true;
    notifyListeners();
  }

  Future<void> resolveWarning() async {
    if (_currentLevel == WarningLevel.soft || _currentLevel == WarningLevel.persistent) {
      await _permissionService.openAutoStartSettings();
    } else if (_currentLevel == WarningLevel.critical) {
      await _permissionService.openManufacturerSettings();
    }
    await checkStatus();
  }
}
