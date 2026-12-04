import '../../../data/db/app_database.dart';

/// A wearable event as the participant sees it (§6.8).
class Moment {
  const Moment({
    required this.eventId,
    required this.deviceId,
    required this.seq,
    required this.deviceTimeMs,
    required this.correctedTimeMs,
    required this.receivedAtMs,
    required this.source,
    required this.handled,
  });

  factory Moment.fromRow(EventRow r) => Moment(
    eventId: r.eventId,
    deviceId: r.deviceId,
    seq: r.seq,
    deviceTimeMs: r.deviceTimeMs,
    correctedTimeMs: r.correctedTimeMs,
    receivedAtMs: r.receivedAtMs,
    source: r.source,
    handled: r.handled,
  );

  final String eventId;
  final String deviceId;
  final int seq;
  final int deviceTimeMs;

  /// The time to show (wearable clock corrected, §6.5).
  final int correctedTimeMs;
  final int receivedAtMs;

  /// live | catchup | demo
  final String source;

  /// none | opened | skipped
  final String handled;

  DateTime get correctedTime =>
      DateTime.fromMillisecondsSinceEpoch(correctedTimeMs);

  /// Whole minutes since it happened ("{n} min ago"), never negative.
  int minutesAgo(DateTime now) {
    final d = now.millisecondsSinceEpoch - correctedTimeMs;
    return d <= 0 ? 0 : d ~/ 60000;
  }

  bool get isLive => source == EventSource.live || source == EventSource.demo;

  @override
  bool operator ==(Object other) =>
      other is Moment &&
      other.eventId == eventId &&
      other.handled == handled &&
      other.correctedTimeMs == correctedTimeMs &&
      other.source == source;

  @override
  int get hashCode => Object.hash(eventId, handled, correctedTimeMs, source);
}

/// Emitted by the sync engine when a *live* event is within the moment window
/// (corrected time ≥ now − 5 min) as it reaches the phone (§6.6, §6.8).
class MomentNoticed {
  const MomentNoticed({
    required this.eventId,
    required this.deviceId,
    required this.seq,
    required this.correctedTimeMs,
  });
  final String eventId;
  final String deviceId;
  final int seq;
  final int correctedTimeMs;

  @override
  String toString() => 'MomentNoticed($eventId seq=$seq)';
}
