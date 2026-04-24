import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../../../core/res/app_colors.dart';
import '../../../onboarding/presentation/bloc/onboarding_provider.dart';
import '../../../../core/providers/fitness_provider.dart';
import '../widgets/progress_components.dart';
import '../widgets/interactive_progress_card.dart';
import '../../../heart_rate/presentation/pages/heart_rate_measure_screen.dart';
import '../../../../core/widgets/premium_refresh_indicator.dart';

enum ProgressViewType {
  steps,
  streak,
  weight,
  netCalories,
  heartRate,
}

class ProgressScreen extends StatefulWidget {
  final ProgressViewType initialView;
  const ProgressScreen({super.key, this.initialView = ProgressViewType.steps});

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  late ProgressViewType _selectedViewType;
  DateTime _currentDisplayedMonth = DateTime.now();

  @override
  void initState() {
    super.initState();
    _selectedViewType = widget.initialView;
  }

  @override
  void didUpdateWidget(ProgressScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialView != widget.initialView) {
      setState(() {
        _selectedViewType = widget.initialView;
      });
    }
  }

  void _onStatTap(ProgressViewType type) {
    if (type == ProgressViewType.heartRate) {
        Navigator.push(context, MaterialPageRoute(builder: (context) => HeartRateMeasureScreen()));
        return;
    }
    setState(() {
      _selectedViewType = type;
    });
  }

  void _changeMonth(int delta) {
    final newDate = DateTime(_currentDisplayedMonth.year, _currentDisplayedMonth.month + delta);
    final now = DateTime.now();
    
    // Constraint: MUST NOT go beyond current month
    if (newDate.isAfter(DateTime(now.year, now.month))) return;
    
    setState(() {
      _currentDisplayedMonth = newDate;
    });
  }

  @override
  Widget build(BuildContext context) {
    final onboarding = context.watch<OnboardingProvider>();
    final fitness = context.watch<FitnessProvider>();
    final theme = Theme.of(context);
    
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: PremiumRefreshIndicator(
          onRefresh: () => fitness.refreshSteps(),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Your Progress",
                  style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 28, fontWeight: FontWeight.bold),
                ).animate().fadeIn().slideY(begin: -0.1),

                const SizedBox(height: 32),

                // THE BIG DYNAMIC CARD
                GestureDetector(
                  onHorizontalDragEnd: (details) {
                    if (details.primaryVelocity! > 0) {
                      _changeMonth(-1); // Swipe Right -> Prev Month
                    } else if (details.primaryVelocity! < 0) {
                      _changeMonth(1); // Swipe Left -> Next Month
                    }
                  },
                  child: InteractiveProgressCard(
                    fitness: fitness,
                    viewType: _selectedViewType,
                    displayMonth: _currentDisplayedMonth,
                    onMonthChanged: _changeMonth,
                    onDateSelect: (newDate) {
                      setState(() {
                        _currentDisplayedMonth = DateTime(newDate.year, newDate.month);
                      });
                    },
                  ).animate().fadeIn(delay: 200.ms).scale(begin: const Offset(0.95, 0.95)),
                ),

                const SizedBox(height: 32),
                
                Text(
                  "OVERALL STATS",
                  style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.4), fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1),
                ),
                const SizedBox(height: 16),

                // Stats Grid
                GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 2,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  childAspectRatio: 1.1,
                  children: [
                    ProgressStatCard(
                      label: "Steps Today",
                      value: fitness.steps.toString(),
                      trend: "${((fitness.steps / 10000) * 100).toStringAsFixed(0)}% of goal",
                      isPositive: fitness.steps > 5000,
                      onTap: () => _onStatTap(ProgressViewType.steps),
                    ).animate().fadeIn(delay: 300.ms).slideX(begin: -0.1),
                    ProgressStatCard(
                      label: "Weight",
                      value: "${onboarding.weight.toStringAsFixed(1)} kg",
                      trend: "Goal: ${onboarding.targetWeight.toStringAsFixed(1)} kg",
                      isPositive: false,
                      onTap: () => _onStatTap(ProgressViewType.weight),
                    ).animate().fadeIn(delay: 400.ms).slideX(begin: 0.1),
                    ProgressStatCard(
                      label: "Current Streak",
                      value: "${fitness.streak} days",
                      trend: "Goal: ${fitness.maxStreak} max",
                      isPositive: true,
                      onTap: () => _onStatTap(ProgressViewType.streak),
                    ).animate().fadeIn(delay: 500.ms).slideX(begin: 0.1),
                    ProgressStatCard(
                      label: "Net Calories",
                      value: "${fitness.caloriesConsumed - fitness.caloriesBurned} kcal",
                      trend: fitness.caloriesConsumed < fitness.caloriesBurned ? "Calorie Deficit 🔻" : "Calorie Surplus 🔺",
                      isPositive: fitness.caloriesConsumed < fitness.caloriesBurned,
                      onTap: () => _onStatTap(ProgressViewType.netCalories),
                    ).animate().fadeIn(delay: 700.ms).slideX(begin: -0.1),
                    ProgressStatCard(
                      label: "Heart Rate",
                      value: fitness.lastHeartRate != null ? "${fitness.lastHeartRate} BPM" : "No Record Yet",
                      trend: "Pulse Tracking ❤️",
                      isPositive: true,
                      onTap: () => _onStatTap(ProgressViewType.heartRate),
                    ).animate().fadeIn(delay: 800.ms).slideX(begin: 0.1),
                  ],
                ),

                const SizedBox(height: 32),
                
                const SizedBox(height: 100), // Bottom padding
              ],
            ),
          ),
        ),
      ),
    );
  }


  Widget _buildLogButton(BuildContext context, OnboardingProvider provider) {
     return FloatingActionButton.extended(
      onPressed: () {
        double current = provider.weight;
        provider.addWeightLog(current - 0.2).then((_) {
          // Refresh fitness provider to pick up the new granular weight record
          context.read<FitnessProvider>().refreshSteps();
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Weight logged!"))
        );
      },
      backgroundColor: AppColors.primaryIndigo,
      label: const Text("Log Weight", style: TextStyle(fontWeight: FontWeight.bold)),
      icon: const Icon(Icons.add_rounded),
    ).animate().scale(delay: 1.seconds);
  }
}
