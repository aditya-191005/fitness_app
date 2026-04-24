import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../../../../core/widgets/onboarding_scaffold.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/selection_card.dart';
import '../../../../core/res/app_data.dart';
import '../bloc/onboarding_provider.dart';
import 'activity_level_screen.dart';

class EatingHabitScreen extends StatefulWidget {
  const EatingHabitScreen({super.key});

  @override
  State<EatingHabitScreen> createState() => _EatingHabitScreenState();
}

class _EatingHabitScreenState extends State<EatingHabitScreen> {
  String? _selectedDiet;

  final List<Map<String, dynamic>> _options = AppData.dietOptions;

  @override
  Widget build(BuildContext context) {
    return OnboardingScaffold(
      step: 5,
      title: "What does your\ndiet look like?",
      subtext: "Your metabolism is built on what you feed it.",
      onBack: () => Navigator.of(context).pop(),
      onSkip: () => Navigator.of(context).push(_createRoute(const ActivityLevelScreen())),
      footer: PrimaryButton(
        text: "Continue",
        onPressed: _selectedDiet != null
            ? () {
                context.read<OnboardingProvider>().setDiet(_selectedDiet!);
                Navigator.of(context).push(_createRoute(const ActivityLevelScreen()));
              }
            : null,
      ).animate().fadeIn(delay: 400.ms).slideY(begin: 0.1),
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 24),
        itemCount: _options.length,
        separatorBuilder: (_, __) => const SizedBox(height: 16),
        itemBuilder: (context, index) {
          final opt = _options[index];
          return SelectionCard(
            title: opt['title'],
            description: opt['desc'],
            iconWidget: _buildDietSymbol(opt['symbol'], opt['color']),
            accentColor: opt['color'],
            isSelected: _selectedDiet == opt['title'],
            onTap: () {
              setState(() {
                _selectedDiet = opt['title'];
              });
            },
          ).animate().fadeIn(delay: (100 * index).ms).slideX(begin: 0.05);
        },
      ),
    );
  }

  Route _createRoute(Widget page) {
    // ... animation code ...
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
  Widget _buildDietSymbol(String symbol, Color color) {
     final bool isCircle = symbol != 'non-veg';
     return _DietSymbol(color: color, isCircle: isCircle);
  }
}

class _DietSymbol extends StatelessWidget {
  final Color color;
  final bool isCircle;

  const _DietSymbol({required this.color, required this.isCircle});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        border: Border.all(color: color.withOpacity(0.8), width: 2),
        borderRadius: BorderRadius.circular(8),
      ),
      padding: const EdgeInsets.all(8),
      child: Center(
        child: isCircle
            ? Container(
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                ),
              )
            : CustomPaint(
                size: const Size(20, 20),
                painter: _TrianglePainter(color),
              ),
      ),
    );
  }
}

class _TrianglePainter extends CustomPainter {
  final Color color;
  _TrianglePainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final path = Path();
    path.moveTo(size.width / 2, 0);
    path.lineTo(size.width, size.height);
    path.lineTo(0, size.height);
    path.close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}
