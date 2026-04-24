import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../res/app_colors.dart';

class SelectionCard extends StatelessWidget {
  final String title;
  final String description;
  final IconData? icon;
  final Widget? iconWidget;
  final bool isSelected;
  final VoidCallback onTap;
  final Color accentColor;

  const SelectionCard({
    super.key,
    required this.title,
    required this.description,
    this.icon,
    this.iconWidget,
    required this.isSelected,
    required this.onTap,
    this.accentColor = AppColors.primaryIndigo,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedScale(
        scale: isSelected ? 1.05 : 1.0,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutBack,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 22),
          decoration: BoxDecoration(
            color: isSelected ? accentColor.withOpacity(0.1) : Theme.of(context).colorScheme.onSurface.withOpacity(0.03),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: isSelected ? accentColor.withOpacity(0.5) : Theme.of(context).colorScheme.onSurface.withOpacity(0.05),
              width: 1.5,
            ),
            boxShadow: isSelected ? [
              BoxShadow(
                color: accentColor.withOpacity(0.2),
                blurRadius: 20,
                spreadRadius: 0,
              )
            ] : [],
          ),
          child: Row(
            children: [
              // Icon Container
              Container(
                padding: iconWidget != null ? EdgeInsets.zero : const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isSelected ? accentColor.withOpacity(0.2) : Theme.of(context).colorScheme.onSurface.withOpacity(0.05),
                  shape: iconWidget != null ? BoxShape.rectangle : BoxShape.circle,
                  borderRadius: iconWidget != null ? BorderRadius.circular(8) : null,
                ),
                child: iconWidget ?? Icon(
                  icon,
                  color: isSelected ? accentColor : Theme.of(context).colorScheme.onSurface.withOpacity(0.4),
                  size: 24,
                ),
              ),
              const SizedBox(width: 20),
              // Text Content
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      description,
                      style: TextStyle(
                        fontSize: 14,
                        color: Theme.of(context).colorScheme.onSurface.withOpacity(isSelected ? 0.7 : 0.4),
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
              // Selection Indicator (Radio / Tick Style)
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isSelected ? accentColor : Theme.of(context).colorScheme.onSurface.withOpacity(0.15),
                    width: 2,
                  ),
                ),
                child: isSelected ? Center(
                  child: Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      color: accentColor,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.check, size: 10, color: Colors.white),
                  ),
                ) : null,
              ).animate(target: isSelected ? 1 : 0).scale(duration: 200.ms, curve: Curves.easeOutBack),
            ],
          ),
        ),
      ),
    );
  }
}
