import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../../../../core/widgets/onboarding_scaffold.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/selection_card.dart';
import '../../../../core/res/app_data.dart';
import '../bloc/onboarding_provider.dart';
import 'permission_setup_screen.dart';

class ActivityLevelScreen extends StatefulWidget {
  const ActivityLevelScreen({super.key});

  @override
  State<ActivityLevelScreen> createState() => _ActivityLevelScreenState();
}

class _ActivityLevelScreenState extends State<ActivityLevelScreen> {
  String? _selectedLevel;

  final List<Map<String, dynamic>> _options = AppData.activityLevelOptions;

  @override
  Widget build(BuildContext context) {
    return OnboardingScaffold(
      step: 6,
      title: "How active are you?",
      subtext: "This helps us calculate your daily caloric needs.",
      onBack: () => Navigator.of(context).pop(),
      onSkip: () => Navigator.of(context).push(_createRoute(const PermissionSetupScreen())),
      footer: PrimaryButton(
        text: "Finish",
        onPressed: _selectedLevel != null
            ? () {
                context.read<OnboardingProvider>().setActivityLevel(_selectedLevel!);
                Navigator.of(context).push(_createRoute(const PermissionSetupScreen()));
              }
            : null,
      ).animate().fadeIn(delay: 400.ms).slideY(begin: 0.1),
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 24), // Added horizontal padding to prevent clip
        itemCount: _options.length,
        separatorBuilder: (_, __) => const SizedBox(height: 16),
        itemBuilder: (context, index) {
          final opt = _options[index];
          return SelectionCard(
            title: opt['title'],
            description: opt['desc'],
            icon: opt['icon'],
            accentColor: opt['color'],
            isSelected: _selectedLevel == opt['title'],
            onTap: () {
              setState(() {
                _selectedLevel = opt['title'];
              });
            },
          ).animate().fadeIn(delay: (100 * index).ms).slideX(begin: 0.05);
        },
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
              begin: const Offset(0.1, 0),
              end: Offset.zero,
            ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic)),
            child: child,
          ),
        );
      },
      transitionDuration: const Duration(milliseconds: 300),
    );
  }
}
