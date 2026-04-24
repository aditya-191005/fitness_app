import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../../../../core/res/app_colors.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/onboarding_scaffold.dart';
import '../../../../core/widgets/input_control_group.dart';
import '../bloc/onboarding_provider.dart';
import 'eating_habit_screen.dart';

class WeightInputScreen extends StatefulWidget {
  const WeightInputScreen({super.key});

  @override
  State<WeightInputScreen> createState() => _WeightInputScreenState();
}

class _WeightInputScreenState extends State<WeightInputScreen> {
  double _weightKg = 70;

  @override
  void initState() {
    super.initState();
    // 🧠 Move initial values to initState to avoid build-phase issues
    final provider = context.read<OnboardingProvider>();
    _weightKg = provider.weight;
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<OnboardingProvider>();
    
    return OnboardingScaffold(
      step: 4,
      totalSteps: 7,
      title: "What is your\nweight?",
      subtext: "Weight management is 70% of the fitness puzzle.",
      onBack: () => Navigator.of(context).pop(),
      onSkip: () => Navigator.of(context).push(_createRoute(const EatingHabitScreen())),
      footer: PrimaryButton(
        text: "Continue",
        onPressed: () {
          context.read<OnboardingProvider>().setWeight(_weightKg);
          Navigator.of(context).push(_createRoute(const EatingHabitScreen()));
        },
      ).animate().fadeIn(delay: 400.ms).slideY(begin: 0.1),
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          children: [
            // Unit Toggle
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.04),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _ToggleItem(
                    label: "KG",
                    isSelected: provider.isMetricWeight,
                    onTap: () => provider.setUnitWeight(true),
                  ),
                  _ToggleItem(
                    label: "LBS",
                    isSelected: !provider.isMetricWeight,
                    onTap: () => provider.setUnitWeight(false),
                  ),
                ],
              ),
            ).animate().fadeIn(delay: 100.ms),
            
            const SizedBox(height: 60),
            
            InputControlGroup(
              title: "YOUR WEIGHT",
              value: provider.isMetricWeight ? _weightKg : (_weightKg * 2.20462),
              min: provider.isMetricWeight ? 30 : 60,
              max: provider.isMetricWeight ? 250 : 500,
              step: provider.isMetricWeight ? 0.1 : 0.5, 
              unit: provider.isMetricWeight ? "kg" : "lbs",
              onChanged: (val) {
                setState(() {
                  if (provider.isMetricWeight) {
                    _weightKg = val;
                  } else {
                    _weightKg = val / 2.20462;
                  }
                });
              },
            ),
            
            const SizedBox(height: 32),
            
            // Dynamic status feedback
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.03),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.fitness_center_rounded, size: 16, color: AppColors.primaryIndigo),
                  const SizedBox(width: 8),
                  Text(
                    _getWeightStatus(_weightKg),
                    style: const TextStyle(color: Colors.white38, fontSize: 13, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ).animate().fadeIn(delay: 400.ms),
          ],
        ),
      ),
    );
  }

  String _getWeightStatus(double weight) {
    if (weight < 50) return "Lightweight / Efficient";
    if (weight < 90) return "Athletic / Balanced";
    return "Strength / Maximum Power";
  }

  Route _createRoute(Widget page) {
    return PageRouteBuilder(
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        return FadeTransition(opacity: animation, child: child);
      },
    );
  }
}

class _ToggleItem extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _ToggleItem({required this.label, required this.isSelected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white.withOpacity(0.1) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.white38,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}
