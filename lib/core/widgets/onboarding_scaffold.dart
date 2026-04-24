import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../res/app_colors.dart';

class OnboardingScaffold extends StatelessWidget {
  final int step;
  final int totalSteps;
  final String title;
  final String subtext;
  final Widget child;
  final VoidCallback? onBack;
  final VoidCallback? onSkip;
  final Widget? footer;

  const OnboardingScaffold({
    super.key,
    required this.step,
    this.totalSteps = 7,
    required this.title,
    required this.subtext,
    required this.child,
    this.onBack,
    this.onSkip,
    this.footer,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Luxury Header Navigation
              Row(
                children: [
                  SizedBox(
                    width: 48,
                    child: onBack != null
                        ? IconButton(
                            onPressed: onBack,
                            padding: EdgeInsets.zero,
                            alignment: Alignment.centerLeft,
                            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20, color: Colors.white70),
                          )
                        : null,
                  ),
                  
                  // Thinner, Animated Progress Bar
                  Expanded(
                    child: Container(
                      height: 2,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(1),
                      ),
                      child: Stack(
                        children: [
                          AnimatedFractionallySizedBox(
                            duration: const Duration(milliseconds: 600),
                            curve: Curves.easeInOutExpo,
                            alignment: Alignment.centerLeft,
                            widthFactor: step / totalSteps,
                            child: Container(
                              decoration: BoxDecoration(
                                gradient: AppColors.primaryGradient,
                                borderRadius: BorderRadius.circular(1),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.primaryIndigo.withOpacity(0.3),
                                    blurRadius: 4,
                                    spreadRadius: 0,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  
                  SizedBox(
                    width: 48,
                    child: onSkip != null
                        ? TextButton(
                            onPressed: onSkip,
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.zero,
                              alignment: Alignment.centerRight,
                            ),
                            child: const Text(
                              "Skip",
                              style: TextStyle(
                                color: AppColors.textTertiary, 
                                fontWeight: FontWeight.w500,
                                fontSize: 13,
                              ),
                            ),
                          )
                        : null,
                  ),
                ],
              ),
              const SizedBox(height: 48),
              
              // Animated Headings
              Text(
                title,
                style: const TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.bold,
                  letterSpacing: -1,
                  height: 1.1,
                ),
              ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.1, curve: Curves.easeOutCubic),
              const SizedBox(height: 12),
              Text(
                subtext,
                style: const TextStyle(
                  fontSize: 17,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w400,
                ),
              ).animate().fadeIn(delay: 150.ms, duration: 400.ms).slideY(begin: 0.1, curve: Curves.easeOutCubic),
              
              const SizedBox(height: 48),
              
              Expanded(child: child),
              
              if (footer != null) ...[
                footer!,
                const SizedBox(height: 12),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
