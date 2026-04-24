import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:flutter/services.dart';
import '../../../../core/res/app_colors.dart';
import '../../../../core/providers/fitness_provider.dart';
import '../../../../core/models/weight_record.dart';
import '../../../onboarding/presentation/bloc/onboarding_provider.dart';
import '../pages/progress_screen.dart';
import '../../../../core/widgets/input_control_group.dart';
import '../../../../core/providers/theme_provider.dart';

class InteractiveProgressCard extends StatelessWidget {
  final FitnessProvider fitness;
  final ProgressViewType viewType;
  final DateTime displayMonth;
  final Function(int delta)? onMonthChanged;
  final Function(DateTime newDate)? onDateSelect;

  const InteractiveProgressCard({
    super.key,
    required this.fitness,
    required this.viewType,
    required this.displayMonth,
    this.onMonthChanged,
    this.onDateSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      constraints: BoxConstraints(
        minHeight: viewType == ProgressViewType.steps ? 620 : 
                  (viewType == ProgressViewType.weight ? 580 : 
                  (viewType == ProgressViewType.netCalories ? 600 : 
                  (viewType == ProgressViewType.heartRate ? 600 : 480)))
      ),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.05)),
        boxShadow: Theme.of(context).brightness == Brightness.light ? [
          BoxShadow(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.03), blurRadius: 20, spreadRadius: 5)
        ] : [],
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: (viewType == ProgressViewType.streak) ? 24 : 0, 
          vertical: 12
        ),
        child: AnimatedSwitcher(
          duration: 400.ms,
          transitionBuilder: (child, animation) => FadeTransition(opacity: animation, child: child),
          child: _buildViewContent(context),
        ),
      ),
    );
  }

  Widget _buildViewContent(BuildContext context) {
    switch (viewType) {
      case ProgressViewType.steps:
        return _StepsView(fitness: fitness, month: displayMonth);
      case ProgressViewType.streak:
        return _StreakView(
          month: displayMonth, 
          onMonthChanged: onMonthChanged,
          onDateSelect: onDateSelect,
        );
      case ProgressViewType.weight:
        return _WeightView(
          month: displayMonth, 
          onMonthChanged: onMonthChanged,
          onMonthSelect: onDateSelect,
        );
      case ProgressViewType.netCalories:
        return _NetCaloriesView(
          month: displayMonth,
          onMonthChanged: onMonthChanged,
          onMonthSelect: onDateSelect,
        );
      case ProgressViewType.heartRate:
        return _HeartRateView(
          month: displayMonth,
          onMonthChanged: onMonthChanged,
          onMonthSelect: onDateSelect,
        );
    }
  }
}

// --- RESTORED ORIGINAL STEPS VIEW (EXACT DESIGN) ---
class _StepsView extends StatefulWidget {
  final FitnessProvider fitness;
  final DateTime month;
  const _StepsView({required this.fitness, required this.month});

  @override
  State<_StepsView> createState() => _StepsViewState();
}

