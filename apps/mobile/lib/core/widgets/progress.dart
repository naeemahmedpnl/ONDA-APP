import 'package:flutter/widgets.dart';

import '../theme/tokens.dart';

/// §9.4 ProgressBar — 8 high, radius 4, track bg; fill primary (sync) or
/// sky (storage). [value] is 0–1.
class OndaProgressBar extends StatelessWidget {
  const OndaProgressBar({
    super.key,
    required this.value,
    this.color = OndaColors.primary,
    this.width,
    this.height = 8,
  });
  final double value;
  final Color color;
  final double? width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final v = value.clamp(0.0, 1.0);
    return SizedBox(
      width: width,
      height: height,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: OndaColors.track,
          borderRadius: BorderRadius.circular(height / 2),
        ),
        child: Align(
          alignment: Alignment.centerLeft,
          child: FractionallySizedBox(
            widthFactor: v,
            heightFactor: 1,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [color.withValues(alpha: 0.85), color],
                ),
                borderRadius: BorderRadius.circular(height / 2),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// §9.4 BreathProgress — [total] dots (v3 look); the first [done] are
/// bright, the current one slightly larger.
class BreathProgress extends StatelessWidget {
  const BreathProgress({super.key, required this.done, this.total = 12});
  final int done;
  final int total;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < total; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            // v3 look: small dots; the current breath is larger and bright.
            Container(
              width: i == done - 1 ? 9 : 7,
              height: i == done - 1 ? 9 : 7,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i < done
                    ? const Color(0xFFE6FAFF)
                    : const Color(0x59FFFFFF),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
