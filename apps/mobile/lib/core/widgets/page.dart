import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/theme.dart';
import '../theme/tokens.dart';
import '../theme/typography.dart';
import 'back_button.dart';
import 'backdrop.dart';
import 'brand_mark.dart';

/// Screen frame shared by every screen (§9.3):
///  * paper (light) or deepBlue ([dark]) background, edge to edge;
///  * status bar icons light on deep blue, dark elsewhere;
///  * 24 px gutters, design top/bottom padding plus safe areas;
///  * content fills the viewport (so `Spacer` / `spaceBetween` work like
///    the references) but scrolls when text is scaled up to 130 %.
class OndaPage extends StatelessWidget {
  const OndaPage({
    super.key,
    required this.child,
    this.dark = false,
    this.top = 20,
    this.bottom = 32,
    this.horizontal = OndaSpace.gutter,
    this.inTabShell = false,
    this.scrollController,
    this.scrollable = true,
    this.backdrop,
    this.glowAt = 0.36,
  });

  /// Background art. Defaults to [OndaBackdrop.ocean] when [dark], else
  /// [OndaBackdrop.light].
  final OndaBackdrop? backdrop;

  /// Where the ocean/night glow sits (0–1 of the screen height).
  final double glowAt;

  final Widget child;
  final bool dark;
  final double top;
  final double bottom;
  final double horizontal;

  /// Tab screens sit above the [OndaTabBar], which owns the bottom inset.
  final bool inTabShell;
  final ScrollController? scrollController;

  /// When false the content is laid out in the viewport without a scroll
  /// view — for screens that own an inner scrolling area (Sync log).
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    final safe = MediaQuery.paddingOf(context);
    // Keep bottom actions above the keyboard (screens aren't in a Scaffold).
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final bottomPad =
        (inTabShell
            ? bottom
            : (bottom > safe.bottom + 12 ? bottom : safe.bottom + 12)) +
        (keyboard > safe.bottom ? keyboard - safe.bottom : 0);
    final fg = dark ? OndaColors.white : OndaColors.navy;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: dark ? OndaStatusBar.onDeep : OndaStatusBar.onLight,
      child: Material(
        color: dark ? OndaColors.deepBlue : OndaColors.paper,
        child: BackdropPaint(
          backdrop:
              backdrop ?? (dark ? OndaBackdrop.ocean : OndaBackdrop.light),
          glowAt: glowAt,
          child: DefaultTextStyle.merge(
          style: OndaText.body.copyWith(color: fg),
          child: scrollable
              ? CustomScrollView(
                  controller: scrollController,
                  slivers: [
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          horizontal,
                          safe.top + top,
                          horizontal,
                          bottomPad,
                        ),
                        child: child,
                      ),
                    ),
                  ],
                )
              : Padding(
                  padding: EdgeInsets.fromLTRB(
                    horizontal,
                    safe.top + top,
                    horizontal,
                    bottomPad,
                  ),
                  child: child,
                ),
          ),
        ),
      ),
    );
  }
}

/// 22 px checkbox (§10.3) — primary fill with a white check when on. Pair
/// it with [CheckboxRow] so the label is tappable too.
class OndaCheckbox extends StatelessWidget {
  const OndaCheckbox({super.key, required this.value});
  final bool value;

  @override
  Widget build(BuildContext context) => Container(
    width: 22,
    height: 22,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: value ? OndaColors.primary : OndaColors.surface,
      borderRadius: BorderRadius.circular(5),
      border: Border.all(
        color: value ? OndaColors.primary : OndaColors.chevron,
        width: 1.5,
      ),
    ),
    child: value
        ? const Icon(Icons.check_rounded, size: 17, color: OndaColors.white)
        : null,
  );
}

