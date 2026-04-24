import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../res/app_colors.dart';

class RulerSlider extends StatefulWidget {
  final double min;
  final double max;
  final double value;
  final ValueChanged<double> onChanged;
  final double step;
  final String unit;
  final String Function(double)? valueFormatter;

  const RulerSlider({
    super.key,
    required this.min,
    required this.max,
    required this.value,
    required this.onChanged,
    this.step = 1.0,
    this.unit = '',
    this.valueFormatter,
  });

  @override
  State<RulerSlider> createState() => _RulerSliderState();
}

class _RulerSliderState extends State<RulerSlider> {
  late ScrollController _scrollController;
  final double _pixelsPerStep = 20.0; // Increased for better clarity and touch targets
  bool _isUserScrolling = false;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController(
      initialScrollOffset: _valueToOffset(widget.value),
    );
  }

  @override
  void didUpdateWidget(RulerSlider oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_isUserScrolling && oldWidget.value != widget.value) {
      final double targetOffset = _valueToOffset(widget.value);
      if (_scrollController.hasClients && (_scrollController.offset - targetOffset).abs() > 1.0) {
        _scrollController.jumpTo(targetOffset);
      }
    }
  }

  double _valueToOffset(double value) {
    return (value - widget.min) / widget.step * _pixelsPerStep;
  }

  double _offsetToValue(double offset) {
    return (offset / _pixelsPerStep) * widget.step + widget.min;
  }

  void _handleScroll(double offset) {
    // Determine the value from scroll position
    final double newValue = (_offsetToValue(offset) / widget.step).round() * widget.step;
    final double clamped = newValue.clamp(widget.min, widget.max);
    
    // Only proceed if it's a new value to avoid redundant builds
    if (clamped != widget.value) {
      // 🔴 FIX: Prevent setState() during build by wrapping in post-frame callback
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          widget.onChanged(clamped);
        }
      });

      // Selection click haptics
      if (clamped.toInt() % 5 == 0) {
        HapticFeedback.selectionClick();
      }
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double centerOffset = constraints.maxWidth / 2;
        final int itemCount = ((widget.max - widget.min) / widget.step).toInt() + 1;

        return Stack(
          alignment: Alignment.center,
          children: [
            NotificationListener<ScrollNotification>(
              onNotification: (notification) {
                if (notification is ScrollStartNotification) {
                  _isUserScrolling = true;
                } else if (notification is ScrollUpdateNotification) {
                  _handleScroll(notification.metrics.pixels);
                } else if (notification is ScrollEndNotification) {
                  _isUserScrolling = false;
                  // Smooth snap to nearest tick
                  final double offset = _scrollController.offset;
                  final double snappedOffset = (offset / _pixelsPerStep).round() * _pixelsPerStep;
                  
                  if (_scrollController.hasClients && (offset - snappedOffset).abs() > 0.1) {
                    Future.microtask(() {
                      if (_scrollController.hasClients) {
                        _scrollController.animateTo(
                          snappedOffset,
                          duration: const Duration(milliseconds: 200),
                          curve: Curves.easeOut,
                        );
                      }
                    });
                  }
                }
                return true;
              },
              child: ListView.builder(
                controller: _scrollController,
                scrollDirection: Axis.horizontal,
                physics: const ClampingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
                padding: EdgeInsets.symmetric(horizontal: centerOffset - (_pixelsPerStep / 2)),
                itemCount: itemCount,
                itemExtent: _pixelsPerStep,
                itemBuilder: (context, index) {
                  final double val = widget.min + (index * widget.step);
                  final bool isMajor = (index % 10 == 0);
                  final bool isSemiMajor = (index % 5 == 0);

                  return Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Value Labels
                      SizedBox(
                        height: 20,
                        child: isMajor ? Center(
                          child: UnconstrainedBox(
                            clipBehavior: Clip.none,
                            child: Text(
                              widget.valueFormatter?.call(val) ?? val.toInt().toString(),
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.4),
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                letterSpacing: -0.2,
                              ),
                            ),
                          ),
                        ) : null,
                      ),
                      const SizedBox(height: 12),
                      // Ticks
                      Container(
                        width: isMajor ? 2 : 1.5,
                        height: isMajor ? 32 : (isSemiMajor ? 20 : 12),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.onSurface.withOpacity(isMajor ? 0.3 : 0.1),
                          borderRadius: BorderRadius.circular(1),
                        ),
                      ),
                      const SizedBox(height: 32), // Space for indicator alignment
                    ],
                  );
                },
              ),
            ),

            // Indicator (Modern, clean indicator)
            IgnorePointer(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(height: 32), // Align with ticks
                  Container(
                    width: 3,
                    height: 50,
                    decoration: BoxDecoration(
                      color: AppColors.primaryIndigo,
                      borderRadius: BorderRadius.circular(2),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primaryIndigo.withOpacity(0.4),
                          blurRadius: 10,
                          spreadRadius: 1,
                        )
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
