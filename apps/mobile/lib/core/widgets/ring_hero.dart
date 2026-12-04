import 'package:flutter/widgets.dart';

import '../theme/tokens.dart';

/// Which surface a [GlowRing] sits on.
enum RingTone { light, ocean, night }

/// §9.4 RingHero, v3 look: the glowing ONDA+ ring from the concept
/// screenshots — a faint outer circle, a soft cyan halo, a bright band that
/// runs cyan rim → white → deep cyan bevel, and a filled inner disc.
///
/// Sizes keep the spec meaning: [outer] is the whole box, [ring] the band's
/// outside diameter. [inner] / [fillRing] are accepted for compatibility;
/// the disc is always filled. [dark] picks the ocean tone, [night] the navy
/// tone of the moment screen.
class RingHero extends StatelessWidget {
  const RingHero({
    super.key,
    required this.outer,
    required this.ring,
    this.ringStroke = 12,
    this.inner,
    this.fillRing = false,
    this.dark = false,
    this.night = false,
    this.showDot = false,
    this.dotTop,
    this.dotRight,
    this.child,
  });

  final double outer;
  final double ring;
  final double ringStroke;
  final double? inner;
  final bool fillRing;
  final bool dark;
  final bool night;
  final bool showDot;
  final double? dotTop;
  final double? dotRight;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final tone = night
        ? RingTone.night
        : (dark ? RingTone.ocean : RingTone.light);
    final band = _bandWidth(ring, ringStroke);
    return ExcludeSemantics(
      excluding: child == null,
      child: SizedBox(
        width: outer,
        height: outer,
        child: Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: GlowRingPainter(
                  tone: tone,
                  ring: ring,
                  band: band,
                  outerCircle: outer > ring + 8,
                  dot: showDot,
                ),
              ),
            ),
            if (child != null)
              SizedBox(
                width: ring - band * 2 - 8,
                height: ring - band * 2 - 8,
                child: Center(child: child),
              ),
          ],
        ),
      ),
    );
  }

  static double _bandWidth(double ring, double stroke) {
    final b = ring * 0.13;
    return b < stroke * 1.6 ? stroke * 1.6 : b;
  }
}

/// A [RingHero] whose ring diameter can be animated (breathing circle).
/// [scale] multiplies the ring inside a fixed [outer] box.
class GlowRing extends StatelessWidget {
  const GlowRing({
    super.key,
    required this.size,
    this.tone = RingTone.ocean,
    this.band,
    this.child,
  });

  final double size;
  final RingTone tone;
  final double? band;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final b = band ?? size * 0.13;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: GlowRingPainter(
                tone: tone,
                ring: size,
                band: b,
                outerCircle: false,
                dot: false,
              ),
            ),
          ),
          ?child,
        ],
      ),
    );
  }
}

class GlowRingPainter extends CustomPainter {
  const GlowRingPainter({
    required this.tone,
    required this.ring,
    required this.band,
    required this.outerCircle,
    required this.dot,
  });

  final RingTone tone;
  final double ring;
  final double band;
  final bool outerCircle;
  final bool dot;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final ro = ring / 2; // band outside radius
    final ri = ro - band; // band inside radius
    final light = tone == RingTone.light;

    // Faint outer circle(s).
    if (outerCircle) {
      final line = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = light ? const Color(0x2E7CCBEA) : const Color(0x33A6E4FA);
      canvas.drawCircle(c, size.width / 2 - 0.5, line);
      canvas.drawCircle(
        c,
        ro + (size.width / 2 - ro) * 0.45,
        line..color = line.color.withValues(alpha: line.color.a * 0.6),
      );
    }

    // Soft halo outside the band.
    canvas.drawCircle(
      c,
      ro - band * 0.2,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = band * 1.2
        ..color = light ? const Color(0x5534C6EE) : const Color(0x8848D2F8)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, band * 0.9),
    );

    // Inner disc.
    final disc = switch (tone) {
      RingTone.light => [const Color(0xFFF7FBFE), const Color(0xFFE4F2FA)],
      RingTone.ocean => [const Color(0xFF1C93DA), const Color(0xFF1272B9)],
      RingTone.night => [const Color(0xFF07305F), const Color(0xFF041F44)],
    };
    canvas.drawCircle(
      c,
      ri,
      Paint()
        ..shader = RadialGradient(
          colors: disc,
          stops: const [0.55, 1],
        ).createShader(Rect.fromCircle(center: c, radius: ri)),
    );
    // Inner shadow just inside the band (bevel).
    canvas.save();
    canvas.clipPath(Path()..addOval(Rect.fromCircle(center: c, radius: ri)));
    canvas.drawCircle(
      c,
      ri,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = band * 0.5
        ..color = light ? const Color(0x331088BF) : const Color(0x55031B3D)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, band * 0.35),
    );
    canvas.restore();

    // The band: cyan rim → white → cyan → deep cyan bevel at the inside.
    final f = ri / ro;
    double at(double t) => f + (1 - f) * t; // 0 = inner edge, 1 = outer
    final bandColors = switch (tone) {
      RingTone.light => const [
        Color(0xFF127CB3),
        Color(0xFF1FA6D8),
        Color(0xFF3DC9EF),
        Color(0xFFFFFFFF),
        Color(0xFFFFFFFF),
        Color(0xFF4AD3F4),
      ],
      RingTone.ocean => const [
        Color(0xFF1C9FDC),
        Color(0xFF39C6F0),
        Color(0xFF8FE6FB),
        Color(0xFFFFFFFF),
        Color(0xFFF4FDFF),
        Color(0xFF5CDAF8),
      ],
      RingTone.night => const [
        Color(0xFF0E78C2),
        Color(0xFF27B8EC),
        Color(0xFF7FE4FB),
        Color(0xFFFFFFFF),
        Color(0xFFE8FDFF),
        Color(0xFF39CFF5),
      ],
    };
    final bandPath = Path()
      ..fillType = PathFillType.evenOdd
      ..addOval(Rect.fromCircle(center: c, radius: ro))
      ..addOval(Rect.fromCircle(center: c, radius: ri));
    canvas.drawPath(
      bandPath,
      Paint()
        ..shader = RadialGradient(
          colors: bandColors,
          stops: [at(0), at(0.12), at(0.4), at(0.6), at(0.8), at(1)],
        ).createShader(Rect.fromCircle(center: c, radius: ro)),
    );

    if (dot) {
      final d = ro + (size.width / 2 - ro) * 0.55;
      final p = c + Offset(d * 0.62, -d * 0.78);
      canvas.drawCircle(
        p,
        9,
        Paint()
          ..color = const Color(0x8875DDF8)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
      canvas.drawCircle(p, 5.5, Paint()..color = const Color(0xFFE9FAFF));
      canvas.drawCircle(
        p,
        5.5,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = OndaColors.sky,
      );
    }
  }

  @override
  bool shouldRepaint(GlowRingPainter old) =>
      old.tone != tone ||
      old.ring != ring ||
      old.band != band ||
      old.outerCircle != outerCircle ||
      old.dot != dot;
}
