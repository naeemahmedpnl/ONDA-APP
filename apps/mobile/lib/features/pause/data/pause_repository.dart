import 'package:clock/clock.dart';
import 'package:drift/drift.dart' show Value;
import 'package:uuid/uuid.dart';

import '../../../data/db/app_database.dart';
import '../domain/breathing_engine.dart';
import '../domain/checkin.dart';

/// Saves pauses and check-ins locally and queues them for upload (§6.9, §6.10).
/// Each save is one transaction: row + outbox job.
class PauseRepository {
  PauseRepository(this._db);
  final AppDatabase _db;
  static const _uuid = Uuid();

  /// Saves a finished (or ended-early) pause and returns it.
  Future<PauseSession> saveSession(
    BreathingResult r, {
    String? momentEventId,
  }) async {
    final session = PauseSession(
      sessionId: _uuid.v4(),
      momentEventId: momentEventId,
      startedAt: r.startedAt,
      endedAt: r.endedAt,
      plannedBreaths: r.pattern.breaths,
      completedBreaths: r.completedBreaths,
      endedEarly: r.endedEarly,
      inSec: r.pattern.inSec,
      outSec: r.pattern.outSec,
    );
    await _db.pauseDao.insertSession(
      SessionsCompanion.insert(
        sessionId: session.sessionId,
        momentEventId: Value(momentEventId),
        startedAtMs: session.startedAt.millisecondsSinceEpoch,
        endedAtMs: session.endedAt.millisecondsSinceEpoch,
        plannedBreaths: session.plannedBreaths,
        completedBreaths: session.completedBreaths,
        endedEarly: session.endedEarly,
        patternInSec: session.inSec,
        patternOutSec: session.outSec,
      ),
      clock.now().millisecondsSinceEpoch,
    );
    if (momentEventId != null) {
      await _db.eventsDao.setHandled(momentEventId, Handled.opened);
    }
    return session;
  }

  /// Saves a check-in (better | same | worse | skipped); returns its id.
  Future<String> saveCheckin(CheckinAnswer answer, {String? sessionId}) async {
    final id = _uuid.v4();
    final now = clock.now().millisecondsSinceEpoch;
    await _db.pauseDao.insertCheckin(
      CheckinsCompanion.insert(
        checkinId: id,
        sessionId: Value(sessionId),
        answer: answer.name,
        atMs: now,
      ),
      now,
    );
    return id;
  }

  Future<PauseSession?> getSession(String sessionId) async {
    final s = await _db.pauseDao.sessionById(sessionId);
    if (s == null) return null;
    return PauseSession(
      sessionId: s.sessionId,
      momentEventId: s.momentEventId,
      startedAt: DateTime.fromMillisecondsSinceEpoch(s.startedAtMs),
      endedAt: DateTime.fromMillisecondsSinceEpoch(s.endedAtMs),
      plannedBreaths: s.plannedBreaths,
      completedBreaths: s.completedBreaths,
      endedEarly: s.endedEarly,
      inSec: s.patternInSec,
      outSec: s.patternOutSec,
    );
  }
}