class _StepsViewState extends State<_StepsView> {
  late PageController _pageController;
  DateTime _selectedDate = DateTime.now();
  int _currentPage = 30;
  int? _focusedHour;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _currentPage);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.fitness.loadMonthlyStats(widget.month);
    });
  }

  void _onPageChanged(int page) {
    setState(() {
      _currentPage = page;
      _selectedDate = DateTime.now().subtract(Duration(days: 30 - page));
      _focusedHour = null;
    });
  }

  List<int> _getHourlyData(DateTime date) {
    final dateKey = DateFormat('yyyy-MM-dd').format(date);
    final dataMap = widget.fitness.allHourlySteps[dateKey];
    if (dataMap != null) {
      return List.generate(24, (i) => dataMap[i] ?? 0);
    }
    return List.generate(24, (i) => 0);
  }

  int _getTotalSteps(DateTime date) {
    if (DateUtils.isSameDay(date, DateTime.now())) return widget.fitness.steps;
    final dateKey = DateFormat('yyyy-MM-dd').format(date);
    return widget.fitness.monthlySteps[dateKey] ?? 0;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const ValueKey("original_steps_view"),
      children: [
        _buildInternalHeader(),
        SizedBox(
          height: 600,
          child: PageView.builder(
            controller: _pageController,
            onPageChanged: _onPageChanged,
            itemCount: 31,
            itemBuilder: (context, index) {
              final date = DateTime.now().subtract(Duration(days: 30 - index));
              return _buildDayContent(date);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildInternalHeader() {
    String dateLabel;
    final now = DateTime.now();
    if (DateUtils.isSameDay(_selectedDate, now)) {
      dateLabel = "Today";
    } else if (DateUtils.isSameDay(_selectedDate, now.subtract(const Duration(days: 1)))) {
      dateLabel = "Yesterday";
    } else {
      dateLabel = DateFormat('dd MMM').format(_selectedDate);
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _navArrow(context, Icons.chevron_left_rounded, () => _stepDate(-1)),
          GestureDetector(
            onTap: () => _showWheelDatePicker(context),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.primaryIndigo.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(dateLabel, style: const TextStyle(color: Colors.blueAccent, fontWeight: FontWeight.bold, fontSize: 13)),
                  const SizedBox(width: 8),
                  const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.blueAccent, size: 18),
                ],
              ),
            ),
          ),
          DateUtils.isSameDay(_selectedDate, now) 
            ? const SizedBox(width: 40) 
            : _navArrow(context, Icons.chevron_right_rounded, () => _stepDate(1)),
        ],
      ),
    );
  }

  void _stepDate(int delta) {
    final newDate = _selectedDate.add(Duration(days: delta));
    if (newDate.isAfter(DateTime.now())) return;
    final int page = 30 - DateTime.now().difference(newDate).inDays;
    if (page < 0) return;
    _pageController.animateToPage(page, duration: 300.ms, curve: Curves.easeInOut);
  }

  Widget _navArrow(BuildContext context, IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.05), shape: BoxShape.circle),
        child: Icon(icon, color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7), size: 18),
      ),
    );
  }

  Widget _buildDayContent(DateTime date) {
    final steps = _getTotalSteps(date);
    final hourlyData = _getHourlyData(date);
    final isToday = DateUtils.isSameDay(date, DateTime.now());

    final int maxSteps = hourlyData.reduce((a, b) => a > b ? a : b).clamp(1000, 10000);

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Container(
            height: 300,
            padding: const EdgeInsets.only(left: 40, right: 10, top: 10, bottom: 25),
            child: LayoutBuilder(
              builder: (context, constraints) => Stack(
                clipBehavior: Clip.none,
                children: [
                Positioned(
                  left: -35, bottom: 0, height: 265,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [ _axisLabel(context, "$maxSteps"), _axisLabel(context, "${maxSteps / 2}"), _axisLabel(context, "0") ],
                  ),
                ),
                Positioned(
                  left: 0, right: 0, bottom: 0, height: 265,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: List.generate(3, (i) => Container(height: 1, color: Theme.of(context).colorScheme.onSurface.withOpacity(0.05))),
                  ),
                ),
                Positioned(
                  left: 0, right: 0, bottom: 0, height: 265,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: List.generate(24, (i) {
                      final double h = (hourlyData[i] / maxSteps) * 265;
                      final isFocused = _focusedHour == i;
                      final isCurrentHour = isToday && i == DateTime.now().hour;
                      
                      return Flexible(
                        child: GestureDetector(
                          onTap: () {
                            HapticFeedback.lightImpact();
                            setState(() => _focusedHour = isFocused ? null : i);
                          },
                          child: Container(
                            height: 265,
                            color: Colors.transparent, // Padding for hit area
                            alignment: Alignment.bottomCenter,
                            child: Stack(
                              alignment: Alignment.bottomCenter,
                              children: [
                                // Background tube (optional, for premium look)
                                Container(
                                  width: 8,
                                  height: 265,
                                  decoration: BoxDecoration(
                                    color: Theme.of(context).colorScheme.onSurface.withOpacity(0.02),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                                // Actual bar
                                AnimatedContainer(
                                  duration: 600.ms,
                                  curve: Curves.easeOutSine, // Changed from elasticOut to avoid negative height painting errors
                                  width: 8,
                                  height: h.clamp(0.0, 265.0),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: isFocused 
                                        ? [AppColors.primaryIndigo, AppColors.primaryIndigo.withOpacity(0.8)]
                                        : (isCurrentHour 
                                            ? [Colors.blueAccent, Colors.blueAccent.withOpacity(0.6)]
                                            : [AppColors.primaryIndigo.withOpacity(0.4), AppColors.primaryIndigo.withOpacity(0.2)]),
                                    ),
                                    borderRadius: BorderRadius.circular(4),
                                    boxShadow: (isFocused || isCurrentHour) ? [
                                      BoxShadow(
                                        color: (isFocused ? AppColors.primaryIndigo : Colors.blueAccent).withOpacity(0.3),
                                        blurRadius: 8,
                                        spreadRadius: 1
                                      )
                                    ] : [],
                                  ),
                                ),
                                if (isCurrentHour && !isFocused)
                                  Positioned(
                                    top: 265 - h.clamp(4.0, 265.0) - 6,
                                    child: Container(
                                      width: 4, height: 4,
                                      decoration: const BoxDecoration(color: Colors.blueAccent, shape: BoxShape.circle),
                                    ).animate(onPlay: (controller) => controller.repeat())
                                     .scale(begin: const Offset(1, 1), end: const Offset(2, 2))
                                     .fadeOut(),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ),
                if (_focusedHour != null)
                  Positioned(
                    top: -10, left: 0, right: 0,
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: Theme.of(context).cardColor,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppColors.primaryIndigo, width: 1.5),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.access_time_filled_rounded, color: AppColors.primaryIndigo, size: 14),
                            const SizedBox(width: 8),
                            Text("${_focusedHour}:00 - ${_focusedHour! + 1}:00", style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 12, fontWeight: FontWeight.bold)),
                            const SizedBox(width: 10),
                            Text("${hourlyData[_focusedHour!]} steps", style: const TextStyle(color: AppColors.primaryIndigo, fontSize: 13, fontWeight: FontWeight.w900)),
                          ],
                        ),
                      ),
                    ),
                  ),
                Positioned(
                  bottom: -25, left: 0, right: 0,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [ _axisLabel(context, "0h"), _axisLabel(context, "6h"), _axisLabel(context, "12h"), _axisLabel(context, "18h"), _axisLabel(context, "23h") ],
                  ),
                ),
                Positioned(
                  left: -50, bottom: 40,
                  child: RotatedBox(quarterTurns: 3, child: Text("STEPS / HR", style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 1.5))),
                ),
                if (steps == 0 && hourlyData.every((e) => e == 0))
                  Positioned.fill(
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.query_stats_rounded, color: AppColors.primaryIndigo.withOpacity(0.2), size: 48),
                          const SizedBox(height: 12),
                          Text(
                            "Start tracking to see data",
                            style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.3), fontSize: 13, fontWeight: FontWeight.w500),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            )),
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.03), 
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.04)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("Today's Steps", style: TextStyle(color: AppColors.textSecondary, fontSize: 13, fontWeight: FontWeight.w500)),
                    const SizedBox(height: 4),
                    Text(steps.toString(), style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 32, fontWeight: FontWeight.bold)),
                  ],
                ),
                _buildGoalCircle(steps),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _smallStat(Icons.local_fire_department_rounded, "${(widget.fitness.monthlyBurned[DateFormat('yyyy-MM-dd').format(date)] ?? 0).toInt()} kcal", "Calories"),
              _smallStat(Icons.route_rounded, "${(widget.fitness.monthlyDistance[DateFormat('yyyy-MM-dd').format(date)] ?? 0.0).toStringAsFixed(2)} km", "Distance"),
              _smallStat(Icons.timer_rounded, "${((widget.fitness.monthlySteps[DateFormat('yyyy-MM-dd').format(date)] ?? 0) * 0.01).round()} min", "Duration"),
            ],
          ),
        ],
      ),
    );
  }

  Widget _axisLabel(BuildContext context, String text) => Text(text, style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.3), fontSize: 9, fontWeight: FontWeight.bold));

  Widget _buildGoalCircle(int steps) {
    final int target = widget.fitness.stepGoal;
    final progress = (steps / target).clamp(0.0, 1.0);
    return GestureDetector(
      onTap: () => _showSetGoalDialog(context),
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(width: 80, height: 80, child: CircularProgressIndicator(value: 1.0, strokeWidth: 6, color: Theme.of(context).colorScheme.onSurface.withOpacity(0.05))),
          SizedBox(width: 80, height: 80, child: CircularProgressIndicator(value: progress, strokeWidth: 6, color: AppColors.primaryIndigo, strokeCap: StrokeCap.round)),
          Container(
            width: 60, height: 60,
            decoration: BoxDecoration(color: AppColors.primaryIndigo.withOpacity(0.1), shape: BoxShape.circle),
            child: const Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.flag_rounded, color: AppColors.primaryIndigo, size: 16),
                Text("SET", style: TextStyle(color: AppColors.primaryIndigo, fontSize: 10, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showWheelDatePicker(BuildContext context) {
    DateTime tempDate = _selectedDate;
    final nowRaw = DateTime.now();
    final years = List.generate(10, (index) => nowRaw.year - index);
    final months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];
    
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) {
          final availableMonths = tempDate.year == nowRaw.year ? months.sublist(0, nowRaw.month) : months;
          final int maxDay = (tempDate.year == nowRaw.year && tempDate.month == nowRaw.month)
              ? nowRaw.day
              : DateUtils.getDaysInMonth(tempDate.year, tempDate.month);

          return SizedBox(
            height: 350,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TextButton(onPressed: () { _selectDate(DateTime.now()); Navigator.pop(context); }, child: const Text("Today", style: TextStyle(color: AppColors.primaryIndigo, fontWeight: FontWeight.bold))),
                      Text("Select Date", style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.bold)),
                      TextButton(onPressed: () { _selectDate(tempDate); Navigator.pop(context); }, child: const Text("Done", style: TextStyle(color: AppColors.primaryIndigo, fontWeight: FontWeight.bold))),
                    ],
                  ),
                ),
                Expanded(
                  child: Row(
                    children: [
                      Expanded(
                        child: CupertinoPicker(
                          scrollController: FixedExtentScrollController(initialItem: years.indexOf(tempDate.year)),
                          itemExtent: 40,
                          onSelectedItemChanged: (index) {
                            final selectedYear = years[index];
                            setModalState(() { tempDate = DateTime(selectedYear, tempDate.month.clamp(1, selectedYear == nowRaw.year ? nowRaw.month : 12), 1); });
                          },
                          children: years.map((y) => Center(child: Text("$y", style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 16)))).toList(),
                        ),
                      ),
                      Expanded(
                        child: CupertinoPicker(
                          scrollController: FixedExtentScrollController(initialItem: tempDate.month - 1),
                          itemExtent: 40,
                          onSelectedItemChanged: (index) {
                            final selectedMonth = index + 1;
                            setModalState(() { tempDate = DateTime(tempDate.year, selectedMonth, tempDate.day.clamp(1, (tempDate.year == nowRaw.year && selectedMonth == nowRaw.month) ? nowRaw.day : 31)); });
                          },
                          children: availableMonths.map((m) => Center(child: Text(m, style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 16)))).toList(),
                        ),
                      ),
                      Expanded(
                        child: CupertinoPicker(
                          scrollController: FixedExtentScrollController(initialItem: tempDate.day - 1),
                          itemExtent: 40,
                          onSelectedItemChanged: (index) {
                            setModalState(() => tempDate = DateTime(tempDate.year, tempDate.month, index + 1));
                          },
                          children: List.generate(maxDay, (i) => Center(child: Text("${i + 1}", style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 16)))),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          );
        }
      ),
    );
  }

  void _selectDate(DateTime date) {
    if (date.isAfter(DateTime.now())) return;
    final int page = 30 - DateTime.now().difference(date).inDays;
    if (page < 0) return;
    _pageController.animateToPage(page, duration: 300.ms, curve: Curves.easeInOut);
  }

  void _showSetGoalDialog(BuildContext context) {
    int tempGoal = widget.fitness.stepGoal;
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).cardColor,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: Container(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text("Set Daily Goal", style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 24),
              StatefulBuilder(builder: (context, setModalState) {
                return Column(
                  children: [
                    Text("${tempGoal.toString()} steps", style: const TextStyle(color: AppColors.primaryIndigo, fontSize: 32, fontWeight: FontWeight.bold)),
                    Slider(
                      value: tempGoal.toDouble(),
                      min: 2000,
                      max: 20000,
                      divisions: 18,
                      activeColor: AppColors.primaryIndigo,
                      onChanged: (val) => setModalState(() => tempGoal = (val / 500).round() * 500),
                    ),
                  ],
                );
              }),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () { widget.fitness.updateStepGoal(tempGoal); Navigator.pop(context); },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryIndigo,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text("Save Goal", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _smallStat(IconData icon, String value, String label) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.03), shape: BoxShape.circle),
          child: Icon(icon, color: Colors.blueAccent, size: 18),
        ),
        const SizedBox(height: 8),
        Text(value, style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 14, fontWeight: FontWeight.bold)),
        Text(label, style: const TextStyle(color: AppColors.textTertiary, fontSize: 10, fontWeight: FontWeight.w500)),
      ],
    );
  }

  DateTime now() => DateTime.now();
}

