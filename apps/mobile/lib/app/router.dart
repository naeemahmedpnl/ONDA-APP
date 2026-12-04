import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/widgets/widgets.dart';
import '../features/onboarding/presentation/welcome_screen.dart';
import '../features/pause/presentation/pause_complete_screen.dart';
import '../features/pause/presentation/pause_intro_screen.dart';
import '../features/privacy/presentation/privacy_notice_screen.dart';
import 'app_scope.dart';
import 'pages/device_pages.dart';
import 'pages/moments_pages.dart';
import 'pages/onboarding_pages.dart';
import 'pages/pause_pages.dart';
import 'pages/privacy_pages.dart';

/// Every route in §6.11 plus the §10.17 sub-screens, wired to AppServices
/// through the page widgets in `pages/`.
///
/// | Route                     | Screen                              |
/// |---------------------------|-------------------------------------|
/// | /welcome                  | 2 Welcome                           |
/// | /invite                   | Invite code                         |
/// | /privacy-intro            | 4 Privacy first                     |
/// | /pair                     | 6 Meet your ONDA+                   |
/// | /connect                  | 7 Almost ready                      |
/// | /ready                    | 9 You're ready                      |
/// | /home            (tab 0)  | 10 Home                             |
/// | /pause           (tab 1)  | → /pause/intro                      |
/// | /pause/intro?moment=      | 14 Take a moment                    |
/// | /pause/session?moment=    | 15/16 Breathing                     |
/// | /pause/complete?session=&breaths=&secs= | 17 Pause complete     |
/// | /pause/check-in?session=&endedEarly=&minutes= | 18 (+ support)  |
/// | /device          (tab 2)  | Device connected / 13               |
/// | /device/sync              | 35 Sync your moments                |
/// | /device/log               | Sync log (demo view)                |
/// | /privacy         (tab 3)  | 33 Privacy and data                 |
/// | /privacy/history          | Retention and consent history       |
/// | /privacy/notice           | Privacy Notice placeholder          |
/// | /moment/:eventId          | 38 Something has changed            |
///
/// Guard: without a token only `/welcome` and `/invite` are reachable.
GoRouter buildRouter({
  required AuthGate gate,
  String initialLocation = '/welcome',
}) {
  final rootKey = GlobalKey<NavigatorState>(debugLabel: 'root');

  void backOr(BuildContext c, String fallback) =>
      c.canPop() ? c.pop() : c.go(fallback);

  int intQ(GoRouterState s, String k, int fallback) =>
      int.tryParse(s.uri.queryParameters[k] ?? '') ?? fallback;

  return GoRouter(
    navigatorKey: rootKey,
    initialLocation: initialLocation,
    refreshListenable: gate,
    redirect: (context, state) {
      const open = {'/welcome', '/invite'};
      if (!gate.hasAccount && !open.contains(state.uri.path)) return '/welcome';
      return null;
    },
    routes: [
      // ── Onboarding ────────────────────────────────────────────────────
      GoRoute(
        path: '/welcome',
        builder: (c, s) => WelcomeScreen(
          onGetStarted: () => c.go('/invite'),
          onHaveAccount: () => c.go('/invite'),
        ),
      ),
      GoRoute(path: '/invite', builder: (c, s) => const InvitePage()),
      GoRoute(
        path: '/privacy-intro',
        builder: (c, s) => const PrivacyIntroPage(),
      ),
      GoRoute(path: '/pair', builder: (c, s) => const PairPage()),
      GoRoute(path: '/connect', builder: (c, s) => const ConnectPage()),
      GoRoute(path: '/ready', builder: (c, s) => const ReadyPage()),

      // ── Moment + pause flow (full screen, above the tabs) ─────────────
      GoRoute(
        path: '/moment/:eventId',
        builder: (c, s) => MomentPage(eventId: s.pathParameters['eventId']!),
      ),
      GoRoute(
        path: '/pause/intro',
        builder: (c, s) {
          final moment = s.uri.queryParameters['moment'];
          return PauseIntroScreen(
            momentEventId: moment,
            onBack: () => backOr(c, '/home'),
            onBegin: () => c.go(
              moment == null
                  ? '/pause/session'
                  : '/pause/session?moment=$moment',
            ),
            onNotNow: () => c.go('/home'),
          );
        },
      ),
      GoRoute(
        path: '/pause/session',
        builder: (c, s) =>
            BreathingPage(momentEventId: s.uri.queryParameters['moment']),
      ),
      GoRoute(
        path: '/pause/complete',
        builder: (c, s) {
          final secs = intQ(s, 'secs', 120);
          final session = s.uri.queryParameters['session'];
          return PauseCompleteScreen(
            paused: Duration(seconds: secs),
            breaths: intQ(s, 'breaths', 12),
            onContinue: () => c.go(
              '/pause/check-in?minutes=${(secs / 60).ceil().clamp(1, 99)}${session == null ? '' : '&session=$session'}',
            ),
            onTakeAnother: () => c.go('/pause/intro'),
          );
        },
      ),
      GoRoute(
        path: '/pause/check-in',
        builder: (c, s) => CheckInPage(
          sessionId: s.uri.queryParameters['session'],
          endedEarly: s.uri.queryParameters['endedEarly'] == 'true',
          minutes: intQ(s, 'minutes', 2),
        ),
      ),

      // ── Tabs ──────────────────────────────────────────────────────────
      StatefulShellRoute.indexedStack(
        builder: (c, s, shell) => _TabShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/home', builder: (c, s) => const HomePage()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              // The Pause tab opens the full-screen intro (refs show no tab bar).
              GoRoute(path: '/pause', redirect: (c, s) => '/pause/intro'),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/device',
                builder: (c, s) => const DevicePage(),
                routes: [
                  GoRoute(
                    path: 'sync',
                    parentNavigatorKey: rootKey,
                    builder: (c, s) => const SyncDetailsPage(),
                  ),
                  GoRoute(
                    path: 'log',
                    parentNavigatorKey: rootKey,
                    builder: (c, s) => const SyncLogPage(),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/privacy',
                builder: (c, s) => const PrivacyPage(),
                routes: [
                  GoRoute(
                    path: 'history',
                    parentNavigatorKey: rootKey,
                    builder: (c, s) => const ConsentHistoryPage(),
                  ),
                  GoRoute(
                    path: 'notice',
                    parentNavigatorKey: rootKey,
                    builder: (c, s) => PrivacyNoticeScreen(
                      onBack: () => backOr(c, '/privacy'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
}

/// Scaffold for the four tabs: the active branch above [OndaTabBar].
class _TabShell extends StatelessWidget {
  const _TabShell({required this.shell});
  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: shell,
      bottomNavigationBar: OndaTabBar(
        current: OndaTab.values[shell.currentIndex],
        onSelect: (tab) {
          if (tab == OndaTab.pause) {
            context.push('/pause/intro');
            return;
          }
          final i = tab.index;
          shell.goBranch(i, initialLocation: i == shell.currentIndex);
        },
      ),
    );
  }
}
