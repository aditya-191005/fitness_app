import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../../../../core/providers/fitness_provider.dart';
import '../../../../core/res/app_colors.dart';
import '../../../heart_rate/presentation/pages/heart_rate_measure_screen.dart';

class HeartRateWidget extends StatelessWidget {
  const HeartRateWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final fitness = context.watch<FitnessProvider>();
    final lastHr = fitness.lastHeartRate;
    final timeStr = fitness.lastHeartRateTime != null 
        ? _formatTime(fitness.lastHeartRateTime!) 
        : "No data";

    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const HeartRateMeasureScreen()),
      ),
      child: ClipRRect(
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
            child: Row(
              children: [
                // Left: Icon Section
                ClipPath(
                  clipper: HeartClipper(),
                  child: Container(
                    width: 64,
                    height: 64,
                    color: Colors.redAccent.withOpacity(0.1),
                  child: const Icon(
                    Icons.favorite_rounded,
                    color: Colors.redAccent,
                    size: 32,
                  ).animate(onPlay: (c) => c.repeat())
                   .scale(
                     begin: const Offset(1, 1),
                     end: const Offset(1.2, 1.2),
                     duration: 800.ms,
                     curve: Curves.easeInOut,
                    ),
                ),
                ),
                const SizedBox(width: 24),
                
                // Center: Data Section
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        "Last Reading",
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.4),
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            lastHr != null ? "$lastHr" : "--",
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 36,
                              fontWeight: FontWeight.bold,
                              letterSpacing: -1,
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (lastHr != null) const Text(
                            "BPM",
                            style: TextStyle(
                              color: Colors.white24,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        lastHr != null ? timeStr : "No Record Yet",
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.2),
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),

                // Right: Action Button
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.05),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white.withOpacity(0.1)),
                  ),
                  child: const Icon(
                    Icons.add_rounded,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
              ],
            ),
          ).animate().shimmer(
            delay: 2.seconds,
            duration: 2.seconds,
            color: Colors.white.withOpacity(0.05),
          ),
        ),
      ),
    );
  }

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final diff = now.difference(time);
    if (diff.inMinutes < 1) return "Just now";
    if (diff.inMinutes < 60) return "${diff.inMinutes}m ago";
    if (diff.inHours < 24) return "${diff.inHours}h ago";
    return "${time.day}/${time.month}";
  }
}

class HeartClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final double width = size.width;
    final double height = size.height;
    final path = Path();
    path.moveTo(0.5 * width, height * 0.3);
    path.cubicTo(0.2 * width, height * 0.05, -0.2 * width, height * 0.5, 0.5 * width, height * 1.0);
    path.moveTo(0.5 * width, height * 0.3);
    path.cubicTo(0.8 * width, height * 0.05, 1.2 * width, height * 0.5, 0.5 * width, height * 1.0);
    return path;
  }
  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}

