import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/onboarding/domain/invite.dart';
import '../../features/onboarding/presentation/invite_screen.dart';
import '../../features/onboarding/presentation/privacy_intro_screen.dart';
import '../../features/onboarding/presentation/ready_screen.dart';
import '../../features/privacy/domain/consent.dart';
import '../app_scope.dart';

/// `/invite`: redeem → token stored → `/privacy-intro` (§10.2).
class InvitePage extends StatefulWidget {
  const InvitePage({super.key});
  @override
  State<InvitePage> createState() => _InvitePageState();
}

class _InvitePageState extends State<InvitePage> {
  bool _submitting = false;
  String? _error;

  Future<void> _submit(String code) async {
    final scope = AppScope.of(context);
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await scope.services.onboarding.redeem(code);
      await scope.gate.refresh();
      if (mounted) context.go('/privacy-intro');
    } on InviteException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) => InviteScreen(
    onBack: () => context.go('/welcome'),
    onSubmit: _submit,
    submitting: _submitting,
    error: _error,
    onChanged: (_) {
      if (_error != null) setState(() => _error = null);
    },
  );
}

/// `/privacy-intro`: Continue records the app-use consent (queued as
/// `POST /me/consents {purpose:"app"}`) → `/pair` (§10.3).
class PrivacyIntroPage extends StatefulWidget {
  const PrivacyIntroPage({super.key});
  @override
  State<PrivacyIntroPage> createState() => _PrivacyIntroPageState();
}

class _PrivacyIntroPageState extends State<PrivacyIntroPage> {
  bool _submitting = false;

  Future<void> _continue() async {
    setState(() => _submitting = true);
    await AppScope.servicesOf(context).privacy
        .setConsent(ConsentPurpose.app, true);
    if (mounted) context.go('/pair');
  }

  @override
  Widget build(BuildContext context) => PrivacyIntroScreen(
    onBack: () => context.go('/invite'),
    onOpenPrivacy: () => context.push('/privacy'),
    onContinue: _continue,
    onReviewDetails: () => context.push('/privacy'),
    submitting: _submitting,
  );
}

/// `/ready`: Go to Home, or "Try a demo moment" → one simulated event → 38.
class ReadyPage extends StatefulWidget {
  const ReadyPage({super.key});
  @override
  State<ReadyPage> createState() => _ReadyPageState();
}

class _ReadyPageState extends State<ReadyPage> {
  bool _busy = false;

  Future<void> _demo() async {
    setState(() => _busy = true);
    final id = await AppScope.servicesOf(context).device.triggerDemoMoment();
    if (!mounted) return;
    setState(() => _busy = false);
    if (id != null) context.go('/moment/$id');
  }

  @override
  Widget build(BuildContext context) => ReadyScreen(
    onGoHome: () => context.go('/home'),
    onTryDemo: _demo,
    demoLoading: _busy,
  );
}
