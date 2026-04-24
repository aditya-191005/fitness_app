import 'package:flutter/material.dart';
import '../../../../core/res/app_colors.dart';

class SmoothLineChart extends StatelessWidget {
  final List<double> data;
  final Color color;

  const SmoothLineChart({
    super.key,
    required this.data,
    this.color = AppColors.primaryIndigo,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(double.infinity, 200),
      painter: _LineChartPainter(data, color),
    );
  }
}

class _LineChartPainter extends CustomPainter {
  final List<double> data;
  final Color color;

  _LineChartPainter(this.data, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    if (data.length < 2) return;

    final paint = Paint()
      ..color = color
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [color.withOpacity(0.2), Colors.transparent],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    final path = Path();
    final fillPath = Path();

    final double stepX = size.width / (data.length - 1);
    final double maxVal = data.reduce((a, b) => a > b ? a : b);
    final double minVal = data.reduce((a, b) => a < b ? a : b);
    final double range = (maxVal - minVal).clamp(1.0, double.infinity);

    double getY(double val) {
      final normalized = (val - minVal) / range;
      return size.height - (normalized * size.height * 0.8) - (size.height * 0.1);
    }

    path.moveTo(0, getY(data[0]));
    fillPath.moveTo(0, size.height);
    fillPath.lineTo(0, getY(data[0]));

    for (int i = 0; i < data.length - 1; i++) {
        final x1 = i * stepX;
        final y1 = getY(data[i]);
        final x2 = (i + 1) * stepX;
        final y2 = getY(data[i + 1]);

        // Smooth cubic curve
        final controlX1 = x1 + (x2 - x1) / 2;
        final controlY1 = y1;
        final controlX2 = x1 + (x2 - x1) / 2;
        final controlY2 = y2;
        
        path.cubicTo(controlX1, controlY1, controlX2, controlY2, x2, y2);
        fillPath.cubicTo(controlX1, controlY1, controlX2, controlY2, x2, y2);
    }

    fillPath.lineTo(size.width, size.height);
    fillPath.close();

    canvas.drawPath(fillPath, fillPaint);
    canvas.drawPath(path, paint);

    // Draw current point highlight
    final lastX = size.width;
    final lastY = getY(data.last);
    
    final glowPaint = Paint()
      ..color = color.withOpacity(0.3)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    canvas.drawCircle(Offset(lastX, lastY), 8, glowPaint);
    canvas.drawCircle(Offset(lastX, lastY), 4, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class ProgressStatCard extends StatelessWidget {
  final String label;
  final String value;
  final String trend;
  final bool isPositive;
  final Widget? trailing;
  final VoidCallback? onTap;

  const ProgressStatCard({
    super.key,
    required this.label,
    required this.value,
    required this.trend,
    required this.isPositive,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.onSurface.withOpacity(0.03),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.05)),
          boxShadow: Theme.of(context).brightness == Brightness.light ? [
            BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, spreadRadius: 2)
          ] : [],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(label, style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.4), fontSize: 12)),
                if (trailing != null) trailing!,
              ],
            ),
            const SizedBox(height: 8),
            Text(value, style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(
                  isPositive ? Icons.trending_up_rounded : Icons.trending_down_rounded,
                  size: 14,
                  color: isPositive ? AppColors.accentGreen : Colors.redAccent,
                ),
                const SizedBox(width: 4),
                Text(
                  trend,
                  style: TextStyle(
                    color: isPositive ? AppColors.accentGreen : Colors.redAccent,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class StepBarChart extends StatelessWidget {
  final List<int> data;
  final int target;

  const StepBarChart({
    super.key,
    required this.data,
    required this.target,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(double.infinity, 180),
      painter: _BarChartPainter(
        data: data, 
        target: target,
        onSurface: Theme.of(context).colorScheme.onSurface,
      ),
    );
  }
}

class _BarChartPainter extends CustomPainter {
  final List<int> data;
  final int target;
  final Color onSurface;

  _BarChartPainter({required this.data, required this.target, required this.onSurface});

  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty) return;

    final paint = Paint()
      ..style = PaintingStyle.fill;

    final double barWidth = (size.width / data.length) * 0.7;
    final double spacing = (size.width / data.length) * 0.3;
    final double maxVal = data.fold(target.toDouble(), (p, c) => c > p ? c.toDouble() : p);

    for (int i = 0; i < data.length; i++) {
      final double x = i * (barWidth + spacing) + spacing / 2;
      final double barHeight = (data[i] / maxVal) * size.height;
      final double y = size.height - barHeight;

      final isTargetMet = data[i] >= target;
      
      // Draw ghost bar for target if needed
      if (!isTargetMet) {
          paint.color = onSurface.withOpacity(0.05);
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(x, 0, barWidth, size.height),
              const Radius.circular(8),
            ),
            paint,
          );
      }

      paint.color = isTargetMet ? AppColors.accentGreen : AppColors.primaryIndigo;
      
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, y, barWidth, barHeight),
          const Radius.circular(8),
        ),
        paint,
      );
      
      // Draw day label
      final textPainter = TextPainter(
        text: TextSpan(
          text: ["M", "T", "W", "T", "F", "S", "S"][i % 7],
          style: TextStyle(color: onSurface.withOpacity(0.3), fontSize: 10, fontWeight: FontWeight.bold),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      
      textPainter.paint(canvas, Offset(x + (barWidth - textPainter.width)/2, size.height + 8));
    }
    
    // Draw target line
    final targetY = size.height - (target / maxVal) * size.height;
    final targetPaint = Paint()
      ..color = onSurface.withOpacity(0.2)
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    
    final dashPath = Path()
      ..moveTo(0, targetY)
      ..lineTo(size.width, targetY);
    
    canvas.drawPath(dashPath, targetPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
