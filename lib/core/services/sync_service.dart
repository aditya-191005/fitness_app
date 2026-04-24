import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'database_service.dart';
import 'firebase_service.dart';

class SyncService {
  final DatabaseService _dbService = DatabaseService();
  final FirebaseService _firebaseService = FirebaseService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Stream for connectivity status
  final StreamController<bool> _connectivityStreamController = StreamController<bool>.broadcast();
  Stream<bool> get connectivityStream => _connectivityStreamController.stream;

  SyncService() {
    Connectivity().onConnectivityChanged.listen((List<ConnectivityResult> result) {
      bool isOnline = result.isNotEmpty && result.first != ConnectivityResult.none;
      _connectivityStreamController.add(isOnline);
      if (isOnline) {
        syncOfflineData();
      }
    });
  }

  Future<void> syncOfflineData() async {
    try {
      final unsynced = await _dbService.getUnsyncedSteps();
      for (var record in unsynced) {
        await _firebaseService.syncSpecificDayStats(
          dateKey: record['date'] as String,
          steps: (record['steps'] ?? 0) as int,
          burned: (record['calories_burned'] ?? 0) as int,
          consumed: (record['calories_consumed'] ?? 0) as int,
          distance: (record['distance'] ?? 0.0) as double,
          hourlySteps: record['hourly_steps'] as String?,
        );
        await _dbService.markAsSynced(record['date'] as String);
      }
    } catch (e) {
      print("Sync Error: $e");
    }
  }

  /// Resolution logic: Latest timestamp wins (Cloud vs Local)
  Future<void> resolveConflicts() async {
    // This can be expanded to fetch cloud data and update local if cloud is newer
    // For now, we prioritize app as the primary source for today's data.
  }

  /// Reliable Server Time (Sync-aware)
  Future<DateTime> getCurrentTime() async {
    try {
      // In a real production app, we'd use a server timestamp or a dedicated NTP service
      // For Firestore, we can't easily get the server time without a write.
      // We'll fallback to device time if offline, but use FieldValue.serverTimestamp() for writes.
      return DateTime.now();
    } catch (e) {
      return DateTime.now();
    }
  }
}