/// Checkbox + label, whole row tappable (≥ 44 px), announced as a checkbox.
class CheckboxRow extends StatelessWidget {
  const CheckboxRow({
    super.key,
    required this.value,
    required this.onChanged,
    required this.label,
  });
  final bool value;
  final ValueChanged<bool> onChanged;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      checked: value,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged(!value),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                OndaCheckbox(value: value),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(
                      fontFamily: OndaText.family,
                      fontSize: 13,
                      height: 19 / 13,
                      color: OndaColors.textBody,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Light bottom sheet (§10.18): white, top radius 24, padding 24, drag
/// handle. Content scrolls if it doesn't fit (130 % text).
Future<T?> showOndaSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) {
  return showModalBottomSheet<T>(
    context: context,
    // Above the tab bar (the tab screens live in a nested navigator).
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: OndaColors.surface,
    elevation: 0,
    barrierColor: const Color(0x660B1B33),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => AnnotatedRegion<SystemUiOverlayStyle>(
      value: OndaStatusBar.onLight,
      child: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            24,
            10,
            24,
            24 + MediaQuery.paddingOf(ctx).bottom,
          ),
          child: DefaultTextStyle.merge(
            style: OndaText.body.copyWith(color: OndaColors.navy),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 5,
                    margin: const EdgeInsets.only(bottom: 18),
                    decoration: BoxDecoration(
                      color: OndaColors.border,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
                builder(ctx),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// Small section label (14/700 muted), e.g. "Today", "Your data".
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      text,
      style: const TextStyle(
        fontFamily: OndaText.family,
        fontSize: 14,
        height: 20 / 14,
        fontWeight: FontWeight.w700,
        color: OndaColors.textMuted,
      ),
    ),
  );
}

/// Muted step / meta label ("Step 1 of 3", "2 min ago").
class MetaLabel extends StatelessWidget {
  const MetaLabel(
    this.text, {
    super.key,
    this.color = OndaColors.textMuted,
    this.fontSize = 13,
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
      height: 18 / 13,
      fontWeight: FontWeight.w600,
      color: color,
    ),
  );
}

/// v3 header row (concept screenshots): bare back chevron on the left, the
/// ONDA+ logo centred, an optional [trailing] action on the right.
class OndaHeader extends StatelessWidget {
  const OndaHeader({
    super.key,
    this.onBack,
    this.trailing,
    this.onDeep = false,
    this.logoWidth = 168,
    this.showLogo = true,
  });

  final VoidCallback? onBack;
  final Widget? trailing;
  final bool onDeep;
  final double logoWidth;
  final bool showLogo;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: logoWidth * 130 / 445 + 8,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (showLogo) BrandMark(onDeep: onDeep, width: logoWidth),
          if (onBack != null)
            Align(
              alignment: Alignment.centerLeft,
              child: BackButton44(onPressed: onBack, onDeep: onDeep),
            ),
          if (trailing != null)
            Align(alignment: Alignment.centerRight, child: trailing),
        ],
      ),
    );
  }
}

/// Centred screen title + optional subtitle (v3 look).
class OndaTitle extends StatelessWidget {
  const OndaTitle(
    this.title, {
    super.key,
    this.subtitle,
    this.onDeep = false,
    this.style,
    this.subtitleStyle,
    this.gap = 8,
  });

  final String title;
  final String? subtitle;
  final bool onDeep;
  final TextStyle? style;
  final TextStyle? subtitleStyle;
  final double gap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: (style ?? OndaText.h1.copyWith(fontSize: 32, height: 1.15))
                .copyWith(color: onDeep ? OndaColors.white : OndaColors.navy),
          ),
        ),
        if (subtitle != null) ...[
          SizedBox(height: gap),
          Text(
            subtitle!,
            textAlign: TextAlign.center,
            style:
                subtitleStyle ??
                OndaText.body.copyWith(
                  fontSize: 17,
                  height: 1.4,
                  color: onDeep ? OndaColors.onDeepBody : OndaColors.textMuted,
                ),
          ),
        ],
      ],
    );
  }
}

/// Faint concentric pulse rings behind a product shot (refs 6, 7, 13).
class PulseRings extends StatelessWidget {
  const PulseRings({super.key, required this.size, required this.child});
  final double size;
  final Widget child;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: Stack(
      alignment: Alignment.center,
      clipBehavior: Clip.none,
      children: [
        for (final f in const [1.0, 0.84, 0.68])
          Container(
            width: size * f,
            height: size * f,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: const Color(0xFFBFE6F6).withValues(
                  alpha: 0.35 + (1 - f) * 1.2,
                ),
                width: 1.4,
              ),
              gradient: RadialGradient(
                colors: [
                  const Color(0x00E6F6FD),
                  const Color(0xFFE6F6FD).withValues(alpha: 0.25),
                ],
              ),
            ),
          ),
        child,
      ],
    ),
  );
}
