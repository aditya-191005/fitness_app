import 'package:workmanager/workmanager.dart';
import '../data/step_repository.dart';
import 'step_service.dart';
import 'native_step_tracker.dart';
import 'package:firebase_core/firebase_core.dart';

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    switch (task) {
      case "syncSteps":
        try {
          // 1. Refresh local steps
          final stepService = StepService();
          await stepService.refreshStepCount();

          // 2. Ensure Native Foreground Service is active
          await NativeStepTracker.startTracking();

          // 3. Sync to Firebase
          await Firebase.initializeApp();
          final repository = StepRepository();
          await repository.syncWithFirebase();
          
          return Future.value(true);
        } catch (e) {
          return Future.value(false);
        }
      default:
        return Future.value(true);
    }
  });
}

class WorkManagerService {
  static void initialize() {
    Workmanager().initialize(
      callbackDispatcher,
      isInDebugMode: false,
    );
  }

  static void scheduleStepSync() {
    // Register periodic task to ensure data consistency even if foreground service is killed
    Workmanager().registerPeriodicTask(
      "stepSyncTask",
      "syncSteps",
      frequency: const Duration(minutes: 15), 
      existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
      constraints: Constraints(
        // Allow sync even on battery to ensure steps aren't lost
        networkType: NetworkType.connected, 
        requiresBatteryNotLow: false,
      ),
    );
  }
}
