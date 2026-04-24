import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../../../../core/res/app_colors.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/onboarding_scaffold.dart';
import '../bloc/onboarding_provider.dart';
import 'height_input_screen.dart';

class GenderSelectionScreen extends StatefulWidget {
  const GenderSelectionScreen({super.key});

  @override
  State<GenderSelectionScreen> createState() => _GenderSelectionScreenState();
}

class _GenderSelectionScreenState extends State<GenderSelectionScreen> {
  String? _selectedGender;

  void _selectGender(String gender) {
    if (_selectedGender != gender) {
      HapticFeedback.mediumImpact();
    }
    setState(() {
      _selectedGender = gender;
    });
  }

  @override
  Widget build(BuildContext context) {
    return OnboardingScaffold(
      step: 2,
      title: "Choose your\nidentity",
      subtext: "Personalization helps us deliver 24% more accurate results.",
      onBack: () => Navigator.of(context).pop(),
      onSkip: () => Navigator.of(context).push(_createRoute(const HeightInputScreen())),
      footer: PrimaryButton(
        text: "Continue",
        onPressed: _selectedGender != null
            ? () {
                context.read<OnboardingProvider>().setGender(_selectedGender!);
                Navigator.of(context).push(_createRoute(const HeightInputScreen()));
              }
            : null,
      ).animate().fadeIn(delay: 500.ms).slideY(begin: 0.1),
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          children: [
            _GenderCard(
              label: "Male",
              icon: Icons.male_rounded,
              isSelected: _selectedGender == "Male",
              accentColor: Colors.blue.withOpacity(0.15),
              onTap: () => _selectGender("Male"),
            ).animate().fadeIn(delay: 100.ms).slideX(begin: 0.05),
            const SizedBox(height: 16),
            _GenderCard(
              label: "Female",
              icon: Icons.female_rounded,
              isSelected: _selectedGender == "Female",
              accentColor: Colors.pink.withOpacity(0.15),
              onTap: () => _selectGender("Female"),
            ).animate().fadeIn(delay: 200.ms).slideX(begin: 0.05),
            const SizedBox(height: 16),
            _GenderCard(
              label: "Prefer not to say",
              icon: Icons.radio_button_off_rounded,
              isSelected: _selectedGender == "Other",
              accentColor: Colors.indigo.withOpacity(0.15),
              onTap: () => _selectGender("Other"),
            ).animate().fadeIn(delay: 300.ms).slideX(begin: 0.05),
          ],
        ),
      ),
    );
  }

  Route _createRoute(Widget page) {
    return PageRouteBuilder(
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0.05, 0),
              end: Offset.zero,
            ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic)),
            child: child,
          ),
        );
      },
      transitionDuration: const Duration(milliseconds: 400),
    );
  }
}

class _GenderCard extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final Color accentColor;
  final VoidCallback onTap;

  const _GenderCard({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.accentColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedScale(
        scale: isSelected ? 1.02 : 1.0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutBack,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 24),
          decoration: BoxDecoration(
            color: isSelected ? accentColor : Colors.white.withOpacity(0.03),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: isSelected ? Colors.white.withOpacity(0.4) : Colors.white.withOpacity(0.05),
              width: 1,
            ),
            boxShadow: isSelected ? [
              BoxShadow(
                color: accentColor.withOpacity(0.3),
                blurRadius: 20,
                spreadRadius: 0,
              )
            ] : [],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isSelected ? Colors.white24 : Colors.white.withOpacity(0.05),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  color: isSelected ? Colors.white : Colors.white38,
                  size: 26,
                ),
              ),
              const SizedBox(width: 20),
              Text(
                label,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                  color: isSelected ? Colors.white : Colors.white70,
                  letterSpacing: -0.5,
                ),
              ),
              const Spacer(),
              if (isSelected)
                const Icon(
                  Icons.check_circle_rounded,
                  color: Colors.white,
                  size: 24,
                ).animate().scale(curve: Curves.easeOutBack),
            ],
          ),
        ),
      ),
    );
  }
}

