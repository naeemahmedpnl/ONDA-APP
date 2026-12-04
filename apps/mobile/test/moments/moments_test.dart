import 'dart:async';

import 'package:clock/clock.dart';
import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:onda_pilot/data/db/app_database.dart';
import 'package:onda_pilot/data/db/connection.dart';
import 'package:onda_pilot/features/moments/application/moment_alerts.dart';
import 'package:onda_pilot/features/moments/data/moments_repository.dart';
import 'package:onda_pilot/features/moments/data/notification_service.dart';
import 'package:onda_pilot/features/moments/domain/moment.dart';
import 'package:onda_pilot/features/moments/domain/today.dart';

import '../support/fake_notifier.dart';
import '../support/harness.dart';

EventRow event(
  String id,
  DateTime t, {
  String source = 'live',
  String handled = 'none',
  int seq = 1,
}) => EventRow(
  eventId: id,
  deviceId: 'VW-01',
  epoch: 1,
  seq: seq,
  kind: 'change_detected',
  deviceTimeMs: t.millisecondsSinceEpoch,
  correctedTimeMs: t.millisecondsSinceEpoch,
  receivedAtMs: t.millisecondsSinceEpoch,
  source: source,
  handled: handled,
);

SessionRow session(
  String id,
  DateTime start, {
  Duration length = const Duration(minutes: 2),
  int breaths = 12,
  String? moment,
}) => SessionRow(
  sessionId: id,
  momentEventId: moment,
  startedAtMs: start.millisecondsSinceEpoch,
  endedAtMs: start.add(length).millisecondsSinceEpoch,
  plannedBreaths: 12,
  completedBreaths: breaths,
  endedEarly: breaths < 12,
  patternInSec: 4,
  patternOutSec: 6,
);

CheckinRow checkin(String sessionId, String answer, DateTime at) => CheckinRow(
  checkinId: 'c-$sessionId',
  sessionId: sessionId,
  answer: answer,
  atMs: at.millisecondsSinceEpoch,
);

