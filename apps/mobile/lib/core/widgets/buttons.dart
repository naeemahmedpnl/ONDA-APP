import 'package:flutter/material.dart';

import '../theme/tokens.dart';
import '../theme/typography.dart';

/// Shared press feedback: no splash, no shadow (§9.3) — just a colour change.
class _Pressable extends StatefulWidget {
  const _Pressable({
    required this.onPressed,
    required this.builder,
    required this.label,
  });
  final VoidCallback? onPressed;
  final String label;
  final Widget Function(BuildContext context, bool pressed) builder;

  @override
  State<_Pressable> createState() => _PressableState();
}

class _PressableState extends State<_Pressable> {
  bool _pressed = false;

  void _set(bool v) {
    if (_pressed != v) setState(() => _pressed = v);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onPressed,
        onTapDown: enabled ? (_) => _set(true) : null,
        onTapUp: enabled ? (_) => _set(false) : null,
        onTapCancel: enabled ? () => _set(false) : null,
        child: widget.builder(context, _pressed),
      ),
    );
  }
}

class _Spinner extends StatelessWidget {
  const _Spinner({required this.color});
  final Color color;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 18,
    height: 18,
    child: CircularProgressIndicator(strokeWidth: 2.4, color: color),
  );
}

Widget _labelRow({
  required String label,
  required TextStyle style,
  Widget? leading,
  bool loading = false,
  required Color spinnerColor,
}) {
  return Row(
    mainAxisAlignment: MainAxisAlignment.center,
    mainAxisSize: MainAxisSize.min,
    children: [
      if (loading) ...[
        _Spinner(color: spinnerColor),
        const SizedBox(width: 10),
      ],
      if (!loading && leading != null) ...[leading, const SizedBox(width: 10)],
      Flexible(
        child: Text(label, style: style, textAlign: TextAlign.center),
      ),
    ],
  );
}

