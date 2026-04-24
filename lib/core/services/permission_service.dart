import 'dart:io';
import 'package:permission_handler/permission_handler.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:app_settings/app_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum TrackingPermissionStatus {
  granted,
  denied,
  restricted,
  permanentlyDenied,
}

class PermissionService {
  static const String _keyOnboardingComplete = 'onboarding_complete';

  /// Comprehensive check for all required background tracking permissions
  Future<bool> hasAllCriticalPermissions() async {
    if (!Platform.isAndroid) return true;

    final activity = await Permission.activityRecognition.isGranted;
    final notification = await Permission.notification.isGranted;
    final battery = await Permission.ignoreBatteryOptimizations.isGranted;
    
    // Android 14+ requires foreground service type permissions
    bool foreground = true;
    if (await _getAndroidSdk() >= 34) {
      // While it's a declaration in Manifest, we check if we have general permission
      // Permission.foregroundService is usually granted by default if in manifest
    }

    return activity && notification && battery;
  }

  Future<int> _getAndroidSdk() async {
    if (!Platform.isAndroid) return 0;
    final deviceInfo = DeviceInfoPlugin();
    final androidInfo = await deviceInfo.androidInfo;
    return androidInfo.version.sdkInt;
  }

  Future<bool> isActivityRecognitionGranted() async {
    return await Permission.activityRecognition.isGranted;
  }

  Future<bool> isNotificationGranted() async {
    return await Permission.notification.isGranted;
  }

  Future<bool> isBatteryOptimizationDisabled() async {
    if (!Platform.isAndroid) return true;
    return await Permission.ignoreBatteryOptimizations.isGranted;
  }

  Future<bool> requestActivityRecognition() async {
    final status = await Permission.activityRecognition.request();
    return status.isGranted;
  }

  Future<bool> requestNotificationPermission() async {
    final status = await Permission.notification.request();
    return status.isGranted;
  }

  Future<bool> requestBatteryOptimization() async {
    if (!Platform.isAndroid) return true;
    
    if (await Permission.ignoreBatteryOptimizations.isGranted) return true;
    
    final status = await Permission.ignoreBatteryOptimizations.request();
    return status.isGranted;
  }

  /// Opens the OEM-specific background management settings
  Future<void> openAutoStartSettings() async {
    if (!Platform.isAndroid) return;
    
    // Using AppSettings to open general battery optimization or app details
    // as direct OEM internal intents are brittle and often change.
    // The best practice is to open the App Info page and guide the user.
    await AppSettings.openAppSettings(type: AppSettingsType.settings);
  }

  Future<void> openManufacturerSettings() async {
     await AppSettings.openAppSettings(type: AppSettingsType.batteryOptimization);
  }

  /// Detects if the device is from an OEM known for aggressive background killing
  Future<bool> isOemWithRestrictions() async {
    if (!Platform.isAndroid) return false;
    final deviceInfo = DeviceInfoPlugin();
    final androidInfo = await deviceInfo.androidInfo;
    final manufacturer = androidInfo.manufacturer.toLowerCase();
    
    return [
      'xiaomi', 'oppo', 'vivo', 'realme', 'huawei', 'oneplus', 'samsung'
    ].contains(manufacturer);
  }

  Future<bool> isOnboardingComplete() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyOnboardingComplete) ?? false;
  }

  Future<void> setOnboardingComplete() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyOnboardingComplete, true);
  }
  Future<void> openAppSettings() async {
    await AppSettings.openAppSettings();
  }
}
