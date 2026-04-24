import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../providers/step_tracking_monitor.dart';

class StepTrackingWarningBanner extends StatelessWidget {
  const StepTrackingWarningBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<StepTrackingMonitor>(
      builder: (context, monitor, child) {
        if (monitor.currentLevel == WarningLevel.none || monitor.isDismissed) return const SizedBox.shrink();

        Color bgColor;
        IconData icon;
        Color textColor;

        switch (monitor.currentLevel) {
          case WarningLevel.critical:
            bgColor = Colors.red.shade900;
            icon = Icons.error_outline;
            textColor = Colors.white;
            break;
          case WarningLevel.persistent:
            bgColor = Colors.orange.shade800;
            icon = Icons.warning_amber_rounded;
            textColor = Colors.white;
            break;
          case WarningLevel.soft:
            bgColor = Colors.blueGrey.shade800;
            icon = Icons.info_outline;
            textColor = Colors.white70;
            break;
          default:
            return const SizedBox.shrink();
        }

        return Stack(
          children: [
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 24),
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(32),
                boxShadow: [
                  BoxShadow(
                    color: bgColor.withOpacity(0.3),
                    blurRadius: 15,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(icon, color: textColor, size: 28),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              monitor.currentLevel == WarningLevel.critical ? 'CRITICAL ALERT' : 'TRACKING WARNING',
                              style: TextStyle(
                                color: textColor,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                                letterSpacing: 1.2,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              monitor.message,
                              style: TextStyle(color: textColor.withOpacity(0.9), fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextButton(
                    onPressed: () => monitor.resolveWarning(),
                    style: TextButton.styleFrom(
                      backgroundColor: Colors.white.withOpacity(0.2),
                      foregroundColor: Colors.white,
                      minimumSize: const Size(double.infinity, 44),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('RESOLVE NOW', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                  ),
                ],
              ),
            ),
            Positioned(
              top: 12,
              right: 12,
              child: IconButton(
                onPressed: () => monitor.dismissWarning(),
                icon: Icon(Icons.close_rounded, color: textColor.withOpacity(0.4), size: 18),
                padding: const EdgeInsets.all(8),
                constraints: const BoxConstraints(),
              ),
            ),
          ],
        ).animate()
         .fadeIn(duration: 400.ms)
         .slideY(begin: -0.2, end: 0, curve: Curves.easeOutBack)
         .shimmer(delay: 2.seconds, duration: 1500.ms, color: Colors.white24);
      },
    );
  }
}