// --- STREAK VIEW (MANTIS HOME SCREEN STYLE) ---
class _StreakView extends StatelessWidget {
  final DateTime month;
  final Function(int delta)? onMonthChanged;
  final Function(DateTime newDate)? onDateSelect;

  const _StreakView({
    required this.month,
    this.onMonthChanged,
    this.onDateSelect,
  });

  @override
  Widget build(BuildContext context) {
    final fitness = context.watch<FitnessProvider>();
    final now = DateTime.now();
    
    final firstDayOfMonth = DateTime(month.year, month.month, 1);
    final lastDayOfMonth = DateTime(month.year, month.month + 1, 0);
    final daysInMonth = lastDayOfMonth.day;
    final int prefixDays = firstDayOfMonth.weekday - 1;

    final List<DateTime?> calendarDays = [];
    for (int i = 0; i < prefixDays; i++) calendarDays.add(null);
    for (int i = 1; i <= daysInMonth; i++) calendarDays.add(DateTime(month.year, month.month, i));
    while (calendarDays.length % 7 != 0) calendarDays.add(null);

    final List<List<DateTime?>> weeks = [];
    for (int i = 0; i < calendarDays.length; i += 7) {
      weeks.add(calendarDays.sublist(i, i + 7));
    }

    final int streakStage = fitness.streak > 8 ? 8 : fitness.streak;

    return Column(
      key: ValueKey("streak_${month.month}"),
      children: [
        _buildInternalHeader(context),
        const SizedBox(height: 16),
        Row(
          children: [
            _largeStat(context, "Current Streak", "${fitness.streak}", fitness.streak, true),
            const SizedBox(width: 12),
            _largeStat(context, "Max Streak", "${fitness.maxStreak}", fitness.maxStreak, false),
          ],
        ),
        const SizedBox(height: 32),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: ["M", "T", "W", "T", "F", "S", "S"]
              .map((d) => SizedBox(width: 32, child: Center(child: Text(d, style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.4), fontSize: 10, fontWeight: FontWeight.bold)))))
              .toList(),
        ),
        const SizedBox(height: 12),
        ...weeks.map((week) => _buildWeekBar(context, week, fitness.completedDays, streakStage, now)).toList(),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildInternalHeader(BuildContext context) {
    final monthLabel = DateFormat('MMMM yyyy').format(month);
    final now = DateTime.now();
    final isCurrentMonth = month.year == now.year && month.month == now.month;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _navArrow(context, Icons.chevron_left_rounded, () => onMonthChanged?.call(-1)),
          GestureDetector(
            onTap: () => _showMonthPicker(context),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(monthLabel, style: const TextStyle(color: Colors.orangeAccent, fontWeight: FontWeight.bold, fontSize: 13)),
                  const SizedBox(width: 8),
                  const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.orangeAccent, size: 18),
                ],
              ),
            ),
          ),
          isCurrentMonth 
            ? const SizedBox(width: 40) 
            : _navArrow(context, Icons.chevron_right_rounded, () => onMonthChanged?.call(1)),
        ],
      ),
    );
  }

  void _showMonthPicker(BuildContext context) {
    DateTime tempDate = month;
    final nowRaw = DateTime.now();
    final years = List.generate(10, (index) => nowRaw.year - index);
    final months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];
    
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) {
          final availableMonths = tempDate.year == nowRaw.year ? months.sublist(0, nowRaw.month) : months;

          return SizedBox(
            height: 300,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TextButton(onPressed: () { onDateSelect?.call(DateTime.now()); Navigator.pop(context); }, child: const Text("Current", style: TextStyle(color: Colors.orangeAccent, fontWeight: FontWeight.bold))),
                      Text("Select Month", style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.bold)),
                      TextButton(onPressed: () { onDateSelect?.call(tempDate); Navigator.pop(context); }, child: const Text("Done", style: TextStyle(color: Colors.orangeAccent, fontWeight: FontWeight.bold))),
                    ],
                  ),
                ),
                Expanded(
                  child: Row(
                    children: [
                      Expanded(
                        child: CupertinoPicker(
                          scrollController: FixedExtentScrollController(initialItem: years.indexOf(tempDate.year)),
                          itemExtent: 40,
                          onSelectedItemChanged: (index) {
                            final selectedYear = years[index];
                            setModalState(() { tempDate = DateTime(selectedYear, tempDate.month.clamp(1, selectedYear == nowRaw.year ? nowRaw.month : 12), 1); });
                          },
                          children: years.map((y) => Center(child: Text("$y", style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 16)))).toList(),
                        ),
                      ),
                      Expanded(
                        child: CupertinoPicker(
                          scrollController: FixedExtentScrollController(initialItem: tempDate.month - 1),
                          itemExtent: 40,
                          onSelectedItemChanged: (index) {
                            final selectedMonth = index + 1;
                            setModalState(() { tempDate = DateTime(tempDate.year, selectedMonth, 1); });
                          },
                          children: availableMonths.map((m) => Center(child: Text(m, style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 16)))).toList(),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          );
        }
      ),
    );
  }

  Widget _navArrow(BuildContext context, IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.05), shape: BoxShape.circle),
        child: Icon(icon, color: Colors.orangeAccent.withOpacity(0.8), size: 20),
      ),
    );
  }

  Widget _largeStat(BuildContext context, String label, String value, int streak, bool isCurrent) {
    final int flameIndex = streak > 8 ? 8 : (streak < 1 ? 1 : streak);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.onSurface.withOpacity(0.02),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.04)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (isCurrent) ...[
                  Image.asset('assets/images/flame$flameIndex.png', width: 20, height: 26, fit: BoxFit.contain),
                  const SizedBox(width: 8),
                ] else ...[
                  const Text("🏆", style: TextStyle(fontSize: 16)),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Text(label.toUpperCase(), overflow: TextOverflow.ellipsis, style: TextStyle(color: AppColors.textSecondary, fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 1.0)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(value, style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 26, fontWeight: FontWeight.bold, letterSpacing: -1)),
          ],
        ),
      ),
    );
  }

  Widget _buildWeekBar(BuildContext context, List<DateTime?> week, List<DateTime> completedDays, int streakStage, DateTime now) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Container(
        height: 48,
        width: double.infinity,
        decoration: BoxDecoration(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.01), borderRadius: BorderRadius.circular(24)),
        child: Stack(
          alignment: Alignment.center,
          children: [
            _buildStreakVisuals(context, week, completedDays, streakStage),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: week.map((date) => _buildDayTile(context, date, completedDays, now)).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDayTile(BuildContext context, DateTime? date, List<DateTime> completedDays, DateTime now) {
    if (date == null) return const SizedBox(width: 32);
    final bool isCompleted = completedDays.any((d) => _isSameDay(d, date));
    final bool isToday = _isSameDay(date, now);
    final bool isFuture = date.isAfter(now);

    return SizedBox(
      width: 32,
      child: Center(
        child: Container(
          width: 26, height: 26,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: isToday ? Border.all(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5), width: 1.5) : null,
          ),
          child: Center(
            child: Text(
              "${date.day}",
              style: TextStyle(
                color: isCompleted ? Colors.black87 : (isFuture ? AppColors.textHint : AppColors.textSecondary),
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStreakVisuals(BuildContext context, List<DateTime?> week, List<DateTime> completedDays, int streakStage) {
    return LayoutBuilder(builder: (context, constraints) {
      final double totalWidth = constraints.maxWidth;
      final double itemWidth = totalWidth / 7;
      List<Widget> visuals = [];
      int? segmentStart;
      
      for (int i = 0; i < 7; i++) {
        final date = week[i];
        if (date != null && completedDays.any((d) => _isSameDay(d, date))) {
          if (_isSingleDay(date, completedDays)) {
             visuals.add(Positioned(
               left: i * itemWidth + (itemWidth - 28) / 2, top: 10,
               child: Container(width: 28, height: 28, decoration: const BoxDecoration(color: Color(0xFFFFD54F), shape: BoxShape.circle)),
             ));
          } else {
            if (segmentStart == null) segmentStart = i;
          }
        } else {
          if (segmentStart != null) {
            visuals.add(_createSegment(segmentStart, i - 1, week, completedDays, itemWidth));
            segmentStart = null;
          }
        }
      }
      if (segmentStart != null) visuals.add(_createSegment(segmentStart, 6, week, completedDays, itemWidth));
      return Stack(children: visuals);
    });
  }

  Widget _createSegment(int start, int end, List<DateTime?> week, List<DateTime> completedDays, double itemWidth) {
    final double left = start * itemWidth + (itemWidth - 32) / 2;
    final double width = (end - start) * itemWidth + 32;
    return Positioned(
      left: left, width: width, top: 10, bottom: 10,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              _getInterpolatedColor(_getGlobalStreakIndex(week[start]!, completedDays)),
              _getInterpolatedColor(_getGlobalStreakIndex(week[end]!, completedDays)),
            ],
          ),
          borderRadius: BorderRadius.circular(20),
        ),
      ),
    );
  }

  Color _getInterpolatedColor(int index) {
    const yellow = Color(0xFFFFD54F);
    const red = Color(0xFFF44336);
    if (index <= 1) return yellow;
    if (index >= 8) return red;
    return Color.lerp(yellow, red, (index - 1) / 7.0)!;
  }

  int _getGlobalStreakIndex(DateTime date, List<DateTime> completedDays) {
    int index = 1;
    DateTime curr = date.subtract(const Duration(days: 1));
    while (completedDays.any((d) => _isSameDay(d, curr))) {
      index++;
      curr = curr.subtract(const Duration(days: 1));
    }
    return index;
  }

  bool _isSameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;
  bool _isSingleDay(DateTime date, List<DateTime> completedDays) {
    final p = date.subtract(const Duration(days: 1));
    final n = date.add(const Duration(days: 1));
    return !completedDays.any((d) => _isSameDay(d, p)) && !completedDays.any((d) => _isSameDay(d, n));
  }
}

// --- WEIGHT VIEW (MONTHLY LINE CHART) ---
class _WeightView extends StatefulWidget {
  final DateTime month;
  final Function(int delta)? onMonthChanged;
  final Function(DateTime newDate)? onMonthSelect;

  const _WeightView({
    required this.month, 
    this.onMonthChanged,
    this.onMonthSelect,
  });

  @override
  State<_WeightView> createState() => _WeightViewState();
}

class _WeightViewState extends State<_WeightView> {
  int? _focusedDay;
  BoxConstraints? _constraints;

  void _handleDrag(double dx, double maxWidth) {
    if (maxWidth == 0) return;
    final int daysInMonth = DateUtils.getDaysInMonth(widget.month.year, widget.month.month);
    final now = DateTime.now();
    final bool isCurrentMonth = widget.month.year == now.year && widget.month.month == now.month;
    final int maxVisibleDay = isCurrentMonth ? now.day : daysInMonth;
    final double stepX = maxWidth / (daysInMonth - 1);
    int newFocus = (dx / stepX).round().clamp(0, maxVisibleDay - 1);
    if (newFocus != _focusedDay) {
      HapticFeedback.selectionClick();
      setState(() => _focusedDay = newFocus);
    }
  }

  @override
  Widget build(BuildContext context) {
    final onboarding = context.watch<OnboardingProvider>();
    final logs = onboarding.weightLogs;
    final int daysInMonth = DateUtils.getDaysInMonth(widget.month.year, widget.month.month);
    
    final now = DateTime.now();
    final bool isCurrentMonth = widget.month.year == now.year && widget.month.month == now.month;
    final int maxVisibleDay = isCurrentMonth ? now.day : daysInMonth;

    // 1. Find the first log of this month to use as a stable baseline for days before the first log
    double? firstLogOfMonth;
    for (int i = 1; i <= daysInMonth; i++) {
        String k = "${widget.month.year}-${widget.month.month.toString().padLeft(2, '0')}-${i.toString().padLeft(2, '0')}";
        if (logs.containsKey(k)) {
            firstLogOfMonth = logs[k];
            break;
        }
    }
    final double baseline = firstLogOfMonth ?? onboarding.weight;

    double? lastKnown;
    List<double> filledData = [];
    for (int i = 0; i < maxVisibleDay; i++) {
      String dateKey = "${widget.month.year}-${widget.month.month.toString().padLeft(2, '0')}-${(i + 1).toString().padLeft(2, '0')}";
      var p = logs[dateKey];
      if (p != null) lastKnown = p;
      filledData.add(lastKnown ?? baseline);
    }

    double maxW = filledData.isEmpty ? 100 : filledData.reduce((a, b) => a > b ? a : b) + 5;
    double minW = filledData.isEmpty ? 40 : filledData.reduce((a, b) => a < b ? a : b) - 5;
    if (maxW - minW < 5) { maxW += 5; minW -= 5; }

    return Column(
      key: ValueKey("premium_weight_${widget.month.month}"),
      children: [
        _buildInternalHeader(),
        Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Container(
                height: 220,
                padding: const EdgeInsets.only(left: 40, right: 10, top: 40, bottom: 30),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    _constraints = constraints;
                    final double stepX = constraints.maxWidth / (daysInMonth - 1);
                    return GestureDetector(
                      onHorizontalDragStart: (details) => _handleDrag(details.localPosition.dx, constraints.maxWidth),
                      onHorizontalDragUpdate: (details) => _handleDrag(details.localPosition.dx, constraints.maxWidth),
                      onTapDown: (details) => _handleDrag(details.localPosition.dx, constraints.maxWidth),
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Positioned(
                            left: -35, bottom: 0, height: 150,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [ _axisLabel(context, "${maxW.toInt()}"), _axisLabel(context, "${((maxW + minW) / 2).toInt()}"), _axisLabel(context, "${minW.toInt()}") ],
                            ),
                          ),
                          Positioned(
                            left: 0, right: 0, bottom: 0, height: 150,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: List.generate(3, (i) => Container(height: 1, color: Theme.of(context).colorScheme.onSurface.withOpacity(0.05))),
                            ),
                          ),
                          Positioned.fill(
                            child: CustomPaint(
                              painter: _WeightLinePainter(filledData, minW, maxW, stepX, Theme.of(context).cardColor),
                            ),
                          ),
                          // Vertical Dotted Line for focused day
                          if (_focusedDay != null) ...[
                             Positioned(
                               left: _focusedDay! * stepX - 0.5,
                               bottom: 0,
                               height: 150, 
                               child: _DottedVerticalLine(
                                 color: Colors.blueAccent.withOpacity(0.5),
                                 height: 150 - (((filledData[_focusedDay!] - minW) / (maxW - minW)) * 150),
                               ),
                             ),
                             Positioned(
                               left: _focusedDay! * stepX - 4,
                               top: 150 - (((filledData[_focusedDay!] - minW) / (maxW - minW)) * 150) - 4,
                               child: Container(
                                 width: 8, height: 8,
                                 decoration: BoxDecoration(color: Colors.blueAccent, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2)),
                               ),
                             ),
                          ],
                          // Tooltip
                          if (_focusedDay != null)
                            Positioned(
                              top: -25, left: 0, right: 0,
                              child: Center(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: Theme.of(context).cardColor,
                                    borderRadius: BorderRadius.circular(20),
                                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 10)],
                                    border: Border.all(color: Colors.blueAccent, width: 1.5),
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text("${_focusedDay! + 1} ${DateFormat('MMM').format(widget.month)}", style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7), fontSize: 10)),
                                      Text("${filledData[_focusedDay!].toStringAsFixed(1)} kg", style: const TextStyle(color: Colors.blueAccent, fontSize: 14, fontWeight: FontWeight.w900)),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          Positioned(
                            bottom: -25, left: 0, right: 0,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [ _axisLabel(context, "1"), _axisLabel(context, "${daysInMonth~/2}"), _axisLabel(context, "$daysInMonth") ],
                            ),
                          ),
                        ],
                      ),
                    );
                  }
                ),
              ),
              const SizedBox(height: 24),
              _buildWeightStats(context, filledData.last, onboarding.targetWeight),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildInternalHeader() {
    final monthLabel = DateFormat('MMMM yyyy').format(widget.month);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _navArrow(context, Icons.chevron_left_rounded, () => widget.onMonthChanged?.call(-1)),
          GestureDetector(
            onTap: () => _showMonthPicker(context),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
              decoration: BoxDecoration(color: Colors.blueAccent.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(monthLabel, style: const TextStyle(color: Colors.blueAccent, fontWeight: FontWeight.bold, fontSize: 13)),
                  const SizedBox(width: 8),
                  const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.blueAccent, size: 18),
                ],
              ),
            ),
          ),
          (widget.month.year == DateTime.now().year && widget.month.month == DateTime.now().month)
            ? const SizedBox(width: 40)
            : _navArrow(context, Icons.chevron_right_rounded, () => widget.onMonthChanged?.call(1)),
        ],
      ),
    );
  }

  void _showMonthPicker(BuildContext context) {
    DateTime tempDate = widget.month;
    final nowRaw = DateTime.now();
    final years = List.generate(10, (index) => nowRaw.year - index);
    final months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];
    
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => SizedBox(
        height: 300,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton(onPressed: () { widget.onMonthSelect?.call(DateTime.now()); Navigator.pop(context); }, child: const Text("Current")),
                  Text("Select Month", style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.bold)),
                  TextButton(onPressed: () { widget.onMonthSelect?.call(tempDate); Navigator.pop(context); }, child: const Text("Done")),
                ],
              ),
            ),
            Expanded(
              child: Row(
                children: [
                  Expanded(
                    child: CupertinoPicker(
                      scrollController: FixedExtentScrollController(initialItem: years.indexOf(tempDate.year)),
                      itemExtent: 40,
                      onSelectedItemChanged: (index) => tempDate = DateTime(years[index], tempDate.month, 1),
                      children: years.map((y) => Center(child: Text("$y"))).toList(),
                    ),
                  ),
                  Expanded(
                    child: CupertinoPicker(
                      scrollController: FixedExtentScrollController(initialItem: tempDate.month - 1),
                      itemExtent: 40,
                      onSelectedItemChanged: (index) => tempDate = DateTime(tempDate.year, index + 1, 1),
                      children: months.map((m) => Center(child: Text(m))).toList(),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _navArrow(BuildContext context, IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.05), shape: BoxShape.circle),
        child: Icon(icon, color: Theme.of(context).colorScheme.onSurface, size: 20),
      ),
    );
  }

  Widget _buildWeightStats(BuildContext context, double current, double target) {
    final progress = (75.0 - current) / (75.0 - target);
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.onSurface.withOpacity(0.03), 
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Latest Weight", style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                  const SizedBox(height: 4),
                  Text("${current.toStringAsFixed(1)} kg", style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 32, fontWeight: FontWeight.bold)),
                ],
              ),
              GestureDetector(
                onTap: () => _showSetTargetWeightDialog(context),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(width: 80, height: 80, child: CircularProgressIndicator(value: 1.0, strokeWidth: 6, color: Theme.of(context).colorScheme.onSurface.withOpacity(0.05))),
                    SizedBox(width: 80, height: 80, child: CircularProgressIndicator(value: progress.clamp(0.0, 1.0), strokeWidth: 6, color: Colors.blueAccent, strokeCap: StrokeCap.round)),
                    Container(
                      width: 60, height: 60,
                      decoration: BoxDecoration(color: Colors.blueAccent.withOpacity(0.05), shape: BoxShape.circle),
                      child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.flag_rounded, color: Colors.blueAccent, size: 16),
                          Text("SET", style: TextStyle(color: Colors.blueAccent, fontSize: 10, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () => _showWeightLogDialog(context),
            icon: const Icon(Icons.add_rounded, color: Colors.white, size: 20),
            label: const Text("Log Weight", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blueAccent,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              elevation: 0,
            ),
          ),
        ),
      ],
    );
  }

  void _showWeightLogDialog(BuildContext context) {
    final onboarding = context.read<OnboardingProvider>();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      builder: (context) {
        double tempWeight = onboarding.weight;
        return StatefulBuilder(
          builder: (context, setModalState) => Container(
            padding: const EdgeInsets.fromLTRB(24, 32, 24, 40),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                InputControlGroup(
                  title: "LOG WEIGHT",
                  value: tempWeight,
                  min: onboarding.isMetricWeight ? 30 : 66,
                  max: onboarding.isMetricWeight ? 250 : 550,
                  unit: onboarding.isMetricWeight ? "KG" : "LBS",
                  step: 0.1,
                  onChanged: (val) => setModalState(() => tempWeight = val),
                  valueFormatter: (v) => v.toStringAsFixed(1),
                ),
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      onboarding.addWeightLog(tempWeight, DateTime.now());
                      context.read<FitnessProvider>().refreshSteps();
                      Navigator.pop(context);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blueAccent, 
                      padding: const EdgeInsets.symmetric(vertical: 18), 
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))
                    ),
                    child: const Text("Save Record", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _axisLabel(BuildContext context, String text) => Text(text, style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.3), fontSize: 9, fontWeight: FontWeight.bold));

  void _showSetTargetWeightDialog(BuildContext context) {
    final onboarding = context.read<OnboardingProvider>();
    double tempTarget = onboarding.targetWeight;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Container(
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 40),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              InputControlGroup(
                title: "TARGET WEIGHT",
                value: tempTarget,
                min: onboarding.isMetricWeight ? 30 : 66,
                max: onboarding.isMetricWeight ? 250 : 550,
                unit: onboarding.isMetricWeight ? "KG" : "LBS",
                step: 0.1,
                onChanged: (val) => setModalState(() => tempTarget = val),
                valueFormatter: (v) => v.toStringAsFixed(1),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    onboarding.setTargetWeight(tempTarget);
                    Navigator.pop(context);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blueAccent, 
                    padding: const EdgeInsets.symmetric(vertical: 18), 
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))
                  ),
                  child: const Text("Save Target", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WeightLinePainter extends CustomPainter {
  final List<double> data;
  final double minW;
  final double maxW;
  final double stepX;
  final Color backgroundColor;

  _WeightLinePainter(this.data, this.minW, this.maxW, this.stepX, this.backgroundColor);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.blueAccent
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Colors.blueAccent.withOpacity(0.2), Colors.blueAccent.withOpacity(0)],
      ).createShader(Rect.fromLTRB(0, 0, size.width, size.height));

    final path = Path();
    final fillPath = Path();

    for (int i = 0; i < data.length; i++) {
      double x = i * stepX;
      double y = size.height - ((data[i] - minW) / (maxW - minW) * size.height);
      
      if (i == 0) {
        path.moveTo(x, y);
        fillPath.moveTo(x, size.height);
        fillPath.lineTo(x, y);
      } else {
        path.lineTo(x, y);
        fillPath.lineTo(x, y);
      }
      
      if (i == data.length - 1) {
        fillPath.lineTo(x, size.height);
        fillPath.close();
      }
    }

    canvas.drawPath(fillPath, fillPaint);
    canvas.drawPath(path, paint);

    // Draw last point
    final pointPaint = Paint()..color = backgroundColor;
    double lastX = (data.length - 1) * stepX;
    double lastY = size.height - ((data.last - minW) / (maxW - minW) * size.height);
    canvas.drawCircle(Offset(lastX, lastY), 4, pointPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class _DottedVerticalLine extends StatelessWidget {
  final Color color;
  final double height;
  const _DottedVerticalLine({required this.color, required this.height});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double maxHeight = constraints.maxHeight;
        final int dotCount = (maxHeight / 6.0).floor();
        return Column(
          children: List.generate(dotCount, (index) {
            final double posFromTop = index * 6.0;
            return Container(
              width: 1, height: 3,
              margin: const EdgeInsets.symmetric(vertical: 1.5),
              color: posFromTop < height ? Colors.transparent : color,
            );
          }),
        );
      },
    );
  }
}

