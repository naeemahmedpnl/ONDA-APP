import 'package:flutter/material.dart';

import '../../../core/theme/tokens.dart';
import '../../../core/theme/typography.dart';
import '../../../core/widgets/widgets.dart';
import 'view_models.dart';

/// 6 Meet your ONDA+ (`/pair`) — §10.4, ref 06.
class PairScreen extends StatelessWidget {
  const PairScreen({
    super.key,
    required this.status,
    required this.onBack,
    required this.onSkipToDemo,
    required this.onConnect,
    this.onCheckPhone,
    this.foundDeviceName = 'ONDA+ wearable (virtual)',
    this.foundDeviceId = 'VW-01',
  });

  final PairStatus status;
  final VoidCallback onBack;

  /// "Skip to demo" → SimTransport demo, then `/ready`.
  final VoidCallback onSkipToDemo;

  /// "Connect ONDA+" / "Try again" → scan → pair → `/connect`.
  final VoidCallback onConnect;

  /// Footer "Check your phone" link (optional; shows the help sheet if null).
  final VoidCallback? onCheckPhone;
  final String foundDeviceName;
  final String foundDeviceId;

  @override
  Widget build(BuildContext context) {
    final busy =
        status == PairStatus.scanning || status == PairStatus.connecting;
    final subtitle = switch (status) {
      PairStatus.scanning => 'Looking for your ONDA+…',
      PairStatus.found ||
      PairStatus.connecting => 'Found $foundDeviceName · $foundDeviceId',
      _ => 'Keep your ONDA+ close to your phone.',
    };
    final found = status == PairStatus.found || status == PairStatus.connecting;

    return OndaPage(
      top: 8,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              OndaHeader(
                onBack: onBack,
                logoWidth: 150,
                trailing: OndaTextButton(
                  label: 'Skip to demo',
                  onPressed: busy ? null : onSkipToDemo,
                  expand: false,
                  fontSize: 15,
                  color: OndaColors.sky,
                ),
              ),
              const SizedBox(height: 10),
              const Center(child: MetaLabel('Step 2 of 3')),
              const SizedBox(height: 6),
              const OndaTitle(
                'Meet your ONDA+.',
                subtitle: 'Let’s connect your wearable.',
                style: TextStyle(
                  fontFamily: OndaText.family,
                  fontSize: 36,
                  height: 1.15,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1.2,
                ),
              ),
              const SizedBox(height: 4),
              const Center(
                child: PulseRings(
                  size: 270,
                  child: WearableIllustration(width: 190),
                ),
              ),
              Center(child: _BluetoothBadge()),
              const SizedBox(height: 10),
              MergeSemantics(
                child: Column(
                  children: [
                    const Text(
                      'Turn on Bluetooth',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: OndaText.family,
                        fontSize: 19,
                        height: 1.3,
                        fontWeight: FontWeight.w700,
                        color: OndaColors.navy,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        subtitle,
                        textAlign: TextAlign.center,
                        style: OndaText.bodySmall.copyWith(
                          color: OndaColors.textMuted,
                        ),
                      ),
                    ),
                    if (found) ...[
                      const SizedBox(height: 8),
                      const OndaChip(
                        label: 'Found',
                        variant: ChipVariant.success,
                        dot: true,
                      ),
                    ],
                  ],
                ),
              ),
              if (status == PairStatus.failed) ...[
                const SizedBox(height: 12),
                const WarningBanner(
                  text: 'Couldn’t connect. Check the virtual wearable is running and in range.',
                ),
              ],
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(top: 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PrimaryButton(
                  label: status == PairStatus.failed
                      ? 'Try again'
                      : 'Connect ONDA+',
                  loading: busy,
                  loadingLabel: status == PairStatus.scanning
                      ? 'Looking…'
                      : 'Connecting…',
                  onPressed: onConnect,
                ),
                const SizedBox(height: 12),
                SecondaryButton(
                  label: 'Need help?',
                  onPressed: () => showPairHelpSheet(context),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.only(top: 12),
                  decoration: const BoxDecoration(
                    border: Border(
                      top: BorderSide(color: OndaColors.footerDivider),
                    ),
                  ),
                  child: Row(
                    children: [
                      const SizedBox(width: 8),
                      const OndaIcon(
                        OndaIcons.phone,
                        size: 24,
                        color: OndaColors.navy,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'iOS 16+ and Android 9+.',
                              style: OndaText.caption.copyWith(
                                color: OndaColors.textMuted,
                              ),
                            ),
                            Semantics(
                              link: true,
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap:
                                    onCheckPhone ??
                                    () => showPairHelpSheet(context),
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    minHeight: 28,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        'Check your phone',
                                        style: OndaText.caption.copyWith(
                                          color: OndaColors.primary,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      const Icon(
                                        Icons.chevron_right_rounded,
                                        size: 18,
                                        color: OndaColors.textMuted,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Bluetooth icon in a soft double halo (ref 06).
class _BluetoothBadge extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    width: 76,
    height: 76,
    alignment: Alignment.center,
    decoration: const BoxDecoration(
      shape: BoxShape.circle,
      color: Color(0x80E3F4FB),
    ),
    child: Container(
      width: 54,
      height: 54,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: Color(0xFFEFF8FD),
        boxShadow: [BoxShadow(color: Color(0x1A1C9BD0), blurRadius: 12)],
      ),
      child: const OndaIcon(
        OndaIcons.bluetooth,
        size: 30,
        color: Color(0xFF1C7FD6),
      ),
    ),
  );
}

/// "Need help?" bottom sheet with the 3 setup tips (§10.4). Tip copy is
/// an assumption — see docs/OPEN_QUESTIONS.md.
Future<void> showPairHelpSheet(BuildContext context) {
  const tips = [
    (
      OndaIcons.bluetooth,
      'Turn on Bluetooth',
      'Keep your ONDA+ close to your phone.',
    ),
    (
      OndaIcons.device,
      'Check the virtual wearable',
      'Make sure it’s running on this Mac and set to In range.',
    ),
    (
      OndaIcons.sync,
      'Try again',
      'Press Connect ONDA+ again. Pairing takes a few seconds.',
    ),
  ];
  return showOndaSheet<void>(
    context,
    builder: (ctx) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          header: true,
          child: const Text('Setting up your ONDA+', style: OndaText.h2),
        ),
        const SizedBox(height: 16),
        for (final t in tips) ...[
          MergeSemantics(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconTile(
                  child: OndaIcon(t.$1, size: 18, color: OndaColors.primary),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(t.$2, style: OndaText.rowTitle),
                      Text(
                        t.$3,
                        style: OndaText.caption.copyWith(
                          color: OndaColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],
        const SizedBox(height: 8),
        PrimaryButton(
          label: 'Got it',
          onPressed: () => Navigator.of(ctx).pop(),
        ),
      ],
    ),
  );
}
