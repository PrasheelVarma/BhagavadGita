import 'package:flutter/material.dart';

import '../theme.dart';

/// Subtle antique-gold hairline divider with a centered temple diamond motif.
/// Used to separate major editorial sections with quiet sacred restraint.
class TempleDivider extends StatelessWidget {
  final Color? backgroundColor;

  const TempleDivider({super.key, this.backgroundColor});

  @override
  Widget build(BuildContext context) {
    final lineColor = GitaColors.antiqueGold.withValues(alpha: 0.45);

    return Container(
      width: double.infinity,
      color: backgroundColor,
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Container(height: 1, color: lineColor)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Transform.rotate(
              angle: 0.785398, // 45 degrees
              child: Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  border: Border.all(
                    color: GitaColors.antiqueGold.withValues(alpha: 0.75),
                    width: 1.2,
                  ),
                ),
                child: Center(
                  child: Container(
                    width: 2.5,
                    height: 2.5,
                    color: GitaColors.crimson.withValues(alpha: 0.7),
                  ),
                ),
              ),
            ),
          ),
          Expanded(child: Container(height: 1, color: lineColor)),
        ],
      ),
    );
  }
}
