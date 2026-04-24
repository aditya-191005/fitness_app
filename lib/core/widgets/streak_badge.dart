import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../res/app_colors.dart';

class StreakBadge extends StatelessWidget {
  final int streak;
  final VoidCallback onTap;

  const StreakBadge({
    super.key,
    required this.streak,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // 🧠 Evolution Logic: Define Stage (1-4)
    int stage = 1;
    if (streak >= 7) {
      stage = 4;
    } else if (streak >= 5) {
      stage = 3;
    } else if (streak >= 3) {
      stage = 2;
    }

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.03),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withOpacity(0.05)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Evolving PNG Flame Asset
            _buildEvolvingFlame(stage),
            const SizedBox(width: 8),
            // Streak Number
            Text(
              "$streak",
              style: TextStyle(
                color: Colors.white.withOpacity(0.9),
                fontWeight: FontWeight.bold,
                fontSize: 14 + (stage * 0.5),
                letterSpacing: -0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEvolvingFlame(int stage) {
    int assetIndex = streak.clamp(1, 8);
    double size = 18.0 + (stage * 3); // Slightly more growth for PNG
    
    Widget flame = Image.asset(
      'assets/images/flame$assetIndex.png',
      width: size,
      height: size * 1.3,
      fit: BoxFit.contain,
    );

    // Progressive Glow & Effects
    Widget glowingFlame = Stack(
      alignment: Alignment.center,
      children: [
        if (stage >= 2)
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFFF6D00).withOpacity(0.1 + (stage * 0.05)),
                  blurRadius: 8.0 + (stage * 6),
                  spreadRadius: stage >= 3 ? 3 : 0,
                ),
              ],
            ),
          ),
        flame,
      ],
    );

    // Progressive Animation System
    var anim = glowingFlame.animate(onPlay: (c) => c.repeat(reverse: true));
    
    switch (stage) {
      case 1:
        return anim.custom(
          duration: 3.seconds,
          builder: (context, value, child) => Opacity(opacity: 0.9 + (value * 0.1), child: child),
        );
      case 2:
        return anim.moveY(begin: 0, end: -1, duration: 1.5.seconds, curve: Curves.easeInOut);
      case 3:
        return anim.moveY(begin: 0, end: -2, duration: 1.2.seconds, curve: Curves.easeInOut)
                   .shimmer(duration: 2.seconds, color: Colors.white12);
      case 4:
        return anim.moveY(begin: 0, end: -3, duration: 1.seconds, curve: Curves.easeInOut)
                   .scale(begin: const Offset(1, 1), end: const Offset(1.05, 1.05), duration: 0.8.seconds)
                   .shimmer(duration: 1.5.seconds, color: Colors.white24);
      default:
        return glowingFlame;
    }
  }
}
