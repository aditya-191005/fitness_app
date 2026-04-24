import 'package:flutter/material.dart';
import '../../../../core/res/app_colors.dart';

class BmiSection extends StatelessWidget {
  final double weight; // in kg
  final double height; // in cm

  const BmiSection({
    super.key,
    required this.weight,
    required this.height,
  });

  @override
  Widget build(BuildContext context) {
    if (weight <= 0 || height <= 0) return const SizedBox.shrink();

    final double heightInMeters = height / 100;
    final double bmi = weight / (heightInMeters * heightInMeters);

    String category;
    Color categoryColor;
    if (bmi < 18.5) {
      category = "Underweight";
      categoryColor = const Color(0xFF3B82F6);
    } else if (bmi < 25) {
      category = "Normal";
      categoryColor = AppColors.accentGreen;
    } else if (bmi < 30) {
      category = "Overweight";
      categoryColor = Colors.orange;
    } else {
      category = "Obese";
      categoryColor = Colors.redAccent;
    }

    final double minIdealWeight = 18.5 * (heightInMeters * heightInMeters);
    final double maxIdealWeight = 24.9 * (heightInMeters * heightInMeters);

    String motivation;
    if (bmi < 18.5) {
      motivation = "Gain ~${(minIdealWeight - weight).toStringAsFixed(1)} kg to reach healthy range.";
    } else if (bmi >= 25) {
      motivation = "Lose ~${(weight - maxIdealWeight).toStringAsFixed(1)} kg to reach healthy range.";
    } else {
      motivation = "You are in a healthy weight range. Great!";
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.06)),
        boxShadow: Theme.of(context).brightness == Brightness.light ? [
          BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, spreadRadius: 2)
        ] : [],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "BODY MASS INDEX",
                style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.2), fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.5),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: categoryColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: categoryColor.withOpacity(0.3)),
                ),
                child: Text(
                  category.toUpperCase(),
                  style: TextStyle(color: categoryColor, fontSize: 10, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                bmi.toStringAsFixed(1),
                style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 32, fontWeight: FontWeight.bold),
              ),
              const SizedBox(width: 8),
              Text(
                "BMI",
                style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.3), fontSize: 14, fontWeight: FontWeight.bold),
              ),
              const Spacer(),
              _buildCompactGoal(context, minIdealWeight, maxIdealWeight),
            ],
          ),
          const SizedBox(height: 20),
          _BmiScaleBar(bmi: bmi),
          const SizedBox(height: 20),
          Row(
            children: [
              Icon(Icons.tips_and_updates_rounded, color: categoryColor, size: 16),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  motivation,
                  style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6), fontSize: 12),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCompactGoal(BuildContext context, double min, double max) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          "IDEAL WEIGHT",
          style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.2), fontSize: 9, fontWeight: FontWeight.bold),
        ),
        Text(
          "${min.toStringAsFixed(1)} - ${max.toStringAsFixed(1)} kg",
          style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7), fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}

class _BmiScaleBar extends StatelessWidget {
  final double bmi;

  const _BmiScaleBar({required this.bmi});

  @override
  Widget build(BuildContext context) {
    const double minBmi = 10;
    const double maxBmi = 40;
    final double clampedBmi = bmi.clamp(minBmi, maxBmi);
    final double percentage = (clampedBmi - minBmi) / (maxBmi - minBmi);

    return Column(
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            // Scale Bar
            Container(
              height: 6,
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(3),
                color: Colors.white.withOpacity(0.05),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: Row(
                  children: [
                    _buildSegment(18.5 - 10, const Color(0xFF3B82F6)),
                    _buildSegment(25 - 18.5, AppColors.accentGreen),
                    _buildSegment(30 - 25, Colors.orange),
                    _buildSegment(40 - 30, Colors.redAccent),
                  ],
                ),
              ),
            ),
            // Marker
            Positioned(
              left: 0,
              right: 0,
              top: -12,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return Padding(
                    padding: EdgeInsets.only(left: constraints.maxWidth * percentage - 10),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.arrow_drop_down_rounded, color: Theme.of(context).colorScheme.onSurface, size: 20),
                        Container(
                          width: 2,
                          height: 4,
                          margin: const EdgeInsets.only(left: 9),
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        const Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text("10", style: TextStyle(color: Colors.grey, fontSize: 10)),
            Text("18.5", style: TextStyle(color: Colors.grey, fontSize: 10)),
            Text("25", style: TextStyle(color: Colors.grey, fontSize: 10)),
            Text("30", style: TextStyle(color: Colors.grey, fontSize: 10)),
            Text("40", style: TextStyle(color: Colors.grey, fontSize: 10)),
          ],
        ),
      ],
    );
  }

  Widget _buildSegment(double weight, Color color) {
    return Expanded(
      flex: (weight * 100).toInt(),
      child: Container(
        height: 6,
        color: color.withOpacity(0.6),
      ),
    );
  }
}