// --- NET CALORIES VIEW (MONTHLY BARS - DUAL QUADRANT) ---
class _NetCaloriesView extends StatefulWidget {
  final DateTime month;
  final Function(int delta)? onMonthChanged;
  final Function(DateTime newDate)? onMonthSelect;

  const _NetCaloriesView({
    required this.month, 
    this.onMonthChanged,
    this.onMonthSelect,
  });

  @override
  State<_NetCaloriesView> createState() => _NetCaloriesViewState();
}

class _NetCaloriesViewState extends State<_NetCaloriesView> {
  int? _focusedDay;

  @override
  void initState() {
    super.initState();
    _focusedDay = (widget.month.month == DateTime.now().month && widget.month.year == DateTime.now().year)
        ? DateTime.now().day - 1
        : null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<FitnessProvider>().loadMonthlyStats(widget.month);
    });
  }

  @override
  void didUpdateWidget(_NetCaloriesView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.month.month != widget.month.month || oldWidget.month.year != widget.month.year) {
      context.read<FitnessProvider>().loadMonthlyStats(widget.month);
    }
  }

  @override
  Widget build(BuildContext context) {
    final fitness = context.watch<FitnessProvider>();
    final consumedLogs = fitness.monthlyConsumed;
    final burnedLogs = fitness.monthlyBurned;
    final int daysInMonth = DateUtils.getDaysInMonth(widget.month.year, widget.month.month);
    
    List<int> dailyNet = List.generate(daysInMonth, (index) {
      String dateKey = "${widget.month.year}-${widget.month.month.toString().padLeft(2, '0')}-${(index + 1).toString().padLeft(2, '0')}";
      return (consumedLogs[dateKey] ?? 0) - (burnedLogs[dateKey] ?? 0);
    });


    // SMART Y-AXIS SCALING
    int maxAbs;
    if (dailyNet.isEmpty) {
      maxAbs = 1000;
    } else {
      int actualMax = dailyNet.map((e) => e.abs()).reduce((a, b) => a > b ? a : b);
      if (actualMax <= 1000) {
        maxAbs = 1000; 
      } else {
        maxAbs = ((actualMax / 500).ceil()) * 500;
      }
    }

    final lastDayNum = DateTime(widget.month.year, widget.month.month + 1, 0).day;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        key: ValueKey("proportional_calories_vfinal_polished_${widget.month.month}"),
        children: [
          _buildIntegratedHeader(),
          
          // REFINED PROPORTIONAL CHART (300px)
          SizedBox(
            height: 300,
            width: double.infinity,
            child: LayoutBuilder(
              builder: (context, constraints) {
                return Padding(
                  padding: const EdgeInsets.only(left: 40, right: 10, top: 10, bottom: 20),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      // REFINED GRID
                      Positioned.fill(
                        child: CustomPaint(
                          painter: _ChartGridPainter(
                            color: Theme.of(context).colorScheme.onSurface.withOpacity(0.03),
                            horizontalDivisions: 4,
                            verticalDivisions: 10,
                          ),
                        ),
                      ),
                      
                      // INFORMATIVE Y-AXIS
                      Positioned(
                        left: -35, top: 0, bottom: 0,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _axisLabel(context, "+$maxAbs"),
                            _axisLabel(context, "+${maxAbs ~/ 2}"),
                            _axisLabel(context, "0"),
                            _axisLabel(context, "-${maxAbs ~/ 2}"),
                            _axisLabel(context, "-$maxAbs"),
                          ],
                        ),
                      ),

                      // CENTER AXIS
                      Center(
                        child: Container(
                          height: 1,
                          color: Theme.of(context).colorScheme.onSurface.withOpacity(0.1),
                        ),
                      ),
                      
                      Positioned.fill(
                        child: Row(
                          children: List.generate(daysInMonth, (i) {
                             final int val = i < dailyNet.length ? dailyNet[i] : 0;
                             final isFocused = _focusedDay == i;
                             final bool isSurplus = val > 0;
                             final double h = (val.abs() / maxAbs) * 130.0;
                             
                             return Expanded(
                               child: GestureDetector(
                                 onTap: () {
                                   HapticFeedback.mediumImpact();
                                   setState(() => _focusedDay = isFocused ? null : i);
                                 },
                                 child: Container(
                                   color: Colors.transparent,
                                   child: Column(
                                     children: [
                                       Expanded(
                                         child: Container(
                                           alignment: Alignment.bottomCenter,
                                           child: Stack(
                                             alignment: Alignment.bottomCenter,
                                             children: [
                                                Container(
                                                  width: 7, height: 130,
                                                  decoration: BoxDecoration(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.012), borderRadius: BorderRadius.circular(3)),
                                                ),
                                                if (isSurplus) AnimatedContainer(
                                                  duration: 600.ms,
                                                  curve: Curves.easeOutSine,
                                                  width: 7, height: h.clamp(4.0, 130.0),
                                                  decoration: BoxDecoration(
                                                    gradient: LinearGradient(
                                                      begin: Alignment.topCenter, end: Alignment.bottomCenter,
                                                      colors: isFocused ? [Colors.orangeAccent, Colors.redAccent] : [Colors.redAccent.withOpacity(0.3), Colors.redAccent.withOpacity(0.1)],
                                                    ),
                                                    borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
                                                  ),
                                                ),
                                             ],
                                           ),
                                         ),
                                       ),
                                       const SizedBox(height: 1),
                                       Expanded(
                                         child: Container(
                                           alignment: Alignment.topCenter,
                                           child: Stack(
                                             alignment: Alignment.topCenter,
                                             children: [
                                                Container(
                                                  width: 7, height: 130,
                                                  decoration: BoxDecoration(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.012), borderRadius: BorderRadius.circular(3)),
                                                ),
                                                if (!isSurplus && val < 0) AnimatedContainer(
                                                  duration: 600.ms,
                                                  curve: Curves.easeOutSine,
                                                  width: 7, height: h.clamp(4.0, 130.0),
                                                  decoration: BoxDecoration(
                                                    gradient: LinearGradient(
                                                      begin: Alignment.bottomCenter, end: Alignment.topCenter,
                                                      colors: isFocused ? [Colors.tealAccent, Colors.greenAccent] : [Colors.greenAccent.withOpacity(0.3), Colors.greenAccent.withOpacity(0.1)],
                                                    ),
                                                    borderRadius: const BorderRadius.vertical(bottom: Radius.circular(3)),
                                                  ),
                                                ),
                                             ],
                                           ),
                                         ),
                                       ),
                                     ],
                                   ),
                                 ),
                               ),
                             );
                          }),
                        ),
                      ),
                      if (dailyNet.every((e) => e == 0))
                        Positioned.fill(
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.analytics_outlined, color: Colors.redAccent.withOpacity(0.2), size: 48),
                                const SizedBox(height: 12),
                                Text(
                                  "Start tracking to see data",
                                  style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.3), fontSize: 13, fontWeight: FontWeight.w500),
                                ),
                              ],
                            ),
                          ),
                        ),

                      Positioned(
                        bottom: -22, left: 0, right: 0,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _axisLabel(context, "1"),
                            _axisLabel(context, "${daysInMonth ~/ 2}"),
                            _axisLabel(context, "$lastDayNum"),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          
          const SizedBox(height: 16),
          
          // CONTEXTUAL POLISHED SUMMARY
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.03),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.04)),
            ),
            child: Column(
              children: [
                _buildContextualSummary(fitness, dailyNet, consumedLogs, burnedLogs),
                const SizedBox(height: 16),
                _buildStatusText(dailyNet),
              ],
            ),
          ),
          
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildContextualSummary(FitnessProvider fitness, List<int> dailyNet, Map<String, int> consumed, Map<String, int> burned) {
    int index = _focusedDay ?? (DateTime.now().day - 1);
    if (index >= dailyNet.length) index = dailyNet.length - 1;
    if (index < 0) index = 0;
    
    final sDate = DateTime(widget.month.year, widget.month.month, index + 1);
    final now = DateTime.now();
    String dateLabel = DateUtils.isSameDay(sDate, now) ? "TODAY" : DateFormat("dd MMM").format(sDate).toUpperCase();

    String dKey = "${sDate.year}-${sDate.month.toString().padLeft(2, '0')}-${sDate.day.toString().padLeft(2, '0')}";
    int net = dailyNet[index];
    int totalC = consumed[dKey] ?? 0;
    int totalB = burned[dKey] ?? 0;

    return Column(
      children: [
        Text(
          dateLabel,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.5,
            color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _calorieStatPolished(Icons.restaurant_rounded, totalC, "Consumed", Colors.orange),
            _calorieStatPolished(Icons.local_fire_department_rounded, totalB, "Burned", Colors.red),
            _calorieStatPolished(Icons.show_chart_rounded, net.abs(), "Net", net >= 0 ? Colors.redAccent : Colors.teal),
          ],
        ),
      ],
    );
  }

  Widget _calorieStatPolished(IconData icon, int value, String label, Color color) {
    return Expanded(
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: color.withOpacity(0.08), shape: BoxShape.circle),
            child: Icon(icon, color: color, size: 16),
          ),
          const SizedBox(height: 8),
          Text("$value", style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
          const SizedBox(height: 2),
          Text(label, style: TextStyle(fontSize: 10, color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6), fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildStatusText(List<int> dailyNet) {
    int index = _focusedDay ?? (DateTime.now().day - 1);
    if (index >= dailyNet.length) index = dailyNet.length - 1;
    if (index < 0) return const SizedBox.shrink();
    
    int net = dailyNet[index];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: (net >= 0 ? Colors.redAccent : Colors.teal).withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        net >= 0 ? "CALORIE SURPLUS" : "CALORIE DEFICIT",
        style: TextStyle(color: net >= 0 ? Colors.redAccent : Colors.teal, fontWeight: FontWeight.w900, fontSize: 10, letterSpacing: 1),
      ),
    );
  }


  Widget _buildIntegratedHeader() {
    final monthLabel = DateFormat('MMMM yyyy').format(widget.month);
    final now = DateTime.now();
    final bool isCurrentMonth = widget.month.year == now.year && widget.month.month == now.month;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _navArrowMini(Icons.chevron_left_rounded, () => widget.onMonthChanged?.call(-1)),
          GestureDetector(
            onTap: () => _showMonthPicker(context),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.redAccent.withOpacity(0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(monthLabel.toUpperCase(), style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold, fontSize: 13, letterSpacing: 0.5)),
                  const SizedBox(width: 8),
                  const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.redAccent, size: 18),
                ],
              ),
            ),
          ),
          isCurrentMonth
            ? const SizedBox(width: 40)
            : _navArrowMini(Icons.chevron_right_rounded, () => widget.onMonthChanged?.call(1)),
        ],
      ),
    );
  }

  Widget _navArrowMini(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.05), shape: BoxShape.circle),
        child: Icon(icon, color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7), size: 18),
      ),
    );
  }

  Widget _axisLabel(BuildContext context, String text) => Text(text, style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.3), fontSize: 9, fontWeight: FontWeight.bold));

  void _showMonthPicker(BuildContext context) {
    DateTime tempDate = widget.month;
    final nowRaw = DateTime.now();
    final years = List.generate(10, (index) => nowRaw.year - index);
    final months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];
    
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => SizedBox(
        height: 300,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton(onPressed: () { widget.onMonthSelect?.call(DateTime.now()); Navigator.pop(context); }, child: const Text("Current", style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold))),
                  Text("Select Month", style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.bold)),
                  TextButton(onPressed: () { widget.onMonthSelect?.call(tempDate); Navigator.pop(context); }, child: const Text("Done", style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold))),
                ],
              ),
            ),
            Expanded(
              child: Row(
                children: [
                   Expanded(
                    child: CupertinoPicker(
                      scrollController: FixedExtentScrollController(initialItem: years.indexOf(tempDate.year)),
                      itemExtent: 40,
                      onSelectedItemChanged: (index) => tempDate = DateTime(years[index], tempDate.month, 1),
                      children: years.map((y) => Center(child: Text("$y"))).toList(),
                    ),
                  ),
                  Expanded(
                    child: CupertinoPicker(
                      scrollController: FixedExtentScrollController(initialItem: tempDate.month - 1),
                      itemExtent: 40,
                      onSelectedItemChanged: (index) => tempDate = DateTime(tempDate.year, index + 1, 1),
                      children: months.map((m) => Center(child: Text(m))).toList(),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChartGridPainter extends CustomPainter {
  final Color color;
  final int horizontalDivisions;
  final int verticalDivisions;

  _ChartGridPainter({required this.color, required this.horizontalDivisions, required this.verticalDivisions});

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0 || horizontalDivisions <= 0 || verticalDivisions <= 0) return;
    
    final paint = Paint()..color = color..strokeWidth = 1;
    
    for (int i = 0; i <= horizontalDivisions; i++) {
      double dy = (size.height / horizontalDivisions) * i;
      if (dy.isFinite) {
        canvas.drawLine(Offset(0, dy), Offset(size.width, dy), paint);
      }
    }
    
    for (int i = 0; i <= verticalDivisions; i++) {
      double dx = (size.width / verticalDivisions) * i;
      if (dx.isFinite) {
        canvas.drawLine(Offset(dx, 0), Offset(dx, size.height), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ChartGridPainter oldDelegate) => 
      oldDelegate.color != color || 
      oldDelegate.horizontalDivisions != horizontalDivisions || 
      oldDelegate.verticalDivisions != verticalDivisions;
}

// --- HEART RATE VIEW (MONTHLY PULSE) ---
class _HeartRateView extends StatefulWidget {
  final DateTime month;
  final Function(int delta)? onMonthChanged;
  final Function(DateTime newDate)? onMonthSelect;

  const _HeartRateView({
    required this.month, 
    this.onMonthChanged,
    this.onMonthSelect,
  });

  @override
  State<_HeartRateView> createState() => _HeartRateViewState();
}

class _HeartRateViewState extends State<_HeartRateView> {
  int? _focusedDay;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<FitnessProvider>().loadHeartRateStats(widget.month);
    });
  }

  @override
  void didUpdateWidget(_HeartRateView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.month.month != widget.month.month || oldWidget.month.year != oldWidget.month.year) {
      context.read<FitnessProvider>().loadHeartRateStats(widget.month);
    }
  }

  @override
  Widget build(BuildContext context) {
    final fitness = context.watch<FitnessProvider>();
    final hrLogs = fitness.monthlyHeartRate;
    final int daysInMonth = DateUtils.getDaysInMonth(widget.month.year, widget.month.month);
    
    List<int> dailyHR = List.generate(daysInMonth, (index) {
      String dateKey = "${widget.month.year}-${widget.month.month.toString().padLeft(2, '0')}-${(index + 1).toString().padLeft(2, '0')}";
      return hrLogs[dateKey] ?? 0;
    });

    int minHR = dailyHR.where((e) => e > 0).isEmpty ? 60 : dailyHR.where((e) => e > 0).reduce((a, b) => a < b ? a : b) - 5;
    int maxHR = dailyHR.where((e) => e > 0).isEmpty ? 100 : dailyHR.where((e) => e > 0).reduce((a, b) => a > b ? a : b) + 5;
    if (maxHR - minHR < 20) { minHR -= 10; maxHR += 10; }

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        key: ValueKey("premium_hr_${widget.month.month}"),
        children: [
          _buildInternalHeader(),
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Container(
                  height: 220,
                  padding: const EdgeInsets.only(left: 40, right: 10, top: 40, bottom: 30),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final double stepX = constraints.maxWidth / (daysInMonth - 1);
                      final bool isEmpty = dailyHR.every((e) => e == 0);
                      
                      return GestureDetector(
                        onHorizontalDragUpdate: (details) {
                          if (isEmpty) return;
                          int picked = (details.localPosition.dx / stepX).round().clamp(0, daysInMonth-1);
                          if (dailyHR[picked] > 0) setState(() => _focusedDay = picked);
                        },
                        onTapDown: (details) {
                          if (isEmpty) return;
                          int picked = (details.localPosition.dx / stepX).round().clamp(0, daysInMonth-1);
                          if (dailyHR[picked] > 0) setState(() => _focusedDay = picked);
                        },
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Positioned(
                              left: -35, top: 0, bottom: 0,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [ _axisLabel(context, "$maxHR"), _axisLabel(context, "$minHR") ],
                              ),
                            ),
                            Positioned.fill(
                              child: CustomPaint(
                                painter: _HeartRateChartPainter(dailyHR, minHR.toDouble(), maxHR.toDouble(), stepX),
                              ),
                            ),
                            if (isEmpty)
                              Positioned.fill(
                                child: Center(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.favorite_outline_rounded, color: Colors.redAccent.withOpacity(0.2), size: 48),
                                      const SizedBox(height: 12),
                                      Text(
                                        "Start tracking to see data",
                                        style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.3), fontSize: 13, fontWeight: FontWeight.w500),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            if (_focusedDay != null && !isEmpty) ...[
                               Positioned(
                                 left: _focusedDay! * stepX - 0.5,
                                 bottom: 0, top: 0,
                                 child: Container(width: 1, color: Colors.blueAccent.withOpacity(0.3)),
                               ),
                               Positioned(
                                 left: _focusedDay! * stepX - 4,
                                 top: 170 - (((dailyHR[_focusedDay!] - minHR) / (maxHR - minHR)) * 170) - 4,
                                 child: Container(
                                   width: 8, height: 8,
                                   decoration: BoxDecoration(color: Colors.redAccent, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2)),
                                 ),
                               ),
                               Positioned(
                                 top: -30, left: 0, right: 0,
                                 child: Center(
                                   child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                      decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.redAccent, width: 1)),
                                      child: Text("${dailyHR[_focusedDay!]} BPM", style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold, fontSize: 12)),
                                   ),
                                 ),
                               ),
                            ],
                          ],
                        ),
                      );
                    }
                  ),
                ),
                const SizedBox(height: 32),
                _hrSummary(dailyHR),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInternalHeader() {
    final monthLabel = DateFormat('MMMM yyyy').format(widget.month);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _navArrow(Icons.chevron_left_rounded, () => widget.onMonthChanged?.call(-1)),
          GestureDetector(
            onTap: () => _showMonthPicker(context),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
              decoration: BoxDecoration(color: Colors.redAccent.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
              child: Row(
                children: [
                  Text(monthLabel, style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold, fontSize: 13)),
                  const SizedBox(width: 8),
                  const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.redAccent, size: 18),
                ],
              ),
            ),
          ),
          (widget.month.year == DateTime.now().year && widget.month.month == DateTime.now().month)
            ? const SizedBox(width: 40)
            : _navArrow(Icons.chevron_right_rounded, () => widget.onMonthChanged?.call(1)),
        ],
      ),
    );
  }

  void _showMonthPicker(BuildContext context) {
    DateTime tempDate = widget.month;
    final nowRaw = DateTime.now();
    final years = List.generate(10, (index) => nowRaw.year - index);
    final months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => SizedBox(
        height: 300,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton(onPressed: () { widget.onMonthSelect?.call(DateTime.now()); Navigator.pop(context); }, child: const Text("Current")),
                  Text("Select Month", style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.bold)),
                  TextButton(onPressed: () { widget.onMonthSelect?.call(tempDate); Navigator.pop(context); }, child: const Text("Done")),
                ],
              ),
            ),
            Expanded(
              child: Row(
                children: [
                  Expanded(
                    child: CupertinoPicker(
                      scrollController: FixedExtentScrollController(initialItem: years.indexOf(tempDate.year)),
                      itemExtent: 40,
                      onSelectedItemChanged: (index) => tempDate = DateTime(years[index], tempDate.month, 1),
                      children: years.map((y) => Center(child: Text("$y"))).toList(),
                    ),
                  ),
                  Expanded(
                    child: CupertinoPicker(
                      scrollController: FixedExtentScrollController(initialItem: tempDate.month - 1),
                      itemExtent: 40,
                      onSelectedItemChanged: (index) => tempDate = DateTime(tempDate.year, index + 1, 1),
                      children: months.map((m) => Center(child: Text(m))).toList(),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _hrSummary(List<int> dailyHR) {
    final active = dailyHR.where((e) => e > 0).toList();
    if (active.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.03), borderRadius: BorderRadius.circular(24)),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _statItem("MIN", "--", Colors.blueAccent),
            _statItem("AVG", "--", Colors.redAccent),
            _statItem("MAX", "--", Colors.orangeAccent),
          ],
        ),
      );
    }
    final avg = (active.reduce((a, b) => a + b) / active.length).round();
    final min = active.reduce((a, b) => a < b ? a : b);
    final max = active.reduce((a, b) => a > b ? a : b);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.03), borderRadius: BorderRadius.circular(24)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _statItem("MIN", "$min", Colors.blueAccent),
          _statItem("AVG", "$avg", Colors.redAccent),
          _statItem("MAX", "$max", Colors.orangeAccent),
        ],
      ),
    );
  }

  Widget _statItem(String label, String value, Color color) {
    return Column(
      children: [
        Text(label, style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.4), fontSize: 10, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text(value, style: TextStyle(color: color, fontSize: 20, fontWeight: FontWeight.bold)),
        const Text("BPM", style: TextStyle(color: Colors.white24, fontSize: 9, fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _navArrow(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.05), shape: BoxShape.circle),
        child: Icon(icon, color: Theme.of(context).colorScheme.onSurface, size: 20),
      ),
    );
  }

  Widget _axisLabel(BuildContext context, String text) => Text(text, style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.3), fontSize: 9, fontWeight: FontWeight.bold));
}

