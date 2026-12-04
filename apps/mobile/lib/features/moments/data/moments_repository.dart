import 'dart:async';

import 'package:clock/clock.dart';

import '../../../data/db/app_database.dart';
import '../domain/moment.dart';
import '../domain/today.dart';

/// Everything the Home screen shows, recomputed on every DB change and every
/// [MomentsRepository.tick] (so "{n} min ago" and the 5-minute banner age out).
class HomeSnapshot {
  const HomeSnapshot({
    required this.today,
    required this.counts,
    required this.currentMoment,
    required this.now,
  });

  /// Newest first, max 5.
  final List<TodayItem> today;
  final HomeCounts counts;

  /// The unhandled live moment younger than 5 minutes (Home banner), if any.
  final Moment? currentMoment;
  final DateTime now;
}

/// Moments for the Home screen and screen 38 (CLAUDE.md §6.8, §10.7).
class MomentsRepository {
  MomentsRepository(
    this._db, {
    this.tick = const Duration(seconds: 30),
    this.momentWindow = const Duration(minutes: 5),
  });

  final AppDatabase _db;
  final Duration tick;
  final Duration momentWindow;

  static const maxTodayItems = 5;

  /// Combined Home data.
  Stream<HomeSnapshot> watchHome() {
    late StreamController<HomeSnapshot> ctrl;
    final subs = <StreamSubscription<Object?>>[];
    Timer? timer;
    List<EventRow>? events;
    List<SessionRow>? sessions;
    List<CheckinRow>? checkins;

    void recompute() {
      if (events == null || sessions == null || checkins == null) return;
      ctrl.add(
        buildSnapshot(
          events: events!,
          sessions: sessions!,
          checkins: checkins!,
          now: clock.now(),
          momentWindow: momentWindow,
        ),
      );
    }

    ctrl = StreamController<HomeSnapshot>(
      onListen: () {
        // Watch from the start of *yesterday* so a day rollover while the app
        // is open still has the data; filtering by local day happens in Dart.
        final now = clock.now();
        final from = DateTime(
          now.year,
          now.month,
          now.day - 1,
        ).millisecondsSinceEpoch;
        const to = 1 << 62;
        subs
          ..add(
            _db.eventsDao.watchCorrectedBetween(from, to).listen((v) {
              events = v;
              recompute();
            }),
          )
          ..add(
            _db.pauseDao.watchSessionsStartedBetween(from, to).listen((v) {
              sessions = v;
              recompute();
            }),
          )
          ..add(
            _db.pauseDao.watchCheckinsBetween(from, to).listen((v) {
              checkins = v;
              recompute();
            }),
          );
        timer = Timer.periodic(tick, (_) => recompute());
      },
      onCancel: () async {
        timer?.cancel();
        for (final s in subs) {
          await s.cancel();
        }
      },
    );
    return ctrl.stream;
  }

  /// Home "Today" list.
  Stream<List<TodayItem>> watchToday() => watchHome().map((s) => s.today);

  /// Home counts.
  Stream<HomeCounts> watchCounts() =>
      watchHome().map((s) => s.counts).distinct();

  /// The current unhandled moment (< 5 min), for the Home banner.
  Stream<Moment?> watchCurrentMoment() =>
      watchHome().map((s) => s.currentMoment).distinct();

  Future<Moment?> getMoment(String eventId) async {
    final r = await _db.eventsDao.byId(eventId);
    return r == null ? null : Moment.fromRow(r);
  }

  Stream<Moment?> watchMoment(String eventId) => _db.eventsDao
      .watchById(eventId)
      .map((r) => r == null ? null : Moment.fromRow(r));

  /// "Take a moment" on screen 38 / notification tap.
  Future<void> markOpened(String eventId) =>
      _db.eventsDao.setHandled(eventId, Handled.opened);

  /// "Not now" on screen 38.
  Future<void> markSkipped(String eventId) =>
      _db.eventsDao.setHandled(eventId, Handled.skipped);

  /// Pure mapping from rows to what Home shows (unit-tested).
  static HomeSnapshot buildSnapshot({
    required List<EventRow> events,
    required List<SessionRow> sessions,
    required List<CheckinRow> checkins,
    required DateTime now,
    Duration momentWindow = const Duration(minutes: 5),
  }) {
    final dayStart = DateTime(
      now.year,
      now.month,
      now.day,
    ).millisecondsSinceEpoch;
    final dayEnd = DateTime(
      now.year,
      now.month,
      now.day + 1,
    ).millisecondsSinceEpoch;
    bool today(int ms) => ms >= dayStart && ms < dayEnd;

    // Current moment: newest live event, unhandled, within the window.
    final windowStart =
        now.millisecondsSinceEpoch - momentWindow.inMilliseconds;
    EventRow? current;
    for (final e in events) {
      final live = e.source == EventSource.live || e.source == EventSource.demo;
      if (live &&
          e.handled == Handled.none &&
          e.correctedTimeMs >= windowStart) {
        if (current == null || e.correctedTimeMs > current.correctedTimeMs) {
          current = e;
        }
      }
    }

    final todaysEvents = events.where((e) => today(e.correctedTimeMs)).toList();
    final todaysSessions = sessions.where((s) => today(s.startedAtMs)).toList();
    final checkinBySession = <String, CheckinRow>{};
    for (final c in checkins) {
      final sid = c.sessionId;
      if (sid == null) continue;
      final prev = checkinBySession[sid];
      if (prev == null || c.atMs > prev.atMs) checkinBySession[sid] = c;
    }
    final momentsWithPause = {
      for (final s in sessions)
        if (s.momentEventId != null) s.momentEventId!,
    };

    final items = <TodayItem>[];
    for (final s in todaysSessions) {
      final minutes = ((s.endedAtMs - s.startedAtMs) / 60000).round().clamp(
        1,
        999,
      );
      final c = checkinBySession[s.sessionId];
      final (chip, tone) = switch (c?.answer) {
        'better' => ('Better', ChipTone.success),
        'same' => ('Same', ChipTone.info),
        'worse' => ('Worse', ChipTone.worse),
        _ => ('No check-in', ChipTone.neutral),
      };
      items.add(
        TodayItem(
          kind: TodayItemKind.pause,
          atMs: s.startedAtMs,
          label: 'Pause, $minutes min',
          chip: chip,
          tone: tone,
          refId: s.sessionId,
        ),
      );
    }
    for (final e in todaysEvents) {
      if (momentsWithPause.contains(e.eventId)) continue; // shown as its pause
      if (current != null && e.eventId == current.eventId) {
        continue; // in the banner
      }
      if (e.handled == Handled.skipped) {
        items.add(
          TodayItem(
            kind: TodayItemKind.skipped,
            atMs: e.correctedTimeMs,
            label: 'Not now',
            chip: 'Skipped',
            tone: ChipTone.neutral,
            refId: e.eventId,
          ),
        );
      } else {
        items.add(
          TodayItem(
            kind: TodayItemKind.away,
            atMs: e.correctedTimeMs,
            label: 'Noticed while away',
            chip: 'Saved',
            tone: ChipTone.neutral,
            refId: e.eventId,
          ),
        );
      }
    }
    items.sort((a, b) => b.atMs.compareTo(a.atMs));

    return HomeSnapshot(
      today: items.take(maxTodayItems).toList(),
      counts: HomeCounts(
        momentsNoticed: todaysEvents.length,
        pausesTaken: todaysSessions
            .where((s) => s.completedBreaths >= 1)
            .length,
      ),
      currentMoment: current == null ? null : Moment.fromRow(current),
      now: now,
    );
  }
}
