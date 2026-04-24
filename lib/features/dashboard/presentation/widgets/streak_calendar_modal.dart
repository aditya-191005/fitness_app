import 'package:flutter/material.dart';
import '../../../../core/res/app_colors.dart';
import '../../../onboarding/presentation/bloc/onboarding_provider.dart';
import '../../../../core/providers/fitness_provider.dart';
import 'package:provider/provider.dart';

class StreakCalendarModal extends StatelessWidget {
  const StreakCalendarModal({super.key});

  Color _getInterpolatedColor(int dayIndex, int maxStage) {
    const Color yellow = Color(0xFFFFD54F);
    const Color red = Color(0xFFF44336);
    
    if (dayIndex <= 1) return yellow;
    if (dayIndex >= 8) return red;
    
    final int stage = maxStage > 8 ? 8 : maxStage;
    if (stage <= 1) return yellow;
    
    double t = (dayIndex - 1) / (7.0); 
    return Color.lerp(yellow, red, t.clamp(0.0, 1.0))!;
  }

  int _getGlobalStreakIndex(DateTime date, List<DateTime> completedDays) {
    int index = 1;
    DateTime current = date.subtract(const Duration(days: 1));
    while (completedDays.any((d) => _isSameDay(d, current))) {
      index++;
      current = current.subtract(const Duration(days: 1));
    }
    return index;
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  bool _isSingleDay(DateTime date, List<DateTime> completedDays) {
    final prev = date.subtract(const Duration(days: 1));
    final next = date.add(const Duration(days: 1));
    bool hasPrev = completedDays.any((d) => _isSameDay(d, prev));
    bool hasNext = completedDays.any((d) => _isSameDay(d, next));
    return !hasPrev && !hasNext;
  }

  @override
  Widget build(BuildContext context) {
    final fitness = context.watch<FitnessProvider>();
    final now = DateTime.now();
    
    final List<DateTime> completedDays = fitness.completedDays;

    final firstDayOfMonth = DateTime(now.year, now.month, 1);
    final lastDayOfMonth = DateTime(now.year, now.month + 1, 0);
    final daysInMonth = lastDayOfMonth.day;
    final int prefixDays = firstDayOfMonth.weekday - 1;

    final List<DateTime?> calendarDays = [];
    for (int i = 0; i < prefixDays; i++) calendarDays.add(null);
    for (int i = 1; i <= daysInMonth; i++) calendarDays.add(DateTime(now.year, now.month, i));
    while (calendarDays.length % 7 != 0) calendarDays.add(null);

    final List<List<DateTime?>> weeks = [];
    for (int i = 0; i < calendarDays.length; i += 7) {
      weeks.add(calendarDays.sublist(i, i + 7));
    }

    final int streakStage = fitness.streak > 8 ? 8 : fitness.streak;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.05)),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 32),
              
              Row(
                children: [
                  Expanded(child: _buildLargeStat(context, "Current Streak", "${fitness.streak}", fitness.streak, true)),
                  const SizedBox(width: 12),
                  Expanded(child: _buildLargeStat(context, "Max Streak", "${fitness.maxStreak}", fitness.maxStreak, false)),
                ],
              ),
          
          const SizedBox(height: 32),
          
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              _getMonthName(now.month).toUpperCase(),
              style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.4), fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 2),
            ),
          ),
          const SizedBox(height: 16),
          
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: ["M", "T", "W", "T", "F", "S", "S"].map((d) => 
               SizedBox(width: 32, child: Center(child: Text(d, style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.1), fontSize: 10, fontWeight: FontWeight.bold))))
            ).toList(),
          ),
          const SizedBox(height: 8),
          
          ...weeks.map((week) => _buildWeekBar(context, week, completedDays, streakStage, now)).toList(),
          
          const SizedBox(height: 16),
        ],
      ),
    ],
  ),
);
  }

  Widget _buildLargeStat(BuildContext context, String label, String value, int streak, bool isCurrent) {
    final int flameIndex = streak > 8 ? 8 : (streak < 1 ? 1 : streak);
    
    return Container(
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
              Expanded( // Changed from Flexible to Expanded for better overflow management
                child: Text(
                  label.toUpperCase(),
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.25), fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 0.5),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 26, fontWeight: FontWeight.bold, letterSpacing: -1),
          ),
        ],
      ),
    );
  }

  Widget _buildWeekBar(BuildContext context, List<DateTime?> week, List<DateTime> completedDays, int streakStage, DateTime now) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Container(
        height: 48,
        width: double.infinity,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.onSurface.withOpacity(0.01),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            _buildStreakVisuals(context, week, completedDays, streakStage),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: week.map((date) {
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
                            color: isCompleted ? Colors.black87 : (isFuture ? Theme.of(context).colorScheme.onSurface.withOpacity(0.1) : Theme.of(context).colorScheme.onSurface.withOpacity(0.38)),
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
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
             // Create Single Day Visual
             final double left = i * itemWidth + (itemWidth - 28) / 2;
             visuals.add(Positioned(
               left: left, top: 10,
               child: Container(
                 width: 28, height: 28,
                 decoration: const BoxDecoration(color: Color(0xFFFFD54F), shape: BoxShape.circle),
               ),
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
      
      if (segmentStart != null) {
        visuals.add(_createSegment(segmentStart, 6, week, completedDays, itemWidth));
      }
      
      return Stack(children: visuals);
    });
  }

  Widget _createSegment(int start, int end, List<DateTime?> week, List<DateTime> completedDays, double itemWidth) {
    final double left = start * itemWidth + (itemWidth - 32) / 2;
    final double width = (end - start) * itemWidth + 32;
    
    final DateTime? startDate = week[start];
    final DateTime? endDate = week[end];
    
    final int startGlobalIndex = _getGlobalStreakIndex(startDate!, completedDays);
    final int endGlobalIndex = _getGlobalStreakIndex(endDate!, completedDays);
    
    return Positioned(
      left: left, width: width, top: 10, bottom: 10,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              _getInterpolatedColor(startGlobalIndex, 8),
              _getInterpolatedColor(endGlobalIndex, 8),
            ],
          ),
          borderRadius: BorderRadius.circular(20),
        ),
      ),
    );
  }

  String _getMonthName(int month) {
    const names = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"];
    return names[month - 1];
  }
}
