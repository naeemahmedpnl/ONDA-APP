import '../../core/logging/sync_logger.dart';

/// Wearable clock correction (CLAUDE.md §6.5).
///
/// The wearable's clock can be hours off (demo: "2 h behind"), and TIME_SET
/// deliberately does not fix it, so the phone corrects every event itself:
///
/// ```
/// rttMid   = (helloSentAt + helloOkReceivedAt) / 2   // phone clock
/// offsetMs = rttMid − deviceNowMs                    // phone − wearable
/// corrected = deviceTimeMs + offsetMs
/// ```
/// Using the midpoint of the round trip cancels the (symmetric) link delay.
/// Both times are stored; the corrected one is shown everywhere.
class TimeCorrection {
  TimeCorrection({this.log, this.logThresholdMs = 60000});

  final SyncLogger? log;
  final int logThresholdMs;

  int _offsetMs = 0;
  bool _measured = false;

  /// phone clock − wearable clock, from the last HELLO_OK.
  int get offsetMs => _offsetMs;
  bool get measured => _measured;

  /// Measures the offset from one HELLO → HELLO_OK round trip.
  int onHelloOk({
    required int helloSentAtMs,
    required int helloOkReceivedAtMs,
    required int deviceNowMs,
  }) {
    final rttMid = (helloSentAtMs + helloOkReceivedAtMs) ~/ 2;
    _offsetMs = rttMid - deviceNowMs;
    _measured = true;
    if (_offsetMs.abs() > logThresholdMs) {
      // Shown from the wearable's point of view: "2 h behind" → −2:00:03.
      log?.warning('clock offset ${formatOffset(-_offsetMs)} corrected');
    }
    return _offsetMs;
  }

  /// Re-checks the offset against the `deviceNowMs` in a STATUS frame.
  ///
  /// HELLO_OK is only seen once per connection, but a wearable's clock can
  /// jump while the link stays up (demo: the panel's "2 h behind"). STATUS
  /// carries `deviceNowMs`, so if it disagrees with the current estimate by
  /// more than [logThresholdMs] we re-measure from it. There is no round trip
  /// here, so the new estimate is off by the one-way link delay (milliseconds),
  /// which is far below the threshold; small drift never triggers a change.
  /// Returns true when the offset changed.
  bool onStatus({required int receivedAtMs, required int deviceNowMs}) {
    if (!_measured) return false;
    final candidate = receivedAtMs - deviceNowMs;
    if ((candidate - _offsetMs).abs() <= logThresholdMs) return false;
    _offsetMs = candidate;
    log?.warning(
      'wearable clock changed · clock offset ${formatOffset(-_offsetMs)} corrected',
    );
    return true;
  }

  int correct(int deviceTimeMs) => deviceTimeMs + _offsetMs;

  void reset() {
    _offsetMs = 0;
    _measured = false;
  }

  /// `−2:00:03` / `+0:01:05` (true minus sign, h:mm:ss).
  static String formatOffset(int ms) {
    final sign = ms < 0 ? '−' : '+';
    final total = (ms.abs() / 1000).round();
    final h = total ~/ 3600;
    final m = (total % 3600) ~/ 60;
    final s = total % 60;
    return '$sign$h:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }
}
