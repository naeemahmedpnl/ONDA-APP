import 'package:flutter_test/flutter_test.dart';
import 'package:onda_pilot/core/logging/sync_logger.dart';
import 'package:onda_pilot/features/sync/time_correction.dart';

void main() {
  test(
    'offset = rtt midpoint − deviceNow; corrected = deviceTime + offset',
    () {
      final t = TimeCorrection();
      final off = t.onHelloOk(
        helloSentAtMs: 1000,
        helloOkReceivedAtMs: 1200,
        deviceNowMs: 600,
      );
      expect(off, 500); // mid 1100 − 600
      expect(t.correct(10000), 10500);
      expect(t.measured, isTrue);
    },
  );

  test(
    '|offset| ≤ 60 s is not logged; > 60 s logs the wearable-relative offset',
    () {
      final log = SyncLogger();
      final t = TimeCorrection(log: log);
      t.onHelloOk(
        helloSentAtMs: 0,
        helloOkReceivedAtMs: 0,
        deviceNowMs: -59000,
      );
      expect(log.entries, isEmpty);
      t.onHelloOk(
        helloSentAtMs: 0,
        helloOkReceivedAtMs: 0,
        deviceNowMs: -7203000,
      ); // 2 h 3 s behind
      expect(log.entries.single.text, 'clock offset −2:00:03 corrected');
      expect(log.entries.single.dir, LogDir.warning);
      t.onHelloOk(
        helloSentAtMs: 0,
        helloOkReceivedAtMs: 0,
        deviceNowMs: 7200000,
      ); // ahead
      expect(log.entries.last.text, 'clock offset +2:00:00 corrected');
    },
  );

  test('a clock jump seen in STATUS mid-connection re-measures the offset', () {
    final log = SyncLogger();
    final t = TimeCorrection(log: log);
    const now = 1764590000000;
    // Before any HELLO_OK there is nothing to compare against.
    expect(t.onStatus(receivedAtMs: now, deviceNowMs: now - 7200000), isFalse);
    t.onHelloOk(helloSentAtMs: now, helloOkReceivedAtMs: now, deviceNowMs: now);
    expect(t.offsetMs, 0);
    // Small drift / link delay: ignored, nothing logged.
    expect(
      t.onStatus(receivedAtMs: now + 30000, deviceNowMs: now + 29950),
      isFalse,
    );
    expect(log.entries, isEmpty);
    // Panel sets "2 h behind" while linked: STATUS shows the jump.
    expect(
      t.onStatus(receivedAtMs: now + 60000, deviceNowMs: now + 60000 - 7200000),
      isTrue,
    );
    expect(t.offsetMs, 7200000);
    expect(t.correct(now - 7200000), now); // a live event lands on phone time
    expect(
      log.entries.single.text,
      'wearable clock changed · clock offset −2:00:00 corrected',
    );
    // Back on time.
    expect(
      t.onStatus(receivedAtMs: now + 90000, deviceNowMs: now + 90000),
      isTrue,
    );
    expect(t.offsetMs, 0);
  });

  test('formatOffset', () {
    expect(TimeCorrection.formatOffset(-7203000), '−2:00:03');
    expect(TimeCorrection.formatOffset(65000), '+0:01:05');
    expect(TimeCorrection.formatOffset(0), '+0:00:00');
  });
}
