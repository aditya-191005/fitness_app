import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../bloc/onboarding_provider.dart';
import '../../../../core/res/app_colors.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/onboarding_scaffold.dart';
import '../../../dashboard/presentation/pages/home_screen.dart';

class SuccessOnboardingScreen extends StatefulWidget {
  const SuccessOnboardingScreen({super.key});

  @override
  State<SuccessOnboardingScreen> createState() => _SuccessOnboardingScreenState();
}

class _SuccessOnboardingScreenState extends State<SuccessOnboardingScreen> {
  bool _isFinalized = false;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) {
        setState(() {
          _isFinalized = true;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return OnboardingScaffold(
      step: 7,
      totalSteps: 7,
      title: _isFinalized ? "You're all set!" : "Finalizing your\nsystem...",
      subtext: _isFinalized 
          ? "Your personalized fitness journey is ready to begin."
          : "Optimizing your nutrition and activity plan.",
      footer: _isFinalized 
          ? PrimaryButton(
              text: "Enter Dashboard",
              onPressed: () {
                context.read<OnboardingProvider>().finalizeOnboarding();
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const HomeScreen()),
                  (route) => false,
                );
              },
            ).animate().fadeIn().scale()
          : null,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (!_isFinalized)
              Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 200,
                    height: 200,
                    child: CircularProgressIndicator(
                      strokeWidth: 8,
                      color: AppColors.primaryIndigo.withOpacity(0.3),
                    ),
                  ),
                  SizedBox(
                    width: 200,
                    height: 200,
                    child: const CircularProgressIndicator(
                      strokeWidth: 8,
                      color: AppColors.primaryIndigo,
                    ).animate(onPlay: (c) => c.repeat()).rotate(duration: 2.seconds),
                  ),
                  const Icon(Icons.bolt_rounded, size: 80, color: AppColors.primaryIndigo)
                    .animate(onPlay: (c) => c.repeat(reverse: true))
                    .scale(begin: const Offset(0.8, 0.8), end: const Offset(1.2, 1.2), duration: 1.seconds),
                ],
              )
            else
              const Icon(Icons.check_circle_outline_rounded, size: 120, color: AppColors.accentGreen)
                .animate()
                .scale(duration: 600.ms, curve: Curves.elasticOut)
                .fadeIn(),
          ],
        ),
      ),
    );
  }
}
