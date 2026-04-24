import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class PremiumRefreshIndicator extends StatelessWidget {
  final Widget child;
  final Future<void> Function() onRefresh;

  const PremiumRefreshIndicator({
    super.key,
    required this.child,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () async {
        await HapticFeedback.mediumImpact();
        return onRefresh();
      },
      color: Theme.of(context).primaryColor,
      backgroundColor: Colors.grey[900],
      strokeWidth: 3,
      edgeOffset: 20,
      displacement: 40,
      child: child,
    );
  }
}
