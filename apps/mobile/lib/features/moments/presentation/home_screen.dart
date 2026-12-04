import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/tokens.dart';
import '../../../core/theme/typography.dart';
import '../../../core/widgets/widgets.dart';
import 'view_models.dart';

/// 10 Home (`/home`) — §10.7, ref 10. Rendered inside the tab shell.
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.vm,
    required this.onOpenDevice,
    required this.onOpenMoment,
    required this.onTakeMoment,
  });

  final HomeViewModel vm;

  /// Device pill → `/device`.
  final VoidCallback onOpenDevice;

  /// Banner "Open" → `/moment/:id`.
  final ValueChanged<String> onOpenMoment;

  /// "Take a moment" → `/pause/intro`.
  final VoidCallback onTakeMoment;

  static final _date = DateFormat('EEEE, d MMMM');
  static final _time = DateFormat('HH:mm');

  @override
  Widget build(BuildContext context) {
    final items = vm.items.take(5).toList();
    return OndaPage(
      inTabShell: true,
      top: 8,
      bottom: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const BrandMark(width: 160),
              const SizedBox(width: 10),
              Flexible(
                child: _DevicePillButton(pill: vm.pill, onTap: onOpenDevice),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Center(
            child: RingHero(
              outer: 196,
              ring: 180,
              ringStroke: 12,
              showDot: true,
            ),
          ),
          if (vm.banner != null) ...[
            const SizedBox(height: 12),
            _MomentBanner(
              banner: vm.banner!,
              onOpen: () => onOpenMoment(vm.banner!.eventId),
            ),
          ],
          const SizedBox(height: 14),
          MistCard(
            radius: 22,
            padding: const EdgeInsets.fromLTRB(18, 16, 14, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: const Text(
                          'Your day',
                          style: TextStyle(
                            fontFamily: OndaText.family,
                            fontSize: 22,
                            height: 1.2,
                            fontWeight: FontWeight.w700,
                            color: OndaColors.navy,
                          ),
                        ),
                      ),
                    ),
                    Text(
                      _date.format(vm.date),
                      style: OndaText.caption.copyWith(
                        color: OndaColors.textMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: _Stat(
                          value: vm.momentsNoticed,
                          label: 'moments noticed',
                          icon: const IconTile(
                            size: 36,
                            child: OndaIcon(
                              OndaIcons.pulse,
                              size: 18,
                              color: OndaColors.primary,
                            ),
                          ),
                        ),
                      ),
                      Container(width: 1, color: OndaColors.borderStrong),
                      Expanded(
                        child: _Stat(
                          value: vm.pausesTaken,
                          label: 'pauses taken',
                          icon: const IconTile(
                            size: 36,
                            child: ButtonRing(
                              size: 20,
                              color: Color(0xFF6FD3F2),
                              glow: Color(0x336FD3F2),
                              dot: false,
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
          const SizedBox(height: 14),
          const SectionLabel('Today'),
          const SizedBox(height: 6),
          OndaCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: items.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Text(
                      'No moments yet today.',
                      style: OndaText.caption.copyWith(
                        color: OndaColors.textMuted,
                      ),
                    ),
                  )
                : Column(
                    children: [
                      for (var i = 0; i < items.length; i++)
                        _TodayRow(
                          item: items[i],
                          time: _time,
                          last: i == items.length - 1,
                        ),
                    ],
                  ),
          ),
          const SizedBox(height: 18),
          PrimaryButton(
            label: 'Take a moment',
            leading: const ButtonRing(size: 26),
            height: 60,
            onPressed: onTakeMoment,
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const ButtonRing(
                size: 16,
                color: Color(0xFF22B5E3),
                glow: Color(0x0022B5E3),
                dot: false,
              ),
              const SizedBox(width: 6),
              Text(
                '= take a moment.',
                style: OndaText.caption.copyWith(color: OndaColors.textMuted),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DevicePillButton extends StatelessWidget {
  const _DevicePillButton({required this.pill, required this.onTap});
  final DevicePill pill;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Device: ${pill.label}',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Align(
          alignment: Alignment.centerRight,
          child: Container(
            constraints: const BoxConstraints(minHeight: 52),
            padding: const EdgeInsets.fromLTRB(6, 4, 14, 4),
            decoration: BoxDecoration(
              color: const Color(0xF2FFFFFF),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: OndaColors.border),
              boxShadow: const [
                BoxShadow(
                  color: OndaLook.cardShadow,
                  blurRadius: 16,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    const WristbandImage(width: 38),
                    Positioned(
                      right: 0,
                      bottom: 2,
                      child: Container(
                        width: 9,
                        height: 9,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: OndaColors.white,
                            width: 1.5,
                          ),
                          color: pill.isOk
                              ? OndaColors.successDot
                              : OndaColors.warningDot,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    pill.label,
                    style: const TextStyle(
                      fontFamily: OndaText.family,
                      fontSize: 13,
                      height: 18 / 13,
                      fontWeight: FontWeight.w600,
                      color: OndaColors.navy,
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

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label, required this.icon});
  final int value;
  final String label;
  final Widget icon;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Row(
        children: [
          ExcludeSemantics(child: icon),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$value',
                  style: OndaText.stat.copyWith(fontSize: 26, height: 1.15),
                ),
                Text(
                  label,
                  softWrap: true,
                  style: OndaText.caption.copyWith(
                    fontSize: 13,
                    color: OndaColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _MomentBanner extends StatelessWidget {
  const _MomentBanner({required this.banner, required this.onOpen});
  final MomentBannerVm banner;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [OndaLook.oceanTop, OndaLook.oceanMid],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x331792DA),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          const GlowRing(size: 44, band: 6),
          const SizedBox(width: 12),
          Expanded(
            child: MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'A moment was noticed',
                    style: TextStyle(
                      fontFamily: OndaText.family,
                      fontSize: 15,
                      height: 21 / 15,
                      fontWeight: FontWeight.w700,
                      color: OndaColors.white,
                    ),
                  ),
                  Text(
                    minutesAgoLabel(banner.minutesAgo),
                    style: OndaText.caption.copyWith(
                      color: OndaColors.onDeepMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          Semantics(
            button: true,
            label: 'Open moment',
            excludeSemantics: true,
            child: GestureDetector(
              onTap: onOpen,
              behavior: HitTestBehavior.opaque,
              child: Container(
                constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
                alignment: Alignment.center,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 40),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: OndaColors.white,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text(
                    'Open',
                    style: TextStyle(
                      fontFamily: OndaText.family,
                      fontSize: 14,
                      height: 20 / 14,
                      fontWeight: FontWeight.w700,
                      color: OndaLook.onButtonWhite,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TodayRow extends StatelessWidget {
  const _TodayRow({required this.item, required this.time, required this.last});
  final TodayItem item;
  final DateFormat time;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final (label, chipLabel, variant) = switch (item.kind) {
      TodayItemKind.pause => (
        'Pause, ${item.pauseMinutes} min',
        switch (item.checkIn) {
          TodayCheckIn.better => 'Better',
          TodayCheckIn.same => 'Same',
          TodayCheckIn.worse => 'Worse',
          null => 'No check-in',
        },
        switch (item.checkIn) {
          TodayCheckIn.better => ChipVariant.success,
          TodayCheckIn.worse => ChipVariant.worse,
          _ => ChipVariant.neutral,
        },
      ),
      TodayItemKind.notNow => ('Not now', 'Skipped', ChipVariant.neutral),
      TodayItemKind.away => (
        'Noticed while away',
        'Saved',
        ChipVariant.neutral,
      ),
    };
    return MergeSemantics(
      child: Container(
        constraints: const BoxConstraints(minHeight: 52),
        decoration: BoxDecoration(
          border: last
              ? null
              : const Border(
                  bottom: BorderSide(color: OndaColors.footerDivider),
                ),
        ),
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 46),
              child: Text(
                time.format(item.at),
                style: const TextStyle(
                  fontFamily: OndaText.family,
                  fontSize: 13,
                  height: 18 / 13,
                  fontWeight: FontWeight.w600,
                  color: OndaColors.textMuted,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: OndaText.body.copyWith(fontSize: 15, height: 20 / 15),
              ),
            ),
            const SizedBox(width: 12),
            OndaChip(label: chipLabel, variant: variant),
          ],
        ),
      ),
    );
  }
}