/// §9.4 PrimaryButton, v3 look — 56 high full pill with a cyan vertical
/// gradient, a soft cyan glow and a trailing chevron (concept screenshots).
/// [onDeep]: white pill with blue text (calm screens). Disabled when
/// [onPressed] is null. [loading] shows a spinner and [loadingLabel].
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.onDeep = false,
    this.loading = false,
    this.loadingLabel,
    this.leading,
    this.height = 56,
    this.chevron = true,
    this.foreground,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool onDeep;
  final bool loading;
  final String? loadingLabel;
  final Widget? leading;
  final double height;

  /// Trailing chevron at the right edge, as in the references.
  final bool chevron;

  /// Text colour override for [onDeep] (navy on the moment screen).
  final Color? foreground;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    final shownLabel = loading ? (loadingLabel ?? label) : label;
    return _Pressable(
      label: shownLabel,
      onPressed: enabled ? onPressed : null,
      builder: (context, pressed) {
        final disabled = !enabled && !loading;
        final Color fg = onDeep
            ? (foreground ?? OndaLook.onButtonWhite)
            : OndaColors.white;
        final BoxDecoration deco;
        if (onDeep) {
          deco = BoxDecoration(
            color: disabled
                ? OndaColors.white.withValues(alpha: 0.55)
                : (pressed ? const Color(0xFFE3F3FB) : const Color(0xFFF9FCFE)),
            borderRadius: BorderRadius.circular(OndaRadii.button),
            boxShadow: disabled
                ? null
                : const [
                    BoxShadow(
                      color: Color(0x5590E3FF),
                      blurRadius: 22,
                      spreadRadius: 1,
                    ),
                  ],
          );
        } else {
          deco = BoxDecoration(
            gradient: disabled
                ? null
                : LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: pressed
                        ? const [Color(0xFF2DB6DD), Color(0xFF1287B2)]
                        : const [OndaLook.buttonTop, OndaLook.buttonBottom],
                  ),
            color: disabled ? OndaColors.primaryDisabled : null,
            borderRadius: BorderRadius.circular(OndaRadii.button),
            boxShadow: disabled
                ? null
                : const [
                    BoxShadow(
                      color: OndaLook.buttonGlow,
                      blurRadius: 18,
                      offset: Offset(0, 8),
                    ),
                  ],
          );
        }
        return ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: height,
            minWidth: double.infinity,
          ),
          child: DecoratedBox(
            decoration: deco,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 44, vertical: 10),
              child: Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  _labelRow(
                    label: shownLabel,
                    style: OndaText.button.copyWith(
                      color: fg,
                      fontSize: 17,
                      fontWeight: onDeep ? FontWeight.w700 : FontWeight.w600,
                    ),
                    leading: leading,
                    loading: loading,
                    spinnerColor: fg,
                  ),
                  if (chevron && !loading)
                    Positioned(
                      right: -22,
                      child: Icon(
                        Icons.chevron_right_rounded,
                        size: 26,
                        color: fg.withValues(alpha: disabled ? 0.6 : 0.95),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// §9.4 SecondaryButton, v3 look — 52 high outlined pill: translucent white
/// fill, pale cyan border, cyan text and a trailing chevron. [onDeep]:
/// transparent with a white hairline and white text. [neutral]: grey text,
/// no chevron (§10.16 "Skip for now").
class SecondaryButton extends StatelessWidget {
  const SecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.onDeep = false,
    this.neutral = false,
    this.loading = false,
    this.loadingLabel,
    this.leading,
    this.chevron,
    this.height = 52,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool onDeep;
  final bool neutral;
  final bool loading;
  final String? loadingLabel;
  final Widget? leading;
  final bool? chevron;
  final double height;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    final shownLabel = loading ? (loadingLabel ?? label) : label;
    final showChevron = chevron ?? (!neutral && !onDeep);
    return _Pressable(
      label: shownLabel,
      onPressed: enabled ? onPressed : null,
      builder: (context, pressed) {
        Color bg = onDeep ? const Color(0x00000000) : const Color(0xB3FFFFFF);
        final Color borderC = onDeep
            ? const Color(0xB3FFFFFF)
            : (neutral ? OndaColors.inputBorder : OndaColors.borderStrong);
        Color fg = onDeep
            ? OndaColors.white
            : (neutral ? OndaColors.textBody : OndaColors.primary);
        if (pressed) {
          bg = onDeep ? const Color(0x1FFFFFFF) : OndaColors.mist;
        }
        if (!enabled && !loading) fg = fg.withValues(alpha: 0.45);
        return ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: height,
            minWidth: double.infinity,
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(OndaRadii.button),
              border: Border.all(color: borderC, width: onDeep ? 1.2 : 1),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 44, vertical: 10),
              child: Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  _labelRow(
                    label: shownLabel,
                    style: OndaText.button.copyWith(
                      fontSize: neutral ? 16 : 17,
                      fontWeight: neutral ? FontWeight.w500 : FontWeight.w600,
                      color: fg,
                    ),
                    leading: leading,
                    loading: loading,
                    spinnerColor: fg,
                  ),
                  if (showChevron && !loading)
                    Positioned(
                      right: -22,
                      child: Icon(
                        Icons.chevron_right_rounded,
                        size: 24,
                        color: onDeep ? fg : OndaColors.chevron,
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// §9.4 TextButton — 44–48 high, primary 14–15/600 (white on deep blue).
/// Named `OndaTextButton` to avoid clashing with Material's `TextButton`.
class OndaTextButton extends StatelessWidget {
  const OndaTextButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.onDeep = false,
    this.height = 44,
    this.fontSize = 14,
    this.expand = true,
    this.color,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool onDeep;
  final double height;
  final double fontSize;
  final bool expand;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return _Pressable(
      label: label,
      onPressed: onPressed,
      builder: (context, pressed) {
        Color fg = color ?? (onDeep ? OndaColors.white : OndaColors.primary);
        if (pressed) {
          fg = onDeep ? OndaColors.onDeepBody : OndaColors.primaryPressed;
        }
        if (onPressed == null) fg = fg.withValues(alpha: 0.45);
        return ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: height,
            minWidth: expand ? double.infinity : 44,
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: expand ? 8 : 0,
              vertical: 4,
            ),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: OndaText.family,
                  fontSize: fontSize,
                  height: 20 / fontSize,
                  fontWeight: FontWeight.w600,
                  color: fg,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Destructive filled button (`worse` bg, white text) — §10.17 delete
/// dialog "Delete account". Same shape as [PrimaryButton].
class DestructiveButton extends StatelessWidget {
  const DestructiveButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
  });
  final String label;
  final VoidCallback? onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    return _Pressable(
      label: label,
      onPressed: enabled ? onPressed : null,
      builder: (context, pressed) => ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: 52,
          minWidth: double.infinity,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: pressed ? const Color(0xFF8A3714) : OndaColors.worse,
            borderRadius: BorderRadius.circular(OndaRadii.button),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: _labelRow(
                label: label,
                style: OndaText.button.copyWith(
                  fontSize: 15,
                  color: OndaColors.white,
                ),
                loading: loading,
                spinnerColor: OndaColors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
