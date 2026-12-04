import 'package:flutter/widgets.dart';

import '../theme/tokens.dart';
import '../theme/typography.dart';

/// §9.4 Chip variants. `worse` is used for the Home "Worse" check-in chip;
/// `outlineDark` is the 1 px deepLine chip on deep blue (§10.9).
enum ChipVariant { success, warning, neutral, info, worse, outlineDark }

/// §9.4 Chip — radius 999, padding 4–7 × 10–12, micro 700 text, optional
/// 8 px status dot or leading widget (e.g. a check icon).
class OndaChip extends StatelessWidget {
  const OndaChip({
    super.key,
    required this.label,
    this.variant = ChipVariant.neutral,
    this.dot = false,
    this.leading,
    this.fontSize = 12,
    this.padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
  });

  final String label;
  final ChipVariant variant;
  final bool dot;
  final Widget? leading;
  final double fontSize;
  final EdgeInsetsGeometry padding;

  (Color bg, Color fg, Color dotColor, Color? border) get _colors =>
      switch (variant) {
        ChipVariant.success => (
          OndaColors.successBg,
          OndaColors.success,
          OndaColors.successDot,
          null,
        ),
        ChipVariant.warning => (
          OndaColors.warningBg,
          OndaColors.warning,
          OndaColors.warningDot,
          null,
        ),
        ChipVariant.neutral => (
          OndaColors.track,
          OndaColors.textBody,
          OndaColors.textMuted,
          null,
        ),
        ChipVariant.info => (
          OndaColors.mist,
          OndaColors.primary,
          OndaColors.primary,
          null,
        ),
        ChipVariant.worse => (
          OndaColors.worseBg,
          OndaColors.worse,
          OndaColors.worse,
          null,
        ),
        ChipVariant.outlineDark => (
          const Color(0x1FFFFFFF),
          OndaColors.white,
          OndaColors.skyLight,
          const Color(0x66FFFFFF),
        ),
      };

  @override
  Widget build(BuildContext context) {
    final (bg, fg, dotColor, border) = _colors;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(OndaRadii.chip),
        border: border == null ? null : Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dot) ...[
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
          ],
          if (leading != null) ...[leading!, const SizedBox(width: 6)],
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                fontFamily: OndaText.family,
                fontSize: fontSize,
                height: 18 / 12,
                fontWeight: variant == ChipVariant.outlineDark
                    ? FontWeight.w600
                    : FontWeight.w700,
                color: fg,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
