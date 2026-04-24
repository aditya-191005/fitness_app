import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'core/res/app_colors.dart';
import 'core/res/app_theme.dart';
import 'package:google_fonts/google_fonts.dart';
import 'features/onboarding/presentation/bloc/onboarding_provider.dart';
import 'features/onboarding/presentation/pages/splash_screen.dart';
import 'core/providers/fitness_provider.dart';
import 'core/providers/theme_provider.dart';
import 'core/services/work_manager_service.dart';
import 'core/services/background_step_service.dart';
import 'core/providers/step_tracking_monitor.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Firebase must be initialized before any other Firebase-related code
  await Firebase.initializeApp();
  
  // Initialize background services without blocking the main UI thread
  BackgroundStepService.initializeService().catchError((e) => debugPrint("Step service init error: $e"));
  
  WorkManagerService.initialize();
  WorkManagerService.scheduleStepSync();
  
  runApp(const FitnessTrackerApp());
}

class FitnessTrackerApp extends StatelessWidget {
  const FitnessTrackerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => OnboardingProvider()),
        ChangeNotifierProvider(create: (_) => FitnessProvider()),
        ChangeNotifierProvider(create: (_) => StepTrackingMonitor()),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, child) {
          return MaterialApp(
            title: 'FitForge AI',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: themeProvider.themeMode,
            initialRoute: '/',
            routes: {
              '/': (context) => const SplashScreen(),
              '/onboarding': (context) => const SplashScreen(),
            },
          );
        },
      ),
    );
  }
}
