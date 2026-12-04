/// Request/response shapes of the backend (CLAUDE.md §7.2). Times go over the
/// wire as ISO-8601 UTC strings.
library;

String isoFromMs(int ms) =>
    DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true).toIso8601String();

class RedeemResponse {
  const RedeemResponse({
    required this.participantId,
    required this.pseudoId,
    required this.accessToken,
  });

  factory RedeemResponse.fromJson(Map<String, dynamic> j) => RedeemResponse(
    participantId: j['participantId'] as String,
    pseudoId: j['pseudoId'] as String,
    accessToken: j['accessToken'] as String,
  );

  final String participantId;
  final String pseudoId;
  final String accessToken;
}

class EventDto {
  const EventDto({
    required this.eventId,
    required this.deviceId,
    required this.epoch,
    required this.seq,
    required this.deviceTimeMs,
    required this.correctedTimeMs,
    this.kind = 'change_detected',
  });

  final String eventId;
  final String deviceId;
  final int epoch;
  final int seq;
  final int deviceTimeMs;
  final int correctedTimeMs;
  final String kind;

  Map<String, dynamic> toJson() => {
    'eventId': eventId,
    'deviceId': deviceId,
    'epoch': epoch,
    'seq': seq,
    'deviceTime': isoFromMs(deviceTimeMs),
    'correctedTime': isoFromMs(correctedTimeMs),
    'kind': kind,
  };
}

class BatchResult {
  const BatchResult({
    required this.stored,
    required this.duplicates,
    this.storedIds = const [],
    this.duplicateIds = const [],
  });

  factory BatchResult.fromJson(Map<String, dynamic> j) => BatchResult(
    stored: (j['stored'] as num?)?.toInt() ?? 0,
    duplicates: (j['duplicates'] as num?)?.toInt() ?? 0,
    storedIds: (j['storedIds'] as List?)?.cast<String>() ?? const [],
    duplicateIds: (j['duplicateIds'] as List?)?.cast<String>() ?? const [],
  );

  final int stored;
  final int duplicates;
  final List<String> storedIds;
  final List<String> duplicateIds;
}

class SessionDto {
  const SessionDto({
    required this.sessionId,
    this.momentEventId,
    required this.startedAtMs,
    required this.endedAtMs,
    required this.plannedBreaths,
    required this.completedBreaths,
    required this.endedEarly,
    required this.patternInSec,
    required this.patternOutSec,
  });

  final String sessionId;
  final String? momentEventId;
  final int startedAtMs;
  final int endedAtMs;
  final int plannedBreaths;
  final int completedBreaths;
  final bool endedEarly;
  final int patternInSec;
  final int patternOutSec;

  Map<String, dynamic> toJson() => {
    // Exactly these keys: the backend rejects unknown fields (400).
    'sessionId': sessionId,
    'momentEventId': momentEventId,
    'startedAt': isoFromMs(startedAtMs),
    'endedAt': isoFromMs(endedAtMs),
    'plannedBreaths': plannedBreaths,
    'completedBreaths': completedBreaths,
    'endedEarly': endedEarly,
    'pattern': {'inSec': patternInSec, 'outSec': patternOutSec},
  };
}

class CheckinDto {
  const CheckinDto({
    required this.checkinId,
    this.sessionId,
    required this.answer,
    required this.atMs,
  });
  final String checkinId;
  final String? sessionId;
  final String answer;
  final int atMs;

  Map<String, dynamic> toJson() => {
    'checkinId': checkinId,
    'sessionId': sessionId,
    'answer': answer,
    'at': isoFromMs(atMs),
  };
}

class ConsentDto {
  const ConsentDto({
    required this.purpose,
    required this.version,
    required this.granted,
  });
  final String purpose;
  final String version;
  final bool granted;

  Map<String, dynamic> toJson() => {
    'purpose': purpose,
    'version': version,
    'granted': granted,
  };
}

/// `{ok, duplicate}` from the idempotent endpoints.
class IdempotentResult {
  const IdempotentResult({required this.ok, required this.duplicate});
  factory IdempotentResult.fromJson(Map<String, dynamic> j) => IdempotentResult(
    ok: j['ok'] as bool? ?? true,
    duplicate: j['duplicate'] as bool? ?? false,
  );
  final bool ok;
  final bool duplicate;
}
