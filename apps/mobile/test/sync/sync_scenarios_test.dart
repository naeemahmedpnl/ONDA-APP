import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:onda_pilot/features/device/application/device_cubit.dart';
import 'package:onda_pilot/features/device/data/sim_transport.dart';
import 'package:onda_pilot/features/device/domain/messages.dart';

import '../support/harness.dart';

/// End-to-end sync scenarios: phone (cubit + engine + Drift) ⇄ SimTransport
/// wearable, mirroring the §2 demo steps and the M6 checks.
void main() {
  setUpAll(() {
    registerApiFallbacks();
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  late VirtualWearableSim sim;
  final phones = <Phone>[];
  setUp(() => sim = VirtualWearableSim());
  tearDown(() async {
    for (final p in phones) {
      await p.dispose();
    }
    phones.clear();
  });

  Future<Phone> paired({
    Duration ackDebounce = const Duration(milliseconds: 300),
  }) async {
    final phone = Phone.create(
      transport: SimTransport(sim),
      ackDebounce: ackDebounce,
      gapRetryDelay: const Duration(milliseconds: 200),
    );
    phones.add(phone);
    await seedAccount(phone.secure);
    expect(await phone.cubit.scanAndPair(), isTrue);
    await until(() => phone.state.status == ConnectionStatus.connected);
    return phone;
  }

  Future<void> goAway(Phone phone) async {
    sim.setInRange(false);
    await until(() => phone.state.isOutOfRange);
  }

  test(
    '§2 step 4: a live event becomes a moment and is acknowledged',
    () async {
      final phone = await paired();
      final e = sim.simulateChange()!;
      await until(() => sim.lastAckUpTo == 1, reason: 'ACK 1');
      expect(phone.moments.single.eventId, e.eventId);
      final row = (await phone.events()).single;
      expect(row.source, 'live');
      expect((await phone.outbox()).single.ref, e.eventId);
    },
  );

  test(
    'out of order from the wearable ("Send out of order"): both saved, ACK 2',
    () async {
      final phone = await paired();
      sim.sendOutOfOrder();
      await until(() => sim.lastAckUpTo == 2 && sim.bufferCount == 0);
      expect((await phone.events()).map((e) => e.seq), [1, 2]);
      expect(sim.received.whereType<AckMsg>().map((a) => a.upToSeq), [2]);
    },
  );

  test(
    '"Send duplicate": ignored, logged, no second outbox job or moment',
    () async {
      final phone = await paired();
      sim.simulateChange();
      await until(() => sim.lastAckUpTo == 1);
      // Wearable resends the last sent event (it is still in its sent list).
      sim.buffer.add(
        SimBufferedEvent(
          eventId: (await phone.events()).single.eventId,
          seq: 1,
          deviceTimeMs: 0,
        )..status = 'sent',
      );
      sim.sendDuplicate();
      await until(() => phone.logLines().contains('duplicate ignored seq=1'));
      expect(await phone.db.eventsDao.count(), 1);
      expect(await phone.outbox(), hasLength(1));
      expect(phone.moments, hasLength(1));
    },
  );

  test(
    'gap (a live send lost): re-REQ_SINCE after the delay recovers it',
    () async {
      final phone = await paired();
      sim.simulateChange(); // seq 1
      await until(() => sim.lastAckUpTo == 1);
      sim.dropNextLiveSend = true;
      sim.simulateChange(); // seq 2, never sent
      sim.simulateChange(); // seq 3 → gap on the phone
      await until(() => sim.bufferCount == 0, reason: 'gap recovered');
      expect((await phone.events()).map((e) => e.seq), [1, 2, 3]);
      expect(phone.logLines(), contains('gap after seq=1, asking again'));
      expect(sim.received.whereType<ReqSinceMsg>().last.afterSeq, 1);
    },
  );

  test('crash before ACK: events saved, app killed, restart → resend deduped, nothing lost or repeated', () async {
    // Long debounce + no SYNC_DONE: the events are committed but never acked.
    final phone = await paired(ackDebounce: const Duration(seconds: 30));
    await goAway(phone);
    for (var i = 0; i < 5; i++) {
      sim.simulateChange();
    }
    sim.sendSyncDone = false;
    sim.setInRange(true);
    await until(
      () async => (await phone.db.eventsDao.count()) == 5,
      reason: '5 saved',
    );
    expect(sim.received.whereType<AckMsg>(), isEmpty);
    expect(sim.bufferCount, 5, reason: 'wearable still holds them');

    // Kill the app (no ACK ever sent).
    phones.remove(phone);
    await phone.kill();
    sim.sendSyncDone = true;

    final restarted = Phone.create(
      transport: SimTransport(sim),
      db: phone.db,
      kv: phone.kv,
    );
    phones.add(restarted);
    await restarted.cubit.start();
    await until(() => sim.bufferCount == 0, reason: 'resend acked');
    expect((await restarted.events()).map((e) => e.seq), [1, 2, 3, 4, 5]);
    final outbox = await restarted.outbox();
    expect(outbox.map((o) => o.ref).toSet(), hasLength(5));
    expect(outbox, hasLength(5));
    expect(
      restarted.logLines().where((l) => l.startsWith('duplicate ignored')),
      hasLength(5),
    );
    expect(sim.lastAckUpTo, 5);
  });

  test('§2 step 6: "Drop link mid-sync" with 5 buffered → reconnect, nothing lost or repeated', () async {
    final phone = await paired();
    await goAway(phone);
    for (var i = 0; i < 5; i++) {
      sim.simulateChange();
    }
    sim.dropLinkMidSync = true;
    sim.setInRange(true);
    await until(() => sim.bufferCount == 0, reason: 'all acked after the drop');
    expect((await phone.events()).map((e) => e.seq), [1, 2, 3, 4, 5]);
    expect(await phone.outbox(), hasLength(5));
    expect(
      phone.logLines().where((l) => l.startsWith('duplicate ignored')),
      hasLength(2),
    );
  });

  test(
    '§2 step 7: clock 2 h behind → correct local times and a logged offset',
    () async {
      sim.setClockOffset(-2 * 60 * 60 * 1000);
      final phone = await paired();
      expect(
        phone.logLines().any((l) => l.startsWith('clock offset −2:00:0')),
        isTrue,
      );
      final before = DateTime.now().millisecondsSinceEpoch;
      final e = sim.simulateChange()!;
      await until(() => sim.lastAckUpTo == 1);
      final row = (await phone.events()).single;
      expect(row.deviceTimeMs, e.deviceTimeMs);
      expect(
        (row.correctedTimeMs - before).abs(),
        lessThan(2000),
        reason: 'not 2 h off',
      );
      expect(
        phone.moments,
        hasLength(1),
        reason: 'corrected → recent → a moment',
      );
      expect(phone.state.clockOffsetMs! ~/ 1000, closeTo(7200, 2));
    },
  );

  test(
    'epoch reset + re-pair: epoch 2 starts from seq 1 without ACKing old seqs',
    () async {
      final phone = await paired();
      sim.simulateChange();
      sim.simulateChange();
      await until(() => sim.lastAckUpTo == 2);
      sim.reset();
      await until(() => phone.state.status == ConnectionStatus.notPaired);
      await phone.cubit.scanAndPair();
      await until(() => phone.state.isConnected);
      sim.simulateChange();
      await until(() => sim.bufferCount == 0);
      final events = await phone.events();
      expect(events.where((e) => e.epoch == 2).map((e) => e.seq), [1]);
      expect(events, hasLength(3));
      final lastAck = sim.received.whereType<AckMsg>().last;
      expect((lastAck.upToSeq, lastAck.epoch), (1, 2));
    },
  );
}