class _HeartRateChartPainter extends CustomPainter {
  final List<int> data;
  final double minVal;
  final double maxVal;
  final double stepX;

  _HeartRateChartPainter(this.data, this.minVal, this.maxVal, this.stepX);

  @override
  void paint(Canvas canvas, Size size) {
    final activeData = data.asMap().entries.where((e) => e.value > 0).toList();
    if (activeData.length < 2) return;

    final paint = Paint()
      ..color = Colors.redAccent
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter, end: Alignment.bottomCenter,
        colors: [Colors.redAccent.withOpacity(0.2), Colors.redAccent.withOpacity(0)],
      ).createShader(Rect.fromLTRB(0, 0, size.width, size.height));

    final path = Path();
    final fillPath = Path();

    bool first = true;
    for (var entry in activeData) {
      double x = entry.key * stepX;
      double y = size.height - (((entry.value - minVal) / (maxVal - minVal)) * size.height);
      
      if (first) {
        path.moveTo(x, y);
        fillPath.moveTo(x, size.height);
        fillPath.lineTo(x, y);
        first = false;
      } else {
        path.lineTo(x, y);
        fillPath.lineTo(x, y);
      }
      
      if (entry == activeData.last) {
        fillPath.lineTo(x, size.height);
        fillPath.close();
      }
    }

    canvas.drawPath(fillPath, fillPaint);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
