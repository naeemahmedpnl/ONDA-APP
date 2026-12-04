import 'package:flutter/widgets.dart';

import '../theme/tokens.dart';
import '../theme/typography.dart';
import 'cards.dart';
import 'onda_icon.dart';

/// How a [ListRow] shows its leading icon.
enum RowIconStyle {
  /// 36 px mist tile, radius 10, 18 px primary icon (§9.4 ListRow).
  tile,

  /// Bare 20 px primary icon (refs 13, 35).
  bare,
}

/// §9.4 ListRow — min height 52–62, padding 0 16, optional icon tile, title
/// (rowTitle), subtitle (caption, textMuted), trailing chevron or value.
/// Heights are minimums so text can grow to 130 %.
class ListRow extends StatelessWidget {
  const ListRow({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.iconStyle = RowIconStyle.tile,
    this.trailing,
    this.chevron = false,
    this.onTap,
    this.minHeight = 56,
    this.titleStyle,
    this.semanticLabel,
  });

  final String title;
  final String? subtitle;
  final OndaIcons? icon;
  final RowIconStyle iconStyle;
  final Widget? trailing;
  final bool chevron;
  final VoidCallback? onTap;
  final double minHeight;
  final TextStyle? titleStyle;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    Widget? leading;
    if (icon != null) {
      leading = iconStyle == RowIconStyle.tile
          ? IconTile(
              size: 42,
              child: OndaIcon(icon!, size: 21, color: OndaColors.primary),
            )
          : OndaIcon(icon!, size: 20, color: OndaColors.primary);
    }
    final row = ConstrainedBox(
      constraints: BoxConstraints(minHeight: minHeight),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            if (leading != null) ...[leading, const SizedBox(width: 14)],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: (titleStyle ?? OndaText.rowTitle).copyWith(
                      color: OndaColors.navy,
                    ),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      style: OndaText.caption.copyWith(
                        color: OndaColors.textMuted,
                      ),
                    ),
                ],
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: 12), trailing!],
            if (chevron) ...[
              const SizedBox(width: 12),
              const OndaIcon(
                OndaIcons.chevronRight,
                size: 18,
                color: OndaColors.chevron,
              ),
            ],
          ],
        ),
      ),
    );
    if (onTap == null) {
      return MergeSemantics(child: row);
    }
    return Semantics(
      button: true,
      label: semanticLabel,
      child: MergeSemantics(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: row,
        ),
      ),
    );
  }
}

/// A white card holding rows separated by 1 px `divider` lines.
class RowGroup extends StatelessWidget {
  const RowGroup({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final items = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) items.add(const OndaDivider());
      items.add(children[i]);
    }
    return OndaCard(
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(OndaRadii.card - 1),
        child: Column(mainAxisSize: MainAxisSize.min, children: items),
      ),
    );
  }
}

/// Trailing value text for a row ("72%", "3 moments", "On").
class RowValue extends StatelessWidget {
  const RowValue(
    this.text, {
    super.key,
    this.color = OndaColors.navy,
    this.fontSize = 14,
  });
  final String text;
  final Color color;
  final double fontSize;
  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(
      fontFamily: OndaText.family,
      fontSize: fontSize,
      height: 20 / fontSize,
      fontWeight: FontWeight.w700,
      color: color,
    ),
  );
}
