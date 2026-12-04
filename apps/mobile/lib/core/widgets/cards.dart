import 'package:flutter/widgets.dart';

import '../theme/tokens.dart';

/// §9.4 Card — v3 look: frosted white, cool hairline, faint soft shadow.
class OndaCard extends StatelessWidget {
  const OndaCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = OndaRadii.card,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: padding,
    decoration: BoxDecoration(
      color: OndaLook.cardFill,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: OndaColors.border),
      boxShadow: const [
        BoxShadow(
          color: OndaLook.cardShadow,
          blurRadius: 24,
          offset: Offset(0, 8),
        ),
      ],
    ),
    child: child,
  );
}

/// §9.4 MistCard — pale sky fill with a hairline (v3 look).
class MistCard extends StatelessWidget {
  const MistCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    this.radius = OndaRadii.card,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: padding,
    decoration: BoxDecoration(
      color: const Color(0xFFF0F7FC),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: const Color(0xFFE6F1F8)),
    ),
    child: child,
  );
}

/// Icon tile — v3 look: a soft cyan-tinted circle (concept screenshots).
class IconTile extends StatelessWidget {
  const IconTile({
    super.key,
    required this.child,
    this.size = 40,
    this.color = OndaLook.tileFill,
  });
  final Widget child;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    child: child,
  );
}

/// Horizontal 1 px divider used inside cards.
class OndaDivider extends StatelessWidget {
  const OndaDivider({
    super.key,
    this.color = OndaColors.divider,
    this.indent = 0,
  });
  final Color color;
  final double indent;
  @override
  Widget build(BuildContext context) => Container(
    height: 1,
    margin: EdgeInsets.only(left: indent),
    color: color,
  );
}
