import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'ruler_slider.dart';
import '../res/app_colors.dart';

class InputControlGroup extends StatefulWidget {
  final String title;
  final double value;
  final double min;
  final double max;
  final double step;
  final String unit;
  final ValueChanged<double> onChanged;
  final String Function(double)? valueFormatter;

  const InputControlGroup({
    super.key,
    required this.title,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.step = 1.0,
    this.unit = '',
    this.valueFormatter,
  });

  @override
  State<InputControlGroup> createState() => _InputControlGroupState();
}

class _InputControlGroupState extends State<InputControlGroup> {
  Timer? _timer;
  late double _bufferedValue;
  bool _isHolding = false;

  @override
  void initState() {
    super.initState();
    _bufferedValue = widget.value;
  }

  @override
  void didUpdateWidget(InputControlGroup oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Sync buffered value when not holding (e.g. after scroll snap)
    if (!_isHolding) {
      _bufferedValue = widget.value;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startPeriodicAction(bool increment) {
    _timer?.cancel();
    _isHolding = true;
    
    _timer = Timer.periodic(const Duration(milliseconds: 100), (timer) {
      setState(() {
        if (increment) {
          if (_bufferedValue < widget.max) {
            _bufferedValue += widget.step;
            if (_bufferedValue.toInt() % 5 == 0) HapticFeedback.selectionClick();
          }
        } else {
          if (_bufferedValue > widget.min) {
            _bufferedValue -= widget.step;
            if (_bufferedValue.toInt() % 5 == 0) HapticFeedback.selectionClick();
          }
        }
      });
    });
  }

  void _stopPeriodicAction() {
    _timer?.cancel();
    if (_isHolding) {
      _isHolding = false;
      widget.onChanged(_bufferedValue.clamp(widget.min, widget.max));
    }
  }

  void _handleSingleTap(bool increment) {
    HapticFeedback.lightImpact();
    final newValue = (widget.value + (increment ? widget.step : -widget.step))
        .clamp(widget.min, widget.max);
    widget.onChanged(newValue);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Title
        Text(
          widget.title,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Theme.of(context).colorScheme.onSurface.withOpacity(0.4),
            letterSpacing: 1.2,
          ),
        ).animate().fadeIn(),

        const SizedBox(height: 12),

        // Display + Buttons Row
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _ControlBtn(
                icon: Icons.remove_rounded,
                onTap: () => _handleSingleTap(false),
                onLongPressStart: () => _startPeriodicAction(false),
                onLongPressEnd: _stopPeriodicAction,
              ),
              
              const SizedBox(width: 24),
              
              // Value Display (Reactive to _bufferedValue)
              Container(
                constraints: const BoxConstraints(minWidth: 120),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      widget.valueFormatter?.call(_bufferedValue) ??
                          _bufferedValue.toStringAsFixed(widget.step == 1.0 ? 0 : 1),
                      style: const TextStyle(
                        fontSize: 64,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primaryIndigo,
                        letterSpacing: -2,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      widget.unit,
                      style: TextStyle(
                        fontSize: 18,
                        color: Theme.of(context).colorScheme.onSurface.withOpacity(0.2),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 24),
              
              _ControlBtn(
                icon: Icons.add_rounded,
                onTap: () => _handleSingleTap(true),
                onLongPressStart: () => _startPeriodicAction(true),
                onLongPressEnd: _stopPeriodicAction,
              ),
            ],
          ),
        ).animate().fadeIn(delay: 100.ms),

        const SizedBox(height: 32),

        // Ruler
        SizedBox(
          height: 100,
          child: RulerSlider(
            min: widget.min,
            max: widget.max,
            value: widget.value,
            step: widget.step,
            onChanged: (v) {
              setState(() => _bufferedValue = v);
              widget.onChanged(v);
            },
          ),
        ).animate().fadeIn(delay: 200.ms),
      ],
    );
  }
}

class _ControlBtn extends StatefulWidget {
  final IconData icon;
  final VoidCallback onTap;
  final VoidCallback onLongPressStart;
  final VoidCallback onLongPressEnd;

  const _ControlBtn({
    required this.icon,
    required this.onTap,
    required this.onLongPressStart,
    required this.onLongPressEnd,
  });

  @override
  State<_ControlBtn> createState() => _ControlBtnState();
}

class _ControlBtnState extends State<_ControlBtn> with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 100));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _controller.forward(),
      onTapUp: (_) => _controller.reverse(),
      onTapCancel: () => _controller.reverse(),
      onTap: widget.onTap,
      onLongPressStart: (_) => widget.onLongPressStart(),
      onLongPressEnd: (_) => widget.onLongPressEnd(),
      child: ScaleTransition(
        scale: Tween<double>(begin: 1.0, end: 0.9).animate(_controller),
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.onSurface.withOpacity(0.04),
            shape: BoxShape.circle,
            border: Border.all(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.05)),
          ),
          child: Icon(widget.icon, color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7), size: 24),
        ),
      ),
    );
  }
}
