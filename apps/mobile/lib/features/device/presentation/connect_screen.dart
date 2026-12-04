import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/theme/tokens.dart';
import '../../../core/theme/typography.dart';
import '../../../core/widgets/widgets.dart';
import 'view_models.dart';

/// 7 Almost ready (`/connect`) — §10.5, ref 07.
///
/// The signal check is simulated in the demo: a spinner for
/// [signalCheckDelay], then "Good contact" + check. Pass [signalGood] to
/// drive it from real state instead.
class ConnectScreen extends StatefulWidget {
  const ConnectScreen({
    super.key,
    required this.battery,
    required this.onBack,
    required this.onContinue,
    required this.onNeedHelp,
    this.initialWrist = Wrist.left,
    this.onWristChanged,
    this.signalGood,
    this.signalCheckDelay = const Duration(seconds: 2),
  });

  /// From STATUS, 0–100.
  final int battery;
  final VoidCallback onBack;

  /// Continue → `/ready`.
  final VoidCallback onContinue;

  /// "Need help with my device?".
  final VoidCallback onNeedHelp;
  final Wrist initialWrist;
  final ValueChanged<Wrist>? onWristChanged;

  /// When non-null, overrides the simulated signal check.
  final bool? signalGood;
  final Duration signalCheckDelay;

  @override
  State<ConnectScreen> createState() => _ConnectScreenState();
}

class _ConnectScreenState extends State<ConnectScreen> {
  late Wrist _wrist = widget.initialWrist;
  bool _simulatedGood = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (widget.signalGood == null) {
      _timer = Timer(widget.signalCheckDelay, () {
        if (mounted) setState(() => _simulatedGood = true);
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final good = widget.signalGood ?? _simulatedGood;
    void pick(Wrist w) {
      setState(() => _wrist = w);
      widget.onWristChanged?.call(w);
    }

    Widget row(Widget r) => OndaCard(padding: EdgeInsets.zero, child: r);
    return OndaPage(
      top: 4,
      bottom: 12,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OndaHeader(
            onBack: widget.onBack,
            logoWidth: 150,
            trailing: const MetaLabel('Step 3 of 3'),
          ),
          const SizedBox(height: 6),
          const OndaTitle(
            'Almost ready.',
            subtitle: 'Your ONDA+ is connected.',
            style: TextStyle(
              fontFamily: OndaText.family,
              fontSize: 32,
              height: 1.12,
              fontWeight: FontWeight.w800,
              letterSpacing: -1.2,
            ),
            gap: 6,
          ),
          SizedBox(
            height: 164,
            child: Stack(
              alignment: Alignment.center,
              children: [
                const PulseRings(
                  size: 176,
                  child: WearableIllustration(width: 140),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: _WristBadge(
                    letter: 'L',
                    label: 'Left\nwrist',
                    selected: _wrist == Wrist.left,
                    onTap: () => pick(Wrist.left),
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: _WristBadge(
                    letter: 'R',
                    label: 'Right\nwrist',
                    selected: _wrist == Wrist.right,
                    onTap: () => pick(Wrist.right),
                  ),
                ),
              ],
            ),
          ),
          const Center(
            child: Text(
              'Which wrist will you wear it on?',
              style: TextStyle(
                fontFamily: OndaText.family,
                fontSize: 13,
                height: 18 / 13,
                fontWeight: FontWeight.w600,
                color: OndaColors.textMuted,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 36),
            child: SegmentedControl<Wrist>(
              semanticLabel: 'Wrist',
              segments: const [
                (Wrist.left, 'Left wrist'),
                (Wrist.right, 'Right wrist'),
              ],
              value: _wrist,
              onChanged: pick,
            ),
          ),
          const SizedBox(height: 10),
          row(
            const ListRow(
              icon: OndaIcons.bluetooth,
              title: 'Connected',
              subtitle: 'Securely paired to your account',
              minHeight: 52,
              trailing: CheckCircle(size: 26),
            ),
          ),
          const SizedBox(height: 6),
          row(
            ListRow(
              icon: OndaIcons.battery,
              title: 'Battery',
              subtitle: 'About ${widget.battery}% left',
              minHeight: 52,
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  RowValue('${widget.battery}%', fontSize: 15),
                  const SizedBox(width: 8),
                  _BatteryGlyph(level: widget.battery),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          row(
            ListRow(
              icon: OndaIcons.pulse,
              title: 'Signal check',
              subtitle: good ? 'Good contact' : 'Checking skin contact…',
              minHeight: 52,
              trailing: good
                  ? const CheckCircle(size: 26)
                  : const OndaSpinner(size: 24),
            ),
          ),
          const SizedBox(height: 6),
          row(
            ListRow(
              icon: OndaIcons.device,
              title: 'Wear position',
              subtitle: _wrist.label,
              minHeight: 52,
              trailing: const CheckCircle(size: 26),
            ),
          ),
          const SizedBox(height: 8),
          const InfoBanner(text: 'Wear it snug, in contact with your skin.'),
          const Spacer(),
          const SizedBox(height: 10),
          PrimaryButton(label: 'Continue', onPressed: widget.onContinue),
          OndaTextButton(
            label: 'Need help with my device?  ›',
            onPressed: widget.onNeedHelp,
            fontSize: 15,
          ),
        ],
      ),
    );
  }
}

/// "L" / "R" circle with a caption either side of the wristband (ref 07).
class _WristBadge extends StatelessWidget {
  const _WristBadge({
    required this.letter,
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String letter;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: label.replaceAll('\n', ' '),
    excludeSemantics: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: selected ? OndaLook.tileFill : const Color(0xFFEFF2F6),
            ),
            child: Text(
              letter,
              style: TextStyle(
                fontFamily: OndaText.family,
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: selected ? OndaColors.primary : const Color(0xFF55627A),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            style: OndaText.micro.copyWith(
              color: OndaColors.textMuted,
              height: 1.2,
            ),
          ),
        ],
      ),
    ),
  );
}

/// Small battery outline with a green fill (ref 07).
class _BatteryGlyph extends StatelessWidget {
  const _BatteryGlyph({required this.level});
  final int level;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 30,
    height: 16,
    child: Row(
      children: [
        Container(
          width: 27,
          height: 16,
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: OndaColors.navy, width: 1.5),
          ),
          alignment: Alignment.centerLeft,
          child: FractionallySizedBox(
            widthFactor: (level.clamp(5, 100)) / 100,
            child: Container(
              decoration: BoxDecoration(
                color: level <= 20
                    ? OndaColors.warningDot
                    : OndaColors.successDot,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
        ),
        Container(
          width: 3,
          height: 6,
          decoration: const BoxDecoration(
            color: OndaColors.navy,
            borderRadius: BorderRadius.horizontal(right: Radius.circular(2)),
          ),
        ),
      ],
    ),
  );
}
