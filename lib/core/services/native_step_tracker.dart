import 'package:flutter/services.dart';

class NativeStepTracker {
  static const MethodChannel _channel = MethodChannel('com.example.fitness_tracker/step_tracker');

  static Future<void> startTracking() async {
    try {
      await _channel.invokeMethod('startStepTracking');
    } on PlatformException catch (e) {
      print("Failed to start tracking: '${e.message}'.");
    }
  }

  static Future<void> stopTracking() async {
    try {
      await _channel.invokeMethod('stopStepTracking');
    } on PlatformException catch (e) {
      print("Failed to stop tracking: '${e.message}'.");
    }
  }

  static Future<void> updateGoal(int goal) async {
    try {
      await _channel.invokeMethod('updateGoal', {'goal': goal});
    } on PlatformException catch (e) {
      print("Failed to update goal: '${e.message}'.");
    }
  }

  static Future<int> getSteps() async {
    try {
      final int steps = await _channel.invokeMethod('getSteps');
      return steps;
    } on PlatformException catch (e) {
      print("Failed to get steps: '${e.message}'.");
      return 0;
    }
  }

  static Future<int> getRawSteps() async {
    try {
      final dynamic raw = await _channel.invokeMethod('getRawSteps');
      if (raw is double) return raw.toInt();
      if (raw is int) return raw;
      return 0;
    } on PlatformException catch (e) {
      print("Failed to get raw steps: '${e.message}'.");
      return 0;
    }
  }

  static Future<void> setSteps(int steps) async {
    try {
      await _channel.invokeMethod('setSteps', {'steps': steps});
    } on PlatformException catch (e) {
      print("Failed to set steps: '${e.message}'.");
    }
  }
}
