import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/theme/typography.dart';
import '../../features/privacy/domain/consent.dart' as domain;
import '../../features/privacy/presentation/consent_history_screen.dart';
import '../../features/privacy/presentation/privacy_screen.dart';
import '../../features/privacy/presentation/view_models.dart';
import '../app_scope.dart';

/// `/privacy` (33): research consent, export, delete.
class PrivacyPage extends StatefulWidget {
  const PrivacyPage({super.key});
  @override
  State<PrivacyPage> createState() => _PrivacyPageState();
}

class _PrivacyPageState extends State<PrivacyPage> {
  Stream<bool>? _research;
  bool _downloading = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _research ??= AppScope.servicesOf(context).privacy
        .watchConsent(domain.ConsentPurpose.research);
  }

  void _toast(String text) => ScaffoldMessenger.maybeOf(context)?.showSnackBar(
    SnackBar(
      content: Text(text, style: const TextStyle(fontFamily: OndaText.family)),
    ),
  );

  Future<void> _download() async {
    setState(() => _downloading = true);
    try {
      final file = await AppScope.servicesOf(context).privacy.exportToFile();
      if (!mounted) return;
      final box = context.findRenderObject() as RenderBox?;
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'application/json')],
          sharePositionOrigin: box == null
              ? null
              : box.localToGlobal(Offset.zero) & box.size,
        ),
      );
    } on Object {
      _toast(
        'Couldn’t download your data. Check your connection and try again.',
      );
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  Future<void> _delete() async {
    final scope = AppScope.of(context);
    try {
      await scope.services.deleteAccount();
      await scope.gate.refresh();
      if (mounted) context.go('/welcome');
    } on Object {
      _toast(
        'Couldn’t delete your account. Check your connection and try again.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final privacy = AppScope.servicesOf(context).privacy;
    return StreamBuilder<bool>(
      stream: _research,
      builder: (context, snap) => PrivacyScreen(
        researchConsent: snap.data ?? false,
        onResearchChanged: (v) =>
            unawaited(privacy.setConsent(domain.ConsentPurpose.research, v)),
        onDownload: _download,
        onDeleteConfirmed: _delete,
        onOpenHistory: () => context.push('/privacy/history'),
        onOpenNotice: () => context.push('/privacy/notice'),
        downloading: _downloading,
      ),
    );
  }
}

/// `/privacy/history`: append-only consent history.
class ConsentHistoryPage extends StatefulWidget {
  const ConsentHistoryPage({super.key});
  @override
  State<ConsentHistoryPage> createState() => _ConsentHistoryPageState();
}

class _ConsentHistoryPageState extends State<ConsentHistoryPage> {
  Stream<List<domain.ConsentRecord>>? _history;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _history ??= AppScope.servicesOf(context).privacy.watchConsentHistory();
  }

  @override
  Widget build(BuildContext context) =>
      StreamBuilder<List<domain.ConsentRecord>>(
        stream: _history,
        builder: (context, snap) => ConsentHistoryScreen(
          records: [
            for (final r in snap.data ?? const <domain.ConsentRecord>[])
              ConsentRecord(
                purpose: r.purpose.name,
                granted: r.granted,
                version: r.version,
                at: r.at,
              ),
          ],
          onBack: () =>
              context.canPop() ? context.pop() : context.go('/privacy'),
        ),
      );
}
