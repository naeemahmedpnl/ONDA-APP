import 'package:flutter/material.dart';

import '../theme/tokens.dart';
import '../theme/typography.dart';
import 'art.dart';
import 'onda_icon.dart';

/// §9.4 WarningBanner — warningBg, radius 14, padding 12 14, icon 18
/// warning, text 13/18 warning.
class WarningBanner extends StatelessWidget {
  const WarningBanner({
    super.key,
    required this.text,
    this.icon = OndaIcons.warning,
  });
  final String text;
  final OndaIcons icon;

  @override
  Widget build(BuildContext context) => _Banner(
    bg: OndaColors.warningBg,
    fg: OndaColors.warning,
    icon: icon,
    text: text,
  );
}

/// Info variant in the WarningBanner shape, on mist (ref 07 tip, ref 33).
class InfoBanner extends StatelessWidget {
  const InfoBanner({super.key, required this.text, this.icon = OndaIcons.info});
  final String text;
  final OndaIcons icon;

  @override
  Widget build(BuildContext context) => _Banner(
    bg: OndaColors.mist,
    fg: OndaColors.textBody,
    iconColor: OndaColors.primary,
    icon: icon,
    text: text,
  );
}

class _Banner extends StatelessWidget {
  const _Banner({
    required this.bg,
    required this.fg,
    required this.icon,
    required this.text,
    this.iconColor,
  });
  final Color bg;
  final Color fg;
  final Color? iconColor;
  final OndaIcons icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          OndaIcon(icon, size: 18, color: iconColor ?? fg),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text, style: OndaText.caption.copyWith(color: fg)),
          ),
        ],
      ),
    );
  }
}

/// §9.4 WearableIllustration — v3 look: the ONDA+ wristband product shot
/// (see [WristbandImage]); [width] is the image width.
class WearableIllustration extends StatelessWidget {
  const WearableIllustration({super.key, this.width = 220});
  final double width;

  @override
  Widget build(BuildContext context) => WristbandImage(width: width);
}

/// Filled status circle with a white check (ref 07 "Done" 26 green, ref 35
/// "Included" 24 primary). Colour is never the only signal: [semanticLabel].
class CheckCircle extends StatelessWidget {
  const CheckCircle({
    super.key,
    this.size = 26,
    this.color = OndaColors.successDot,
    this.semanticLabel = 'Done',
  });
  final double size;
  final Color color;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) => Semantics(
    label: semanticLabel,
    excludeSemantics: true,
    child: Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: OndaIcon(
        OndaIcons.checkBold,
        size: size * 0.54,
        color: OndaColors.white,
      ),
    ),
  );
}

/// 22 px ring spinner (ref 07): 3 px #D5E1F2 track, primary arc.
class OndaSpinner extends StatelessWidget {
  const OndaSpinner({
    super.key,
    this.size = 22,
    this.semanticLabel = 'In progress',
  });
  final double size;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) => Semantics(
    label: semanticLabel,
    excludeSemantics: true,
    child: SizedBox(
      width: size,
      height: size,
      child: const CircularProgressIndicator(
        strokeWidth: 3,
        color: OndaColors.primary,
        backgroundColor: Color(0xFFD3EEF8),
      ),
    ),
  );
}
