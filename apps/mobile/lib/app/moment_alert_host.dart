import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/di/services.dart';
import '../core/theme/tokens.dart';
import '../core/theme/typography.dart';
import '../core/widgets/widgets.dart';
import '../features/moments/domain/moment.dart';

/// Delivers moments while the app is open (§6.8):
///  * on Home the banner comes from the DB snapshot, so nothing extra here;
///  * on other screens a top card "A moment was noticed · Open" slides in;
///  * notification taps (app in background) open `/moment/:eventId`.
/// Breathing and screen 38 itself are never interrupted.
class MomentAlertHost extends StatefulWidget {
  const MomentAlertHost({
    super.key,
    required this.services,
    required this.router,
    required this.child,
  });
  final AppServices services;
  final GoRouter router;
  final Widget child;

  @override
  State<MomentAlertHost> createState() => _MomentAlertHostState();
}

class _MomentAlertHostState extends State<MomentAlertHost> {
  final _subs = <StreamSubscription<Object?>>[];
  MomentNoticed? _shown;
  Timer? _hide;

  static const _quiet = [
    '/home',
    '/moment/',
    '/pause/session',
    '/welcome',
    '/invite',
    '/privacy-intro',
    '/pair',
    '/connect',
  ];

  String get _path =>
      widget.router.routerDelegate.currentConfiguration.uri.path;

  @override
  void initState() {
    super.initState();
    widget.router.routerDelegate.addListener(_onRouteChanged);
    _subs
      ..add(widget.services.alerts.foregroundMoments.listen(_onMoment))
      ..add(
        widget.services.alerts.notificationTaps.listen(
          (id) => widget.router.go('/moment/$id'),
        ),
      );
  }

  bool get _onQuietRoute {
    final path = _path;
    return _quiet.any((q) => q.endsWith('/') ? path.startsWith(q) : path == q);
  }

  /// Navigating to Home (banner), 38 or breathing removes the card.
  void _onRouteChanged() {
    if (_shown != null && _onQuietRoute) {
      _hide?.cancel();
      setState(() => _shown = null);
    }
  }

  void _onMoment(MomentNoticed m) {
    if (_onQuietRoute) return;
    _hide?.cancel();
    setState(() => _shown = m);
    _hide = Timer(const Duration(seconds: 10), () {
      if (mounted) setState(() => _shown = null);
    });
  }

  void _open() {
    final m = _shown;
    _hide?.cancel();
    setState(() => _shown = null);
    if (m != null) widget.router.push('/moment/${m.eventId}');
  }

  @override
  void dispose() {
    widget.router.routerDelegate.removeListener(_onRouteChanged);
    _hide?.cancel();
    for (final s in _subs) {
      unawaited(s.cancel());
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return Stack(
      children: [
        widget.child,
        AnimatedPositioned(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 250),
          curve: Curves.easeOut,
          left: 16,
          right: 16,
          top: _shown == null ? -160 : top + 8,
          child: _shown == null
              ? const SizedBox.shrink()
              : _Card(
                  onOpen: _open,
                  onDismiss: () => setState(() => _shown = null),
                ),
        ),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.onOpen, required this.onDismiss});
  final VoidCallback onOpen;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      container: true,
      child: Material(
        color: OndaColors.deepBlue,
        borderRadius: BorderRadius.circular(18),
        child: GestureDetector(
          onVerticalDragEnd: (_) => onDismiss(),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                const RingDot(size: 32, stroke: 4, color: OndaColors.sky),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'A moment was noticed',
                    style: TextStyle(
                      fontFamily: OndaText.family,
                      fontSize: 15,
                      height: 21 / 15,
                      fontWeight: FontWeight.w700,
                      color: OndaColors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Semantics(
                  button: true,
                  label: 'Open moment',
                  excludeSemantics: true,
                  child: GestureDetector(
                    onTap: onOpen,
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      constraints: const BoxConstraints(
                        minHeight: 44,
                        minWidth: 64,
                      ),
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: OndaColors.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        'Open',
                        style: TextStyle(
                          fontFamily: OndaText.family,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: OndaColors.deepBlue,
                        ),
                      ),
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
