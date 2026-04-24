import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../../../../core/res/app_colors.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/onboarding_scaffold.dart';
import '../../../../core/widgets/input_control_group.dart';
import '../bloc/onboarding_provider.dart';
import 'gender_selection_screen.dart';

class NameInputScreen extends StatefulWidget {
  const NameInputScreen({super.key});

  @override
  State<NameInputScreen> createState() => _NameInputScreenState();
}

class _NameInputScreenState extends State<NameInputScreen> {
  final TextEditingController _nameController = TextEditingController();
  double _age = 25;
  bool _isButtonEnabled = false;

  @override
  void initState() {
    super.initState();
    final provider = context.read<OnboardingProvider>();
    _age = provider.age.toDouble();
    
    _nameController.addListener(() {
      setState(() {
        _isButtonEnabled = _nameController.text.trim().isNotEmpty;
      });
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return OnboardingScaffold(
      step: 1,
      title: "Tell us about\nyourself",
      subtext: "We use this to calibrate your metabolic engine.",
      onSkip: () => Navigator.of(context).push(_createRoute(const GenderSelectionScreen())),
      footer: PrimaryButton(
        text: "Continue",
        onPressed: _isButtonEnabled
            ? () {
                final provider = context.read<OnboardingProvider>();
                provider.setUserName(_nameController.text);
                provider.setAge(_age.toInt());
                Navigator.of(context).push(_createRoute(const GenderSelectionScreen()));
              }
            : null,
      ).animate().fadeIn(delay: 500.ms).slideY(begin: 0.1),
      child: SingleChildScrollView(
        child: Column(
          children: [
            // Premium Name Field
            TextField(
              controller: _nameController,
              autofocus: true,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
              decoration: InputDecoration(
                hintText: "Full Name",
                prefixIcon: const Icon(Icons.person_outline_rounded, color: Colors.white24, size: 22),
                filled: true,
                fillColor: Colors.white.withOpacity(0.04),
                contentPadding: const EdgeInsets.symmetric(vertical: 22, horizontal: 20),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                  borderSide: BorderSide(color: Colors.white.withOpacity(0.05)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                  borderSide: const BorderSide(color: AppColors.primaryIndigo, width: 1.5),
                ),
              ),
            ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.1),
            
            const SizedBox(height: 60),
            
            InputControlGroup(
              title: "HOW OLD ARE YOU?",
              value: _age,
              min: 8,
              max: 99,
              unit: "years",
              onChanged: (val) {
                setState(() {
                  _age = val;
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
