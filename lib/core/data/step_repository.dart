import '../services/database_service.dart';
import '../services/firebase_service.dart';
import '../models/step_record.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class StepRepository {
  final FirebaseService _firebaseService = FirebaseService();
  final DatabaseService _dbService = DatabaseService();

  Future<void> updateStepsLocally(int steps, int calories, double distance) async {
    final date = DateTime.now().toIso8601String().split('T')[0];
    await _dbService.saveDailyActivity(
      date: date, 
      steps: steps, 
      burned: calories, 
      distance: distance
    );
    
    // Also save to SharedPreferences for quick synchronous access in UI
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('today_steps', steps);
    await prefs.setString('step_date', date);
    await prefs.setDouble('today_distance', distance);
  }

  Future<void> recordStepIncrement(int increment) async {
    if (increment <= 0) return;
    final now = DateTime.now();
    await _dbService.saveStepRecord(increment, now);
    
    // Update the hourly_steps JSON in daily_steps table
    final date = now.toIso8601String().split('T')[0];
    final existing = await _dbService.getSteps(date);
    Map<int, int> hourly = {};
    if (existing != null && existing['hourly_steps'] != null) {
      try {
        final Map<String, dynamic> deco = jsonDecode(existing['hourly_steps']);
        hourly = deco.map((key, value) => MapEntry(int.parse(key), value as int));
      } catch (e) {}
    }
    
    int hour = now.hour;
    hourly[hour] = (hourly[hour] ?? 0) + increment;
    
    await _dbService.saveDailyActivity(
      date: date,
      hourlySteps: jsonEncode(hourly.map((key, value) => MapEntry(key.toString(), value))),
    );
  }

  Future<void> recordCaloriesIncrement(double increment) async {
    if (increment <= 0) return;
    final now = DateTime.now();
    final date = now.toIso8601String().split('T')[0];
    
    final existing = await _dbService.getSteps(date);
    Map<int, double> hourly = {};
    if (existing != null && existing['hourly_calories'] != null) {
      try {
        final Map<String, dynamic> deco = jsonDecode(existing['hourly_calories']);
        hourly = deco.map((key, value) => MapEntry(int.parse(key), (value as num).toDouble()));
      } catch (e) {}
    }
    
    int hour = now.hour;
    hourly[hour] = (hourly[hour] ?? 0) + increment;
    
    await _dbService.saveDailyActivity(
      date: date,
      hourlyCalories: jsonEncode(hourly.map((key, value) => MapEntry(key.toString(), value))),
    );
  }

  Future<List<StepRecord>> getTodayStepRecords() async {
    final raw = await _dbService.getTodayStepRecords();
    return raw.map((e) => StepRecord.fromMap(e)).toList();
  }

  Future<Map<int, int>> getTodayHourlySteps() async {
    final records = await getTodayStepRecords();
    Map<int, int> hourly = {};
    for (var record in records) {
      int hour = record.timestamp.hour;
      hourly[hour] = (hourly[hour] ?? 0) + record.steps;
    }
    return hourly;
  }

  Future<Map<int, double>> getTodayHourlyCalories() async {
    final date = DateTime.now().toIso8601String().split('T')[0];
    final existing = await _dbService.getSteps(date);
    if (existing != null && existing['hourly_calories'] != null) {
      try {
        final Map<String, dynamic> deco = jsonDecode(existing['hourly_calories']);
        return deco.map((key, value) => MapEntry(int.parse(key), (value as num).toDouble()));
      } catch (e) {}
    }
    return {};
  }

  Future<int> getTodaySteps() async {
    final date = DateTime.now().toIso8601String().split('T')[0];
    final record = await _dbService.getSteps(date);
    return record?['steps'] ?? 0;
  }

  Future<void> syncWithFirebase() async {
    final unsynced = await _dbService.getUnsyncedSteps();
    for (var record in unsynced) {
      final date = record['date'] as String;
      final steps = record['steps'] as int;
      final calories = record['calories_burned'] as int;
      final distance = (record['distance'] ?? 0.0) as double;
      
      try {
        await _firebaseService.syncSpecificDayStats(
          dateKey: date,
          steps: steps,
          burned: calories,
          distance: distance,
          consumed: record['calories_consumed'] as int? ?? 0,
        );
        await _dbService.markAsSynced(date);
      } catch (e) {
        print("Sync failed for $date: $e");
      }
    }
  }
}
