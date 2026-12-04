import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/tokens.dart';
import '../../../core/theme/typography.dart';
import '../../../core/widgets/widgets.dart';
import 'view_models.dart';

/// Sync log (`/device/log`) — §10.14, ref 90 restyled to the v2 tokens.
/// Demo view only; participants never see this screen.
class SyncLogScreen extends StatelessWidget {
  const SyncLogScreen({
    super.key,
    required this.vm,
    required this.onBack,
    required this.onReplayOutbox,
  });

  final SyncLogViewModel vm;
  final VoidCallback onBack;

  /// "Replay outbox" — re-POSTs the last 10 sent events (§6.7).
  final VoidCallback onReplayOutbox;

  static const maxLines = 200;

  @override
  Widget build(BuildContext context) {
    final lines = vm.lines.length > maxLines
        ? vm.lines.sublist(vm.lines.length - maxLines)
        : vm.lines;
    return OndaPage(
      top: 24,
      scrollable: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              BackButton44(onPressed: onBack),
              const SizedBox(width: 8),
              Expanded(
                child: Semantics(
                  header: true,
                  child: const Text(
                    'Sync log',
                    style: TextStyle(
                      fontFamily: OndaText.family,
                      fontSize: 22,
                      height: 28 / 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              const OndaChip(label: 'Demo view', variant: ChipVariant.info),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _StatusTile(
                  label: 'Wearable',
                  value: vm.wearableConnected ? 'Connected' : 'Out of range',
                  color: vm.wearableConnected
                      ? OndaColors.success
                      : OndaColors.warning,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatusTile(
                  label: 'Last saved',
                  value: vm.lastSavedSeq == null
                      ? '—'
                      : 'Event #${vm.lastSavedSeq}',
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _StatusTile(
                  label: 'Outbox',
                  value: '${vm.outboxWaiting} waiting',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatusTile(
                  label: 'Server',
                  value: vm.serverOnline ? 'Online' : 'Offline',
                  color: vm.serverOnline
                      ? OndaColors.success
                      : OndaColors.warning,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(child: _LogPanel(lines: lines)),
          const SizedBox(height: 16),
          SecondaryButton(
            label: 'Replay outbox',
            loading: vm.replaying,
            loadingLabel: 'Replaying…',
            onPressed: onReplayOutbox,
          ),
          const SizedBox(height: 16),
          Text(
            'Demo view for the preview. Participants never see this screen.',
            textAlign: TextAlign.center,
            style: OndaText.micro.copyWith(color: OndaColors.textMuted),
          ),
        ],
      ),
    );
  }
}

class _StatusTile extends StatelessWidget {
  const _StatusTile({
    required this.label,
    required this.value,
    this.color = OndaColors.navy,
  });
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: OndaColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: OndaColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: OndaText.micro.copyWith(
                color: OndaColors.textMuted,
                height: 16 / 12,
              ),
            ),
            Text(
              value,
              style: TextStyle(
                fontFamily: OndaText.family,
                fontSize: 16,
                height: 22 / 16,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Dark mono log, newest at the bottom. A reversed list keeps the view
/// pinned to the newest line as lines arrive (auto-scroll) unless the user
/// has scrolled up.
class _LogPanel extends StatelessWidget {
  const _LogPanel({required this.lines});
  final List<SyncLogLine> lines;

  static final _time = DateFormat('HH:mm:ss');

  static Color _colorFor(SyncLogDir d) => switch (d) {
    SyncLogDir.sent => OndaColors.logSent,
    SyncLogDir.received => OndaColors.logReceived,
    SyncLogDir.ok => OndaColors.logOk,
    SyncLogDir.warning => OndaColors.logWarning,
    // Info lines ("local store ready") are plain: no coloured head.
    SyncLogDir.info => OndaColors.logReceived,
  };

  /// Splits "→ TIME_SET 14:31:58" into ("→ TIME_SET", " 14:31:58") so the
  /// arrow + message type can be coloured by direction.
  static (String, String) _split(String text) {
    final parts = text.split(' ');
    final symbolFirst =
        parts.length >= 2 &&
        parts[0].runes.length == 1 &&
        !RegExp(r'[A-Za-z0-9]').hasMatch(parts[0]);
    final headCount = symbolFirst ? 2 : 1;
    final head = parts.take(headCount).join(' ');
    final rest = parts.length > headCount
        ? ' ${parts.skip(headCount).join(' ')}'
        : '';
    return (head, rest);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: OndaColors.logBg,
        borderRadius: BorderRadius.circular(16),
      ),
      clipBehavior: Clip.antiAlias,
      child: lines.isEmpty
          ? Center(
              child: Text(
                'No messages yet.',
                style: OndaText.log.copyWith(color: OndaColors.logTime),
              ),
            )
          : ListView.builder(
              reverse: true,
              padding: const EdgeInsets.all(16),
              itemCount: lines.length,
              itemBuilder: (context, i) {
                final line = lines[lines.length - 1 - i];
                final (head, rest) = _split(line.text);
                final time = _time.format(
                  DateTime.fromMillisecondsSinceEpoch(line.atMs),
                );
                return Text.rich(
                  TextSpan(
                    style: OndaText.log.copyWith(color: OndaColors.logReceived),
                    children: [
                      TextSpan(
                        text: '$time  ',
                        style: const TextStyle(color: OndaColors.logTime),
                      ),
                      TextSpan(
                        text: head,
                        style: TextStyle(color: _colorFor(line.dir)),
                      ),
                      TextSpan(text: rest),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
