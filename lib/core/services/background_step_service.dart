import 'dart:async';
import 'dart:ui';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'step_service.dart';
import 'calorie_service.dart';
import '../data/step_repository.dart';
import 'native_step_tracker.dart';

class BackgroundStepService {
  static const String notificationChannelId = 'step_tracker_channel';
  static const int notificationId = 888;

  static Future<void> initializeService() async {
    // We now use pure native Foreground Service for better stability and RemoteViews support
    await NativeStepTracker.startTracking();
    
    // Set initial goal if available
    final prefs = await SharedPreferences.getInstance();
    final goal = prefs.getInt('step_goal') ?? 10000;
    await NativeStepTracker.updateGoal(goal);
  }

  @pragma('vm:entry-point')
  static Future<bool> onIosBackground(ServiceInstance service) async {
    return true;
  }

  @pragma('vm:entry-point')
  static void onStart(ServiceInstance service) async {
    DartPluginRegistrant.ensureInitialized();

    final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
        FlutterLocalNotificationsPlugin();

    final StepService stepService = StepService();
    await stepService.initService();
    
    final StepRepository repository = StepRepository();

    // Listen to repository changes or use a periodic check for the notification
    // to avoid flooding with too many updates, but frequent enough to feel "live"
    Timer.periodic(const Duration(seconds: 10), (timer) async {
       if (service is AndroidServiceInstance) {
          if (await service.isForegroundService()) {
             final steps = await repository.getTodaySteps();
             final goal = await stepService.getStepGoal();
             final calories = CalorieService.calculateCaloriesFromSteps(steps);
             final percentage = (steps / goal * 100).clamp(0, 100).toInt();

             flutterLocalNotificationsPlugin.show(
              notificationId,
              '👣 $steps steps',
              '🎯 Goal: $goal ($percentage%) | 🔥 $calories kcal',
              const NotificationDetails(
                android: AndroidNotificationDetails(
                  notificationChannelId,
                  'Step Tracker Service',
                  ongoing: true,
                  icon: '@mipmap/ic_launcher',
                  importance: Importance.low,
                  priority: Priority.low,
                  showWhen: false,
                  onlyAlertOnce: true,
                  styleInformation: BigTextStyleInformation(''),
                ),
              ),
            );
          }
       }
    });

    service.on('stopService').listen((event) {
      service.stopSelf();
    });
  }
}
