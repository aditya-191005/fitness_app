import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../../../../core/res/app_colors.dart';
import '../../../../core/widgets/streak_badge.dart';
import '../../../onboarding/presentation/bloc/onboarding_provider.dart';
import '../../../profile/presentation/pages/profile_screen.dart';
import '../../../diet/presentation/pages/diet_screen.dart';
import '../../../progress/presentation/pages/progress_screen.dart';
import '../widgets/streak_calendar_modal.dart';
import '../widgets/next_meal_card.dart';
import '../widgets/bmi_section.dart';
import '../widgets/profile_completion_widgets.dart';
import '../../../../core/widgets/step_tracking_warning_banner.dart';
import '../../../../core/providers/step_tracking_monitor.dart';
import '../../../../core/providers/fitness_provider.dart';
import '../../../../core/models/meal_model.dart';
import '../../../../core/services/calorie_service.dart';
import '../../../../core/widgets/premium_refresh_indicator.dart';
import '../../../../core/services/insights_engine.dart';
import '../widgets/heart_rate_widget.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  ProgressViewType _pendingProgressView = ProgressViewType.steps;
  
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<StepTrackingMonitor>().checkStatus();
    });
  }
  
  void _showStreakCalendar() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => const StreakCalendarModal(),
    );
  }

  void _onTabChanged(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  Widget _buildContent(OnboardingProvider provider) {
    switch (_selectedIndex) {
      case 0:
        return _buildDashboard(provider);
      case 1:
        return const DietScreen();
      case 2:
        return ProgressScreen(initialView: _pendingProgressView);
      case 3:
        return const ProfileScreen();
      default:
        return _buildDashboard(provider);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<OnboardingProvider>();
    final theme = Theme.of(context);
    
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: _buildContent(provider),
      bottomNavigationBar: _buildBottomNav(theme),
    );
  }

  Widget _buildDashboard(OnboardingProvider provider) {
    return Consumer<FitnessProvider>(
      builder: (context, fitness, child) {
        fitness.calculateTarget(provider);

        return SafeArea(
          bottom: false,
          child: PremiumRefreshIndicator(
            onRefresh: () async {
              await fitness.refreshSteps();
              await context.read<StepTrackingMonitor>().checkStatus();
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(provider, fitness),
                  const SizedBox(height: 32),
                  if (provider.profileCompletionPercentage < 1.0)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 24),
                      child: ProfilePromptCard(
                        onTap: () => _onTabChanged(3),
                        onDismiss: () {},
                      ),
                    ).animate().fadeIn().slideY(begin: 0.1),
                  const StepTrackingWarningBanner(),
                  GestureDetector(
                    onTap: () {
                      setState(() => _pendingProgressView = ProgressViewType.steps);
                      _onTabChanged(2);
                    },
                    child: _buildPremiumStepsCard(fitness.steps, fitness.stepGoal, fitness.distance, fitness.caloriesBurned),
                  ),
                  const SizedBox(height: 16),
                  HeartRateWidget()
                    .animate().fadeIn(delay: 250.ms).slideY(begin: 0.1),
                  const SizedBox(height: 24),
                  GestureDetector(
                    onTap: () {
                      setState(() => _pendingProgressView = ProgressViewType.netCalories);
                      _onTabChanged(2);
                    },
                    child: _buildMacrosCard(fitness.caloriesConsumed, fitness.targetCalories, fitness),
                  ),
                  const SizedBox(height: 32),
                  BmiSection(weight: provider.weight, height: provider.height)
                    .animate().fadeIn(delay: 400.ms).slideY(begin: 0.1),
                  const SizedBox(height: 32),
                  _buildNextMealSection(fitness),
                  const SizedBox(height: 100),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildPremiumStepsCard(int steps, int targetSteps, double distance, int calories) {
    final double progress = (steps / targetSteps).clamp(0.0, 1.0);

    return ClipRRect(
      borderRadius: BorderRadius.circular(32),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Colors.white.withOpacity(0.08),
                Colors.white.withOpacity(0.03),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(32),
            border: Border.all(color: Colors.white.withOpacity(0.1)),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 120, height: 120,
                        child: CircularProgressIndicator(
                          value: 1.0, strokeWidth: 12,
                          color: Colors.white.withOpacity(0.05),
                          strokeCap: StrokeCap.round,
                        ),
                      ),
                      Animate(
                        target: progress,
                      ).custom(
                        duration: 1.seconds,
                        curve: Curves.easeOutCubic,
                        builder: (context, value, child) => SizedBox(
                          width: 120, height: 120,
                          child: CircularProgressIndicator(
                            value: value, strokeWidth: 12,
                            color: AppColors.primaryIndigo,
                            strokeCap: StrokeCap.round,
                          ),
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.directions_walk_rounded, color: Colors.white.withOpacity(0.2), size: 30),
                          Animate(
                            target: progress,
                          ).custom(
                            duration: 1.seconds,
                            curve: Curves.easeOutCubic,
                            builder: (context, value, child) => Text(
                              "${(value * 100).toInt()}%",
                              style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(width: 32),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Current Steps", style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 13, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 4),
                        TweenAnimationBuilder<double>(
                          tween: Tween<double>(begin: 0, end: steps.toDouble()),
                          duration: 1.seconds,
                          curve: Curves.easeOutCubic,
                          builder: (context, value, child) => Text(
                            "${value.toInt()}",
                            style: const TextStyle(color: Colors.white, fontSize: 42, fontWeight: FontWeight.bold, letterSpacing: -1),
                          ),
                        ),
                        Text("Goal: $targetSteps", style: TextStyle(color: Colors.white.withOpacity(0.2), fontSize: 14, fontWeight: FontWeight.w500)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.03),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildStatItem(Icons.social_distance_rounded, "Distance", "${distance.toStringAsFixed(2)} km", Colors.cyanAccent),
                    Container(width: 1, height: 30, color: Colors.white10),
                    _buildStatItem(Icons.local_fire_department_rounded, "Calories", "$calories kcal", Colors.orangeAccent),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.1);
  }

  Widget _buildStatItem(IconData icon, String label, String value, Color color) {
    return Column(
      children: [
        Row(
          children: [
            Icon(icon, color: color, size: 16),
            const SizedBox(width: 4),
            Text(label, style: TextStyle(color: Colors.white.withOpacity(0.3), fontSize: 11, fontWeight: FontWeight.w500)),
          ],
        ),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _buildStepsCard(int steps, int targetSteps) {
    // Legacy fallback, replaced by _buildPremiumStepsCard
    return const SizedBox();
  }

  Widget _buildHeader(OnboardingProvider provider, FitnessProvider fitness) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "${fitness.getGreeting()},",
              style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5), fontSize: 13, fontWeight: FontWeight.w500),
            ),
            Text(
              provider.userName.isNotEmpty ? provider.userName : "Athlete",
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurface, 
                fontSize: 22, 
                fontWeight: FontWeight.bold,
                letterSpacing: -0.5,
              ),
            ),
          ],
        ),
        Row(
          children: [
            StreakBadge(
              streak: fitness.streak,
              onTap: _showStreakCalendar,
            ).animate().fadeIn(delay: 100.ms).scale(),
            const SizedBox(width: 16),
            GestureDetector(
              onTap: () => _onTabChanged(3),
              child: Hero(
                tag: 'profile_image_home',
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.primaryIndigo.withOpacity(0.2), width: 2),
                    image: provider.profileImagePath != null 
                      ? DecorationImage(
                          image: FileImage(File(provider.profileImagePath!)),
                          fit: BoxFit.cover,
                        )
                      : null,
                    color: AppColors.primaryIndigo.withOpacity(0.1),
                  ),
                  child: provider.profileImagePath == null 
                    ? Icon(Icons.person_outline_rounded, color: AppColors.primaryIndigo.withOpacity(0.7), size: 24)
                    : null,
                ),
              ),
            ),
          ],
        ),
      ],
    ).animate().fadeIn().slideY(begin: -0.1, duration: 400.ms);
  }


  Widget _buildMacrosCard(int kcal, int target, FitnessProvider fitness) {
    final int net = kcal - fitness.caloriesBurned;
    final double progress = (kcal / target).clamp(0.0, 1.0);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.white.withOpacity(0.08),
            Colors.white.withOpacity(0.03),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: Row(
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 100, height: 100,
                child: CircularProgressIndicator(
                  value: 1.0, strokeWidth: 8,
                  color: Theme.of(context).colorScheme.onSurface.withOpacity(0.05),
                  strokeCap: StrokeCap.round,
                ),
              ),
              SizedBox(
                width: 100, height: 100,
                child: CircularProgressIndicator(
                  value: progress, strokeWidth: 8,
                  color: Colors.orangeAccent,
                  strokeCap: StrokeCap.round,
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(net.toString(), style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 22, fontWeight: FontWeight.bold)),
                  Text("NET kcal", style: TextStyle(color: net < 0 ? AppColors.accentGreen : Colors.orangeAccent, fontSize: 10, fontWeight: FontWeight.bold)),
                ],
              ),
            ],
          ),
          const SizedBox(width: 32),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildMacroBar("Protein", (fitness.protein / 150).clamp(0.1, 1.0), Colors.blueAccent, "${fitness.protein.toInt()}g"),
                const SizedBox(height: 12),
                _buildMacroBar("Carbs", (fitness.carbs / 250).clamp(0.1, 1.0), AppColors.accentGreen, "${fitness.carbs.toInt()}g"),
                const SizedBox(height: 12),
                _buildMacroBar("Fats", (fitness.fats / 70).clamp(0.1, 1.0), Colors.orange, "${fitness.fats.toInt()}g"),
              ],
            ),
          ),
        ],
      ),
    ).animate().fadeIn(delay: 300.ms).slideX(begin: 0.1);
  }

  Widget _buildMacroBar(String label, double progress, Color color, String amount) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.4), fontSize: 11, fontWeight: FontWeight.bold)),
            Text(amount, style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7), fontSize: 11, fontWeight: FontWeight.bold)),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(2),
          child: LinearProgressIndicator(
            value: progress,
            backgroundColor: Theme.of(context).colorScheme.onSurface.withOpacity(0.05),
            color: color,
            minHeight: 4,
          ),
        ),
      ],
    );
  }

  Widget _buildNextMealSection(FitnessProvider fitness) {
    final nextMeal = fitness.nextMeal;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text("Next Meal", style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7), fontSize: 18, fontWeight: FontWeight.bold)),
            if (nextMeal != null)
              Text("${fitness.completedMealsCount}/${fitness.dailyMeals.length} done", style: const TextStyle(color: AppColors.primaryIndigo, fontSize: 12, fontWeight: FontWeight.bold)),
          ],
        ),
        const SizedBox(height: 16),
        if (nextMeal != null)
          NextMealCard(
            key: ValueKey(nextMeal.id),
            meal: nextMeal,
            onComplete: () => fitness.completeMeal(nextMeal.id),
          ).animate(key: ValueKey(nextMeal.id)).fadeIn(duration: 400.ms).slideX(begin: 0.1)
        else
          _buildEmptyMealState(fitness),
      ],
    );
  }

  Widget _buildEmptyMealState(FitnessProvider fitness) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.onSurface.withOpacity(0.03),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.05)),
      ),
      child: Column(
        children: [
          const Text("🎉", style: TextStyle(fontSize: 40)).animate().scale(delay: 200.ms),
          const SizedBox(height: 16),
          Text("All meals completed!", style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text("You've tracked everything for today.", style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5), fontSize: 13)),
          const SizedBox(height: 24),
          Divider(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.1)),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildSummaryStat("Total", "${fitness.caloriesConsumed} kcal"),
              _buildSummaryStat("Protein", "${fitness.protein.toInt()}g"),
              _buildSummaryStat("Carbs", "${fitness.carbs.toInt()}g"),
            ],
          ),
        ],
      ),
    ).animate().fadeIn().scale(begin: const Offset(0.95, 0.95));
  }

  Widget _buildSummaryStat(String label, String value) {
    return Column(
      children: [
        Text(label, style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.3), fontSize: 11)),
        const SizedBox(height: 4),
        Text(value, style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 14, fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _buildBottomNav(ThemeData theme) {
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E).withOpacity(0.9) : Colors.white.withOpacity(0.9),
        borderRadius: BorderRadius.circular(30),
        boxShadow: isDark ? [] : [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 20, spreadRadius: 0),
        ],
        border: Border.all(color: isDark ? Colors.white.withOpacity(0.05) : Colors.black.withOpacity(0.05)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _navItem(0, Icons.home_rounded, "Home", theme),
          _navItem(1, Icons.restaurant_menu_rounded, "Diet", theme),
          _navItem(2, Icons.bar_chart_rounded, "Progress", theme),
          _navItem(3, Icons.person_rounded, "Profile", theme),
        ],
      ),
    ).animate().slideY(begin: 1.0, curve: Curves.easeOutCubic);
  }

  Widget _navItem(int index, IconData icon, String label, ThemeData theme) {
    final isSelected = _selectedIndex == index;
    final onSurface = theme.colorScheme.onSurface;
    return GestureDetector(
      onTap: () => _onTabChanged(index),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryIndigo : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            Icon(icon, color: isSelected ? Colors.white : onSurface.withOpacity(0.4), size: 24),
            if (isSelected) ...[
              const SizedBox(width: 8),
              Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
            ],
          ],
        ),
      ),
    );
  }
}
