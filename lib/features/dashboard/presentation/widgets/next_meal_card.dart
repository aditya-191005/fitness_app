import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/models/meal_model.dart';
import '../../../../core/res/app_colors.dart';
import '../../../diet/presentation/pages/food_log_screen.dart';

class NextMealCard extends StatefulWidget {
  final Meal meal;
  final VoidCallback onComplete;

  const NextMealCard({
    super.key,
    required this.meal,
    required this.onComplete,
  });

  @override
  State<NextMealCard> createState() => _NextMealCardState();
}

class _NextMealCardState extends State<NextMealCard> with SingleTickerProviderStateMixin {
  bool _isCompleting = false;
  bool _showSuccess = false;
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
       vsync: this,
       duration: const Duration(milliseconds: 1000),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  void _handleComplete() async {
    if (_isCompleting) return;
    
    setState(() => _isCompleting = true);
    HapticFeedback.heavyImpact();
    
    _pulseController.repeat(reverse: true);
    
    // Simulate some logic delay and show the "morphing"
    await Future.delayed(const Duration(milliseconds: 800));
    
    if (mounted) {
      setState(() {
        _showSuccess = true;
      });
    }

    // Success feedback haptic
    HapticFeedback.lightImpact();
    await Future.delayed(const Duration(milliseconds: 1500));
    
    widget.onComplete();
    
    if (mounted) {
       setState(() {
         _isCompleting = false;
         _showSuccess = false;
       });
       _pulseController.stop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _pulseController,
      builder: (context, child) {
        return Container(
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: _showSuccess 
                  ? AppColors.accentGreen.withOpacity(0.2 * _pulseController.value + 0.1)
                  : Colors.black.withOpacity(Theme.of(context).brightness == Brightness.dark ? 0.2 : 0.05),
                blurRadius: _showSuccess ? 30 : 20,
                spreadRadius: _showSuccess ? 5 : 0,
                offset: const Offset(0, 10),
              )
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: child,
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          border: Border.all(
            color: _showSuccess 
              ? AppColors.accentGreen.withOpacity(0.3)
              : Theme.of(context).colorScheme.onSurface.withOpacity(0.08)
          ),
          gradient: LinearGradient(
            colors: [
              Theme.of(context).colorScheme.onSurface.withOpacity(0.08),
              Theme.of(context).colorScheme.onSurface.withOpacity(0.02),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.meal.time,
                          style: TextStyle(
                            color: AppColors.primaryIndigo.withOpacity(0.8),
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          widget.meal.title,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.onSurface,
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.05),
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        widget.meal.emoji ?? '🍽️',
                        style: const TextStyle(fontSize: 24),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  widget.meal.foodItems.map((e) => e.name).join(', '),
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildMacroInfo("Calories", "${widget.meal.calories}", "kcal"),
                    _buildMacroInfo("Protein", "${widget.meal.protein.toInt()}", "g"),
                    _buildMacroInfo("Carbs", "${widget.meal.carbs.toInt()}", "g"),
                    _buildMacroInfo("Fats", "${widget.meal.fats.toInt()}", "g"),
                  ],
                ),
                const SizedBox(height: 24),
                _buildCompleteButton(),
              ],
            ).animate(target: _showSuccess ? 1 : 0).blur(begin: Offset.zero, end: const Offset(5, 5)).fade(begin: 1.0, end: 0.3),
            
            if (_showSuccess)
              Positioned.fill(
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: const BoxDecoration(
                          color: AppColors.accentGreen,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.check_rounded, color: Colors.white, size: 40),
                      ).animate().scale(duration: 400.ms, curve: Curves.elasticOut),
                      const SizedBox(height: 16),
                      const Text(
                        "Meal Completed",
                        style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                      ).animate().fadeIn(delay: 100.ms).slideY(begin: 0.2),
                      const SizedBox(height: 8),
                      Text(
                        "+${widget.meal.calories} kcal | ${widget.meal.protein.toInt()}g Protein | ${widget.meal.carbs.toInt()}g Carbs",
                        style: const TextStyle(color: AppColors.accentGreen, fontSize: 13, fontWeight: FontWeight.bold),
                      ).animate().fadeIn(delay: 300.ms).slideY(begin: 0.2),
                    ],
                  ),
                ),
              ),
            
          ],
        ),
      ),
    );
  }

  Widget _buildMacroInfo(String label, String value, String unit) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.3), fontSize: 10, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              value,
              style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(width: 2),
            Text(
              unit,
              style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.3), fontSize: 10),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildCompleteButton() {
    return Container(
      width: double.infinity,
      height: 56,
      decoration: BoxDecoration(
        gradient: _isCompleting ? AppColors.accentGradient : AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: (_isCompleting ? AppColors.accentGreen : AppColors.primaryIndigo).withOpacity(0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: _handleComplete,
          borderRadius: BorderRadius.circular(16),
          child: Center(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: _isCompleting
                  ? const SizedBox(
                      height: 24,
                      width: 24,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 3,
                      ),
                    )
                  : const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.restaurant_rounded, color: Colors.white),
                        SizedBox(width: 8),
                        Text(
                          "COMPLETE MEAL",
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ).animate(target: _isCompleting ? 1 : 0).scale(begin: const Offset(1, 1), end: const Offset(0.95, 0.95)),
    );
  }
}
