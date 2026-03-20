import 'package:flutter/material.dart';

/// A widget that animates between locked/unlocked/redeemed gift states
/// using cross-fade transitions.
class AnimatedStatusCard extends StatelessWidget {
  final String status;
  final Widget lockedChild;
  final Widget unlockedChild;
  final Widget redeemedChild;

  const AnimatedStatusCard({
    super.key,
    required this.status,
    required this.lockedChild,
    required this.unlockedChild,
    required this.redeemedChild,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 500),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) {
        return FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.92, end: 1.0).animate(animation),
            child: child,
          ),
        );
      },
      child: KeyedSubtree(
        key: ValueKey<String>(status),
        child: _childForStatus(),
      ),
    );
  }

  Widget _childForStatus() {
    switch (status) {
      case 'unlocked':
        return unlockedChild;
      case 'redeemed':
        return redeemedChild;
      default:
        return lockedChild;
    }
  }
}
