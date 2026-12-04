import 'package:flutter/widgets.dart';


/// ONDA+ logo (ring + "onda+" wordmark + "WEARABLE MENTAL WELLNESS").
///
/// v3 look: uses the logo cut out of the ONDA+ concept screenshots
/// (`assets/images/logo_dark.png` / `logo_light.png`). Swap those files for
/// the official artwork when ONDA+ supplies it. [onDeep] picks the white
/// wordmark for blue/navy screens. [compact] is the smaller header size.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.onDeep = false, this.width});
  final bool onDeep;

  /// Logo width in logical px (height follows the 445:130 artwork).
  final double? width;

  @override
  Widget build(BuildContext context) {
    final w = width ?? 168;
    return Semantics(
      label: 'ONDA+',
      excludeSemantics: true,
      child: Image.asset(
        onDeep ? 'assets/images/logo_light.png' : 'assets/images/logo_dark.png',
        width: w,
        height: w * 130 / 445,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
      ),
    );
  }
}

/// Paints the 26×26 brand ring + dot (geometry from the design references).
class BrandRingPainter extends CustomPainter {
  const BrandRingPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 26;
    canvas.drawCircle(
      Offset(12 * s, 14 * s),
      8.5 * s,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3 * s
        ..color = color
        ..isAntiAlias = true,
    );
    canvas.drawCircle(Offset(21.5 * s, 4.5 * s), 2 * s, Paint()..color = color);
  }

  @override
  bool shouldRepaint(BrandRingPainter old) => old.color != color;
}

/// A plain ring (e.g. the 18 px "take a moment" ring, the 40 px banner ring,
/// the white ring inside the Home "Take a moment" button).
class RingDot extends StatelessWidget {
  const RingDot({
    super.key,
    required this.size,
    required this.stroke,
    required this.color,
  });
  final double size;
  final double stroke;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(color: color, width: stroke),
    ),
  );
}

/// Small glowing ring used as a leading icon inside buttons ("Get started",
/// "Take a moment", "Take another moment") — v3 look.
class ButtonRing extends StatelessWidget {
  const ButtonRing({
    super.key,
    this.size = 28,
    this.color = const Color(0xFFFFFFFF),
    this.glow = const Color(0x9978E3FF),
    this.dot = true,
  });
  final double size;
  final Color color;
  final Color glow;
  final bool dot;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size + 6,
    height: size,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: color, width: size * 0.12),
            boxShadow: [BoxShadow(color: glow, blurRadius: 8)],
          ),
        ),
        if (dot)
          Positioned(
            right: 0,
            top: 0,
            child: Container(
              width: size * 0.14,
              height: size * 0.14,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
          ),
      ],
    ),
  );
}
