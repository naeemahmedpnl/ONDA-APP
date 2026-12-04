import 'package:flutter/material.dart';

import '../../../core/theme/tokens.dart';
import '../../../core/theme/typography.dart';
import '../../../core/widgets/widgets.dart';
import 'view_models.dart';

/// 18 How are you now (`/pause/check-in`) — §10.16, ref 18.
///
/// Better / Same / Skip → caller saves and goes Home. Worse → caller saves
/// and shows the support sheet ([showSupportSheet]).
class CheckInScreen extends StatelessWidget {
  const CheckInScreen({
    super.key,
    required this.endedEarly,
    required this.minutes,
    required this.onAnswer,
  });

  /// true → neutral "Pause ended early" chip.
  final bool endedEarly;

  /// Pause length for "Pause complete · {m} min".
  final int minutes;
  final ValueChanged<CheckInChoice> onAnswer;

  @override
  Widget build(BuildContext context) {
    return OndaPage(
      top: 16,
      bottom: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Center(child: BrandMark(width: 180)),
          const SizedBox(height: 12),
          Center(
            child: endedEarly
                ? const OndaChip(
                    label: 'Pause ended early',
                    variant: ChipVariant.neutral,
                    fontSize: 13,
                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  )
                : OndaChip(
                    label: 'Pause complete · $minutes min',
                    variant: ChipVariant.success,
                    fontSize: 13,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    leading: const OndaIcon(
                      OndaIcons.checkChip,
                      size: 14,
                      color: OndaColors.success,
                    ),
                  ),
          ),
          const SizedBox(height: 14),
          const OndaTitle(
            'How are you now?',
            subtitle: 'A quick check-in. There’s no right or wrong answer.',
            style: TextStyle(
              fontFamily: OndaText.family,
              fontSize: 36,
              height: 1.15,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.8,
            ),
            subtitleStyle: TextStyle(
              fontFamily: OndaText.family,
              fontSize: 18,
              height: 1.4,
              color: OndaColors.textMuted,
            ),
          ),
          const SizedBox(height: 20),
          _Option(
            title: 'Better',
            subtitle: 'I feel a bit calmer',
            face: _Face.better,
            onTap: () => onAnswer(CheckInChoice.better),
          ),
          const SizedBox(height: 12),
          _Option(
            title: 'Same',
            subtitle: 'About the same as before',
            face: _Face.same,
            onTap: () => onAnswer(CheckInChoice.same),
          ),
          const SizedBox(height: 12),
          _Option(
            title: 'Worse',
            subtitle: 'Still stressed? We’ll show you support.',
            face: _Face.worse,
            onTap: () => onAnswer(CheckInChoice.worse),
          ),
          const SizedBox(height: 18),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: SecondaryButton(
              label: 'Skip for now',
              neutral: true,
              onPressed: () => onAnswer(CheckInChoice.skipped),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Skips and shorter pauses are saved separately.',
            textAlign: TextAlign.center,
            style: OndaText.micro.copyWith(color: OndaColors.textMuted),
          ),
          const Expanded(
            child: Center(child: Mascot(height: 104)),
          ),
        ],
      ),
    );
  }
}

enum _Face {
  better(Color(0xFFE9F8F2), Color(0xFFD2F0E4), Color(0xFFBDEBD9),
      Color(0xFF17A67A)),
  same(Color(0xFFEAF4FC), Color(0xFFD7E9F8), Color(0xFFCFE4F7),
      Color(0xFF243753)),
  worse(Color(0xFFFDEFF2), Color(0xFFF8DCE2), Color(0xFFF7C6CF),
      Color(0xFFC2384C));

  const _Face(this.card, this.border, this.circle, this.ink);
  final Color card;
  final Color border;
  final Color circle;
  final Color ink;
}

class _Option extends StatelessWidget {
  const _Option({
    required this.title,
    required this.subtitle,
    required this.face,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final _Face face;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: MergeSemantics(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 14, 16, 14),
            decoration: BoxDecoration(
              color: face.card,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: face.border),
            ),
            child: Row(
              children: [
                ExcludeSemantics(
                  child: CustomPaint(
                    size: const Size(64, 64),
                    painter: _FacePainter(face),
                  ),
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: OndaText.title.copyWith(
                          fontSize: 20,
                          color: OndaColors.navy,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: OndaText.bodySmall.copyWith(
                          color: OndaColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                const OndaIcon(
                  OndaIcons.chevronRight,
                  size: 20,
                  color: OndaColors.chevron,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Smiley / neutral / frown faces from the check-in reference (ref 18).
class _FacePainter extends CustomPainter {
  const _FacePainter(this.face);
  final _Face face;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final c = Offset(w / 2, w / 2);
    canvas.drawCircle(c, w / 2, Paint()..color = face.circle);
    final ink = Paint()
      ..color = face.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.07
      ..strokeCap = StrokeCap.round;
    final dot = Paint()..color = face.ink;
    switch (face) {
      case _Face.better:
        // ^ ^ eyes and a wide smile.
        for (final x in [0.33, 0.67]) {
          canvas.drawArc(
            Rect.fromCenter(
              center: Offset(w * x, w * 0.42),
              width: w * 0.18,
              height: w * 0.16,
            ),
            3.4,
            2.6,
            false,
            ink,
          );
        }
        canvas.drawArc(
          Rect.fromCenter(
            center: Offset(w * 0.5, w * 0.55),
            width: w * 0.44,
            height: w * 0.34,
          ),
          0.35,
          2.45,
          false,
          ink,
        );
      case _Face.same:
        canvas.drawCircle(Offset(w * 0.36, w * 0.42), w * 0.055, dot);
        canvas.drawCircle(Offset(w * 0.64, w * 0.42), w * 0.055, dot);
        canvas.drawLine(
          Offset(w * 0.36, w * 0.66),
          Offset(w * 0.64, w * 0.66),
          ink,
        );
      case _Face.worse:
        canvas.drawCircle(Offset(w * 0.36, w * 0.42), w * 0.055, dot);
        canvas.drawCircle(Offset(w * 0.64, w * 0.42), w * 0.055, dot);
        canvas.drawArc(
          Rect.fromCenter(
            center: Offset(w * 0.5, w * 0.78),
            width: w * 0.38,
            height: w * 0.3,
          ),
          3.6,
          2.2,
          false,
          ink,
        );
    }
  }

  @override
  bool shouldRepaint(_FacePainter old) => old.face != face;
}
