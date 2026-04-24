import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../../../../core/res/app_colors.dart';
import '../../../dashboard/presentation/pages/home_screen.dart';
import '../bloc/onboarding_provider.dart';
import 'name_input_screen.dart';
import '../../../../core/providers/fitness_provider.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  final List<String> _messages = [
    "Initializing your profile...",
    "Analyzing your lifestyle...",
    "Preparing your personalized system...",
  ];
  int _currentMessageIndex = 0;
  Timer? _messageTimer;

  @override
  void initState() {
    super.initState();
    _startMessageCycle();
    _navigateToNext();
  }

  void _startMessageCycle() {
    _messageTimer = Timer.periodic(const Duration(milliseconds: 1000), (timer) {
      if (_currentMessageIndex < _messages.length - 1) {
        if (mounted) {
          setState(() {
            _currentMessageIndex++;
          });
        }
      } else {
        timer.cancel();
      }
    });
  }

  void _navigateToNext() {
    // Reduced delay for snappier startup (1.5s vs 3.2s)
    Future.delayed(const Duration(milliseconds: 1500), () async {
      if (mounted) {
        final onboarding = context.read<OnboardingProvider>();
        final fitness = context.read<FitnessProvider>();
        
        // Parallel wait for all providers to signal completion
        await Future.wait([
          onboarding.initialized,
          fitness.initialized,
        ]).timeout(
          const Duration(seconds: 6),
          onTimeout: () => [debugPrint('Splash screen: Initialization timed out')],
        );

        final Widget nextScreen = onboarding.isOnboardingCompleted 
            ? const HomeScreen() 
            : const NameInputScreen();

        if (mounted) {
          Navigator.of(context).pushReplacement(
            PageRouteBuilder(
              pageBuilder: (context, animation, secondaryAnimation) => nextScreen,
              transitionsBuilder: (context, animation, secondaryAnimation, child) {
                return FadeTransition(opacity: animation, child: child);
              },
              transitionDuration: const Duration(milliseconds: 800),
            ),
          );
        }
      }
    });
  }

  @override
  void dispose() {
    _messageTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // Moving Mesh Gradient (Luxury feel)
          const _MeshGradientBackground(),
          
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Animated Premium Orb
                Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 160,
                      height: 160,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primaryIndigo.withOpacity(0.2),
                            blurRadius: 100,
                            spreadRadius: 20,
                          ),
                        ],
                      ),
                    )
                        .animate(onPlay: (controller) => controller.repeat(reverse: true))
                        .scale(begin: const Offset(1, 1), end: const Offset(1.15, 1.15), duration: 2.seconds, curve: Curves.easeInOutExpo),
                    
                    Container(
                      width: 90,
                      height: 90,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: [AppColors.primaryIndigo, AppColors.accentGreen],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                    )
                        .animate(onPlay: (controller) => controller.repeat())
                        .shimmer(duration: 3.seconds, color: Colors.white.withOpacity(0.2)),
                  ],
                ),
                const SizedBox(height: 80),
                
                // Dynamic Typography
                SizedBox(
                  height: 30,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 600),
                    transitionBuilder: (Widget child, Animation<double> animation) {
                      return FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0, 0.4),
                            end: Offset.zero,
                          ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic)),
                          child: child,
                        ),
                      );
                    },
                    child: Text(
                      _messages[_currentMessageIndex],
                      key: ValueKey<int>(_currentMessageIndex),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w400,
                        letterSpacing: -0.2,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MeshGradientBackground extends StatelessWidget {
  const _MeshGradientBackground();

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned(
          top: -100,
          right: -100,
          child: Container(
            width: 400,
            height: 400,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.primaryIndigo.withOpacity(0.08),
            ),
          ).animate(onPlay: (c) => c.repeat(reverse: true)).move(begin: const Offset(-20, -20), end: const Offset(20, 20), duration: 10.seconds),
        ),
        Positioned(
          bottom: -150,
          left: -100,
          child: Container(
            width: 500,
            height: 500,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.accentGreen.withOpacity(0.05),
            ),
          ).animate(onPlay: (c) => c.repeat(reverse: true)).move(begin: const Offset(30, 30), end: const Offset(-30, -30), duration: 12.seconds),
        ),
      ],
    );
  }
}