void main() {
  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);
  final now = DateTime(2026, 12, 1, 14, 30);

  group('Home snapshot (§10.7 labels, §6.8 counts)', () {
    test('labels, chips, newest first, max 5', () {
      final s = MomentsRepository.buildSnapshot(
        now: now,
        events: [
          event(
            'away',
            now.subtract(const Duration(hours: 3)),
            source: 'catchup',
          ),
          event(
            'skip',
            now.subtract(const Duration(hours: 2)),
            handled: 'skipped',
          ),
          event(
            'paused',
            now.subtract(const Duration(hours: 1)),
            handled: 'opened',
          ),
        ],
        sessions: [
          session(
            's1',
            now.subtract(const Duration(minutes: 59)),
            moment: 'paused',
          ),
          session('s2', now.subtract(const Duration(minutes: 30))),
          session('s3', now.subtract(const Duration(minutes: 20))),
          session(
            's4',
            now.subtract(const Duration(minutes: 10)),
            length: const Duration(seconds: 40),
            breaths: 4,
          ),
        ],
        checkins: [
          checkin('s1', 'better', now),
          checkin('s2', 'worse', now),
          checkin('s3', 'skipped', now),
        ],
      );
      expect(s.today.map((i) => '${i.label} · ${i.chip}'), [
        'Pause, 1 min · No check-in',
        'Pause, 2 min · No check-in',
        'Pause, 2 min · Worse',
        'Pause, 2 min · Better',
        'Not now · Skipped',
      ]);
      expect(s.today[2].tone, ChipTone.worse);
      expect(s.today[3].tone, ChipTone.success);
      expect(
        s.today.length,
        5,
        reason: 'max 5 ("Noticed while away" is the 6th)',
      );
    });

    test('"Noticed while away" + Saved, same chip as Same=info', () {
      final s = MomentsRepository.buildSnapshot(
        now: now,
        events: [
          event(
            'away',
            now.subtract(const Duration(hours: 3)),
            source: 'catchup',
          ),
        ],
        sessions: [session('s', now.subtract(const Duration(hours: 1)))],
        checkins: [checkin('s', 'same', now)],
      );
      expect(s.today.map((i) => (i.label, i.chip, i.tone)), [
        ('Pause, 2 min', 'Same', ChipTone.info),
        ('Noticed while away', 'Saved', ChipTone.neutral),
      ]);
    });

    test('counts: events today by corrected time; pauses with ≥ 1 breath', () {
      final yesterday = now.subtract(const Duration(days: 1));
      final s = MomentsRepository.buildSnapshot(
        now: now,
        events: [
          event('a', now.subtract(const Duration(hours: 1))),
          event('b', DateTime(2026, 12, 1, 0, 0, 1), source: 'catchup'),
          event('c', yesterday),
        ],
        sessions: [
          session('s1', now.subtract(const Duration(hours: 1))),
          session(
            's2',
            now.subtract(const Duration(minutes: 5)),
            breaths: 0,
            length: const Duration(seconds: 3),
          ),
          session('s3', yesterday),
        ],
        checkins: const [],
      );
      expect(s.counts, const HomeCounts(momentsNoticed: 2, pausesTaken: 1));
      expect(s.today.length, 4, reason: 'yesterday excluded');
    });

    test('current moment: unhandled live < 5 min; not listed under Today', () {
      final s = MomentsRepository.buildSnapshot(
        now: now,
        events: [
          event('fresh', now.subtract(const Duration(minutes: 2))),
          event('old', now.subtract(const Duration(minutes: 6))),
          event(
            'recentCatchup',
            now.subtract(const Duration(minutes: 1)),
            source: 'catchup',
          ),
          event(
            'demo',
            now.subtract(const Duration(minutes: 3)),
            source: 'demo',
          ),
        ],
        sessions: const [],
        checkins: const [],
      );
      expect(s.currentMoment?.eventId, 'fresh');
      expect(s.currentMoment!.minutesAgo(now), 2);
      expect(s.today.map((i) => i.refId), isNot(contains('fresh')));
    });

    test('a handled moment is no longer current; older than 5 min neither', () {
      expect(
        MomentsRepository.buildSnapshot(
          now: now,
          events: [
            event(
              'x',
              now.subtract(const Duration(minutes: 1)),
              handled: 'skipped',
            ),
          ],
          sessions: const [],
          checkins: const [],
        ).currentMoment,
        isNull,
      );
      expect(
        MomentsRepository.buildSnapshot(
          now: now,
          events: [
            event('x', now.subtract(const Duration(minutes: 5, seconds: 1))),
          ],
          sessions: const [],
          checkins: const [],
        ).currentMoment,
        isNull,
      );
    });
  });

  group('MomentsRepository on the DB', () {
    late AppDatabase db;
    late MomentsRepository repo;
    setUp(() {
      db = openMemoryDatabase();
      repo = MomentsRepository(db, tick: const Duration(milliseconds: 50));
    });
    tearDown(() => db.close());

    Future<void> insert(String id, DateTime t, {String source = 'live'}) =>
        db.eventsDao.insertWithOutbox(
          EventsCompanion.insert(
            eventId: id,
            deviceId: 'VW-01',
            epoch: 1,
            seq: 1,
            deviceTimeMs: t.millisecondsSinceEpoch,
            correctedTimeMs: t.millisecondsSinceEpoch,
            receivedAtMs: t.millisecondsSinceEpoch,
            source: Value(source),
          ),
          t.millisecondsSinceEpoch,
        );

    test('watchHome updates on insert and mark skipped', () async {
      final snaps = <HomeSnapshot>[];
      final sub = repo.watchHome().listen(snaps.add);
      final t = DateTime.now().subtract(const Duration(minutes: 1));
      await insert('m1', t);
      await until(
        () => snaps.isNotEmpty && snaps.last.currentMoment?.eventId == 'm1',
      );
      expect(snaps.last.counts.momentsNoticed, 1);
      await repo.markSkipped('m1');
      await until(() => snaps.last.currentMoment == null);
      expect(snaps.last.today.single.label, 'Not now');
      expect((await repo.getMoment('m1'))!.handled, 'skipped');
      await sub.cancel();
    });

    test('the banner ages out after 5 minutes (ticker)', () async {
      var fakeNow = DateTime.now();
      await insert('m1', fakeNow.subtract(const Duration(minutes: 4)));
      final current = <Moment?>[];
      final sub = withClock(
        Clock(() => fakeNow),
        () => repo.watchHome().listen((s) => current.add(s.currentMoment)),
      );
      await until(() => current.isNotEmpty && current.last != null);
      fakeNow = fakeNow.add(const Duration(minutes: 2));
      await until(() => current.last == null, reason: 'aged out');
      await sub.cancel();
    });

    test('markOpened', () async {
      await insert('m1', DateTime.now());
      await repo.markOpened('m1');
      expect((await repo.getMoment('m1'))!.handled, 'opened');
    });
  });

  group('MomentAlerts (§6.8 foreground banner vs background notification)', () {
    test(
      'foreground → in-app stream; background → silent notification',
      () async {
        final ctrl = StreamController<MomentNoticed>.broadcast();
        final notifier = FakeNotifier();
        final alerts = MomentAlerts(moments: ctrl.stream, notifier: notifier);
        final shownInApp = <String>[];
        final sub = alerts.foregroundMoments.listen(
          (m) => shownInApp.add(m.eventId),
        );

        ctrl.add(
          const MomentNoticed(
            eventId: 'a',
            deviceId: 'VW-01',
            seq: 1,
            correctedTimeMs: 0,
          ),
        );
        await Future<void>.delayed(Duration.zero);
        alerts.setForeground(false);
        ctrl.add(
          const MomentNoticed(
            eventId: 'b',
            deviceId: 'VW-01',
            seq: 2,
            correctedTimeMs: 0,
          ),
        );
        await Future<void>.delayed(Duration.zero);

        expect(shownInApp, ['a']);
        expect(notifier.shown, ['b']);
        await sub.cancel();
        await alerts.dispose();
        await ctrl.close();
      },
    );

    test('notification copy (§10.19)', () {
      expect(NotificationService.title, 'Your ONDA+ noticed a change');
      expect(NotificationService.body, 'Take a moment?');
    });
  });
}
