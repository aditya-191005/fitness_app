import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../../../../core/res/app_colors.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/onboarding_scaffold.dart';
import '../../../../core/widgets/input_control_group.dart';
import '../bloc/onboarding_provider.dart';
import 'weight_input_screen.dart';

class HeightInputScreen extends StatefulWidget {
  const HeightInputScreen({super.key});

  @override
  State<HeightInputScreen> createState() => _HeightInputScreenState();
}

class _HeightInputScreenState extends State<HeightInputScreen> {
  double _heightCm = 170;

  @override
  void initState() {
    super.initState();
    // 🧠 Move initial values to initState to avoid build-phase issues
    final provider = context.read<OnboardingProvider>();
    _heightCm = provider.height;
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<OnboardingProvider>();
    
    return OnboardingScaffold(
      step: 3,
      title: "How tall are\nyou?",
      subtext: "Precision helps us calibrate your daily energy requirements.",
      onBack: () => Navigator.of(context).pop(),
      onSkip: () => Navigator.of(context).push(_createRoute(const WeightInputScreen())),
      footer: PrimaryButton(
        text: "Continue",
        onPressed: () {
          provider.setHeight(_heightCm);
          Navigator.of(context).push(_createRoute(const WeightInputScreen()));
        },
      ).animate().fadeIn(delay: 500.ms).slideY(begin: 0.1),
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          children: [
            // Unit Toggle (Luxury Toggle)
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
                    label: "CM",
                    isSelected: provider.isMetricHeight,
                    onTap: () => provider.setUnitHeight(true),
                  ),
                  _ToggleItem(
                    label: "FT/IN",
                    isSelected: !provider.isMetricHeight,
                    onTap: () => provider.setUnitHeight(false),
                  ),
                ],
              ),
            ).animate().fadeIn(delay: 100.ms),
            
            const SizedBox(height: 60),
            
            InputControlGroup(
              title: "YOUR HEIGHT",
              value: provider.isMetricHeight 
                  ? _heightCm 
                  : (_heightCm / 2.54), 
              min: provider.isMetricHeight ? 100 : 40,
              max: provider.isMetricHeight ? 250 : 100,
              unit: provider.isMetricHeight ? "cm" : "",
              valueFormatter: provider.isMetricHeight 
                  ? null 
                  : (val) {
                      final feet = (val / 12).floor();
                      final inches = (val % 12).round();
                      return "$feet' $inches\"";
                    },
              onChanged: (val) {
                setState(() {
                  if (provider.isMetricHeight) {
                    _heightCm = val;
                  } else {
                    _heightCm = val * 2.54;
                  }
                });
              },
            ),
          ],
        ),
      ),
    );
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
