import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../theme/tokens.dart';

/// Screen backgrounds from the v3 concept screenshots.
///  * [light]: near-white paper with soft sky waves along the bottom.
///  * [ocean]: bright blue gradient with a glow behind the hero ring, light
///    waves and a few glowing specks (calm screens 14, 15/16, 17).
///  * [night]: deep navy with fine flowing wave lines (moment screen 38).
enum OndaBackdrop { light, ocean, night }

/// Paints an [OndaBackdrop] behind [child], filling the whole screen.
class BackdropPaint extends StatelessWidget {
  const BackdropPaint({
    super.key,
    required this.backdrop,
    required this.child,
    this.glowAt = 0.36,
  });

  final OndaBackdrop backdrop;
  final Widget child;

  /// Vertical position (0–1) of the ocean glow, where the hero ring sits.
  final double glowAt;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _BackdropPainter(backdrop, glowAt),
    child: child,
  );
}

class _BackdropPainter extends CustomPainter {
  const _BackdropPainter(this.backdrop, this.glowAt);
  final OndaBackdrop backdrop;
  final double glowAt;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    switch (backdrop) {
      case OndaBackdrop.light:
        canvas.drawRect(
          rect,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [OndaLook.paperTop, OndaLook.paperBottom],
            ).createShader(rect),
        );
        // Faint cool blooms at the edges, as in the references.
        _bloom(canvas, Offset(0, size.height * 0.25), size.width * 0.7,
            const Color(0x14A9DDF5));
        _bloom(canvas, Offset(size.width, size.height * 0.55),
            size.width * 0.6, const Color(0x10A9DDF5));
        _waves(canvas, size, OndaLook.wave, OndaLook.waveDeep, 0.85);
      case OndaBackdrop.ocean:
        canvas.drawRect(
          rect,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                OndaLook.oceanTop,
                OndaLook.oceanMid,
                OndaLook.oceanBottom,
              ],
              stops: [0, 0.48, 1],
            ).createShader(rect),
        );
        _bloom(canvas, Offset(size.width / 2, size.height * glowAt),
            size.width * 0.75, const Color(0x5554D3F7));
        _waves(canvas, size, const Color(0x2690DDF8),
            const Color(0x1FBDEBFB), 0.78);
        _specks(canvas, size);
      case OndaBackdrop.night:
        canvas.drawRect(
          rect,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [OndaLook.nightTop, OndaLook.nightBottom],
            ).createShader(rect),
        );
        _bloom(canvas, Offset(size.width / 2, size.height * glowAt),
            size.width * 0.6, const Color(0x2238B6F0));
        _lines(canvas, size);
    }
  }

  void _bloom(Canvas canvas, Offset c, double r, Color color) {
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(
          colors: [color, color.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
  }

  /// Two soft overlapping waves along the bottom of the screen.
  void _waves(Canvas canvas, Size s, Color back, Color front, double top) {
    final h = s.height, w = s.width;
    final p1 = Path()
      ..moveTo(0, h * top)
      ..cubicTo(w * 0.3, h * (top - 0.05), w * 0.55, h * (top + 0.06), w,
          h * (top - 0.03))
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(p1, Paint()..color = back);
    final t2 = top + 0.06;
    final p2 = Path()
      ..moveTo(0, h * (t2 + 0.03))
      ..cubicTo(w * 0.35, h * (t2 + 0.07), w * 0.6, h * (t2 - 0.04), w,
          h * (t2 + 0.02))
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(p2, Paint()..color = front);
  }

  /// A few glowing specks (ocean screens).
  void _specks(Canvas canvas, Size s) {
    const pts = [
      (0.84, 0.29, 7.0),
      (0.08, 0.43, 4.0),
      (0.89, 0.48, 3.0),
      (0.13, 0.08, 2.5),
      (0.95, 0.515, 3.5),
    ];
    for (final (x, y, r) in pts) {
      final c = Offset(s.width * x, s.height * y);
      canvas.drawCircle(
        c,
        r * 2.6,
        Paint()
          ..color = const Color(0x6696E6FF)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 1.4),
      );
      canvas.drawCircle(c, r, Paint()..color = const Color(0xE6D6F7FF));
    }
  }

  /// Fine flowing lines (night screen).
  void _lines(Canvas canvas, Size s) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = OndaLook.nightLine;
    for (var i = 0; i < 22; i++) {
      final base = s.height * (0.68 + i * 0.012);
      final amp = 26.0 + i * 1.6;
      final path = Path()..moveTo(0, base);
      for (var x = 0.0; x <= s.width; x += 6) {
        final y = base +
            math.sin(x / s.width * math.pi * 1.6 + i * 0.12) * amp -
            x / s.width * 40;
        path.lineTo(x, y);
      }
      canvas.drawPath(path, paint);
    }
    for (var i = 0; i < 14; i++) {
      final base = s.height * (0.28 + i * 0.012);
      final path = Path()..moveTo(0, base);
      for (var x = 0.0; x <= s.width * 0.55; x += 6) {
        final y = base + math.sin(x / s.width * math.pi * 2.2 + i * 0.2) * 30;
        path.lineTo(x, y);
      }
      canvas.drawPath(path, paint..color = const Color(0x224E8FD0));
    }
  }

  @override
  bool shouldRepaint(_BackdropPainter old) =>
      old.backdrop != backdrop || old.glowAt != glowAt;
}
