import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:onda_pilot/features/device/application/device_cubit.dart';
import 'package:onda_pilot/features/device/data/sim_transport.dart';
import 'package:onda_pilot/features/device/domain/messages.dart';

import '../support/harness.dart';

/// DeviceCubit state machine (§6.4) against the in-process wearable (§5.2).
/// Timings are the §6.4 values scaled 100× down (see `fastTimings`), except
/// the "reconnect within 5 s" acceptance test which uses the real ones.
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

  Phone newPhone({SimTransport? demo, DeviceTimings timings = fastTimings}) {
    final p = Phone.create(
      transport: SimTransport(sim),
      demo: demo,
      timings: timings,
    );
    phones.add(p);
    return p;
  }

  Future<Phone> pairedPhone({DeviceTimings timings = fastTimings}) async {
    final phone = newPhone(timings: timings);
    await seedAccount(phone.secure);
    expect(await phone.cubit.scanAndPair(), isTrue);
    await until(
      () => phone.state.status == ConnectionStatus.connected,
      reason: 'connected',
    );
    await phone.engine.idle;
    return phone;
  }

  group('pairing', () {
    test('scan → pairing → linked → connecting → connected; bond stored on both sides', () async {
      final phone = newPhone();
      await seedAccount(phone.secure);
      expect(await phone.cubit.scanAndPair(), isTrue);
      await until(() => phone.state.status == ConnectionStatus.connected);

      final order = <ConnectionStatus>[];
      for (final s in phone.statuses) {
        if (!order.contains(s)) order.add(s);
      }
      expect(order.take(5), [
        ConnectionStatus.scanning,
        ConnectionStatus.pairing,
        ConnectionStatus.linked,
        ConnectionStatus.connecting,
        ConnectionStatus.connected,
      ]);
      expect(phone.state.deviceId, 'VW-01');
      expect(phone.state.deviceName, 'ONDA+ wearable (virtual)');
      expect(phone.state.battery, 82);
      expect(phone.state.foundAdvert?.deviceId, 'VW-01');

      final bond = await phone.secure.bond;
      expect(bond?.deviceId, 'VW-01');
      expect(bond?.bondKey, sim.bond?.bondKey);
      // The wearable holds the pseudonymous id, never the real one.
      expect(sim.bond?.participantId, 'P-7F3A9C');
      verify(() => phone.api.registerDevice('VW-01')).called(1);
      expect(await phone.secure.deviceRegistered, isTrue);

      // HELLO → TIME_SET → REQ_SINCE(0, epoch 1).
      expect(
        sim.received.map((m) => m.type),
        containsAllInOrder(['PAIR_REQUEST', 'HELLO', 'TIME_SET', 'REQ_SINCE']),
      );
      final req = sim.received.whereType<ReqSinceMsg>().first;
      expect((req.afterSeq, req.epoch), (0, 1));
    });

    test(
      'scan with the wearable out of range → notPaired + scanFailed',
      () async {
        sim.setInRange(false);
        final phone = newPhone();
        await seedAccount(phone.secure);
        expect(await phone.cubit.scanAndPair(), isFalse);
        expect(phone.state.status, ConnectionStatus.notPaired);
        expect(phone.state.error?.kind, DeviceErrorKind.scanFailed);
      },
    );

    test(
      'device registration failure is not fatal and is retried later',
      () async {
        final phone = newPhone();
        when(() => phone.api.registerDevice(any()))
            .thenThrow(Exception('server down'));
        await seedAccount(phone.secure);
        expect(await phone.cubit.scanAndPair(), isTrue);
        await until(() => phone.state.isConnected);
        expect(await phone.secure.deviceRegistered, isFalse);
        expect(
          phone.logLines().any((l) => l.contains('registration failed')),
          isTrue,
        );
      },
    );

    test(
      'start() with a stored bond: linked → connecting → connected',
      () async {
        final first = await pairedPhone();
        phones.remove(first);
        await first.kill();
        final second = Phone.create(
          transport: SimTransport(sim),
          db: first.db,
          kv: first.kv,
        );
        phones.add(second);
        await second.cubit.start();
        await until(() => second.state.isConnected);
        expect(second.statuses.first, ConnectionStatus.linked);
        expect(second.statuses, contains(ConnectionStatus.connecting));
      },
    );

    test('start() without a bond → notPaired', () async {
      final phone = newPhone();
      await phone.cubit.start();
      expect(phone.state.status, ConnectionStatus.notPaired);
    });
  });

  group('out of range and reconnect', () {
    test('§2 steps 2–3: close 4000 → outOfRange; wearable buffers 3; back in range → '
        'reconnect within 5 s, 3 events in order, one ACK', () async {
      final phone = await pairedPhone(timings: const DeviceTimings());
      sim.setInRange(false);
      await until(() => phone.state.status == ConnectionStatus.outOfRange);
      expect(
        phone.logLines().any((l) => l.contains('out of range (4000)')),
        isTrue,
      );

      for (var i = 0; i < 3; i++) {
        sim.simulateChange();
      }
      expect(sim.bufferCount, 3);
      await wait(const Duration(seconds: 4)); // at least one refused retry
      expect(phone.state.status, ConnectionStatus.outOfRange);

      final back = DateTime.now();
      sim.setInRange(true);
      await until(
        () => phone.state.isConnected,
        timeout: const Duration(seconds: 6),
      );
      expect(
        DateTime.now().difference(back),
        lessThan(const Duration(seconds: 5)),
      );
      await until(() => sim.bufferCount == 0, reason: 'buffer freed');

      final events = await phone.events();
      expect(events.map((e) => e.seq), [1, 2, 3]);
      expect(events.every((e) => e.source == 'catchup'), isTrue);
      final acks = sim.received.whereType<AckMsg>().toList();
      expect(acks.map((a) => a.upToSeq), [3]);
      expect(phone.moments, isEmpty, reason: 'catch-up events are not moments');
      final sentTypes = sim.received.map((m) => m.type).toList();
      final lastHello = sentTypes.lastIndexOf('HELLO');
      expect(
        sentTypes.sublist(lastHello),
        containsAllInOrder(['HELLO', 'TIME_SET', 'REQ_SINCE', 'ACK']),
      );
    }, timeout: const Timeout(Duration(seconds: 30)));

    test(
      'reconnect delay: base during the fast window, then doubling to the max',
      () {
        final c = newPhone(timings: const DeviceTimings()).cubit;
        expect(
          c.reconnectDelay(0, sinceLost: Duration.zero),
          const Duration(seconds: 3),
        );
        expect(
          c.reconnectDelay(5, sinceLost: const Duration(seconds: 59)),
          const Duration(seconds: 3),
        );
        expect(
          c.reconnectDelay(20, sinceLost: const Duration(seconds: 60)),
          const Duration(seconds: 6),
        );
        expect(
          c.reconnectDelay(21, sinceLost: const Duration(seconds: 63)),
          const Duration(seconds: 12),
        );
        expect(
          c.reconnectDelay(22, sinceLost: const Duration(seconds: 70)),
          const Duration(seconds: 15),
        );
        expect(
          c.reconnectDelay(99, sinceLost: const Duration(minutes: 10)),
          const Duration(seconds: 15),
        );
      },
    );

    test('keeps retrying while out of range, staying in outOfRange', () async {
      final phone = await pairedPhone();
      sim.setInRange(false);
      await wait(const Duration(milliseconds: 400));
      expect(phone.state.reconnectAttempt, greaterThanOrEqualTo(5));
      expect(phone.state.status, ConnectionStatus.outOfRange);
      expect(
        phone.states.where((s) => s.status == ConnectionStatus.reconnecting),
        isEmpty,
      );
    });

    test('30 s without PONG → outOfRange, then reconnects', () async {
      final phone = await pairedPhone();
      sim.respondToPing = false;
      await until(
        () => phone.state.status == ConnectionStatus.outOfRange,
        timeout: const Duration(seconds: 2),
      );
      expect(phone.logLines().any((l) => l.contains('no PONG')), isTrue);
      sim.respondToPing = true;
      await until(() => phone.state.isConnected);
    });

    test(
      'PING every interval while connected, PONG to wearable PING',
      () async {
        final phone = await pairedPhone();
        final before = sim.received.whereType<PingMsg>().length;
        await wait(const Duration(milliseconds: 350));
        expect(
          sim.received.whereType<PingMsg>().length - before,
          inInclusiveRange(2, 4),
        );
        expect(phone.state.isConnected, isTrue);
      },
    );

    test('other close codes (1006 drop) → reconnecting → connected', () async {
      final phone = await pairedPhone();
      for (var i = 0; i < 4; i++) {
        sim.simulateChange();
      }
      sim.setInRange(false);
      await until(() => phone.state.isOutOfRange);
      sim.setInRange(true);
      sim.dropLinkMidSync = true;
      await until(() => phone.statuses.contains(ConnectionStatus.reconnecting));
      await until(() => phone.state.isConnected && sim.bufferCount == 0);
      expect((await phone.events()).map((e) => e.seq), [1, 2, 3, 4]);
    });

    test('reconnectNow() connects immediately', () async {
      final phone = await pairedPhone(timings: const DeviceTimings());
      sim.setInRange(false);
      await until(() => phone.state.isOutOfRange);
      sim.setInRange(true);
      await phone.cubit.reconnectNow();
      await until(
        () => phone.state.isConnected,
        timeout: const Duration(milliseconds: 500),
      );
    });

    test(
      'no reconnect attempts while in background; resume reconnects',
      () async {
        final phone = await pairedPhone();
        phone.cubit.setForeground(false);
        sim.setInRange(false);
        await until(() => phone.state.isOutOfRange);
        sim.setInRange(true);
        await wait(const Duration(milliseconds: 300));
        expect(phone.state.isConnected, isFalse);
        phone.cubit.setForeground(true);
        await until(() => phone.state.isConnected);
      },
    );
  });

  group('bond errors', () {
    test('wearable reset → NOT_BONDED to our HELLO → bond cleared, needs re-pairing', () async {
      final phone = await pairedPhone();
      sim.reset(); // close 1012, epoch 2, bond gone
      await until(() => phone.state.status == ConnectionStatus.notPaired);
      expect(phone.state.error?.kind, DeviceErrorKind.notBonded);
      expect(await phone.secure.bond, isNull);
      expect(
        phone.logLines().any((l) => l.contains('wearable reset (epoch 1 → 2)')),
        isTrue,
      );

      expect(await phone.cubit.scanAndPair(), isTrue);
      await until(() => phone.state.isConnected);
      final row = await phone.deviceRow('VW-01');
      expect(row?.epoch, 2);
      expect(row?.lastAckedSeq, 0);
    });

    test(
      'NOT_BONDED before HELLO ("another phone is connected") keeps the bond',
      () async {
        final phone = await pairedPhone();
        sim.setInRange(false);
        await until(() => phone.state.isOutOfRange);
        sim.setInRange(true);
        final intruder = await SimTransport(sim).connect('VW-01');
        await wait(const Duration(milliseconds: 300)); // our retries hit "busy"
        expect(
          sim.received.whereType<HelloMsg>().length,
          1,
          reason: 'never got to HELLO',
        );
        expect(await phone.secure.bond, isNotNull);
        expect(phone.state.status, isNot(ConnectionStatus.notPaired));
        await intruder.close();
        await until(() => phone.state.isConnected);
      },
    );
  });

  group('wearable status', () {
    test('§2 step 7: battery 12 % and full buffer surface as warnings, kept while away', () async {
      final phone = await pairedPhone();
      sim.setBattery(12);
      sim.fillBuffer();
      await until(() => phone.state.bufferFull && phone.state.battery == 12);
      expect(phone.state.batteryLow, isTrue);
      expect(phone.state.bufferCount, 20);
      expect(
        phone.logLines(),
        containsAll(['wearable storage full', 'wearable battery low (12%)']),
      );
      await until(
        () async =>
            (await phone.deviceRow('VW-01'))?.lastStatusJson
                ?.contains('"battery":12') ??
            false,
      );
      sim.setInRange(false);
      await until(() => phone.state.isOutOfRange);
      expect(phone.state.bufferCount, 20, reason: 'last known value');
      expect(phone.state.batteryLow, isTrue);
    });

    test('catch-up shows syncing with a b-of-total; syncNow re-requests from the cursor', () async {
      final phone = await pairedPhone();
      sim.simulateChange();
      await until(() => sim.bufferCount == 0);
      sim.setInRange(false);
      await until(() => phone.state.isOutOfRange);
      sim.fillBuffer(); // seq 2..21
      sim.setInRange(true);
      await until(() => phone.state.isConnected && sim.bufferCount == 0);
      await until(() => phone.state.status == ConnectionStatus.connected);
      expect(phone.statuses, contains(ConnectionStatus.syncing));
      final syncing = phone.states
          .where((s) => s.isSyncing && s.syncExpected > 0)
          .toList();
      expect(syncing.last.syncExpected, 20);
      expect(syncing.map((s) => s.syncReceived), contains(20));
      expect(phone.state.lastSyncedAt, isNotNull);
      expect(phone.state.lastSavedSeq, 21);
      expect(phone.state.lastAckedSeq, 21);

      sim.received.clear();
      await phone.cubit.syncNow();
      await until(() => sim.received.whereType<ReqSinceMsg>().isNotEmpty);
      final req = sim.received.whereType<ReqSinceMsg>().single;
      expect((req.afterSeq, req.epoch), (21, 1));
    });

    test('autoSync off: connect without REQ_SINCE', () async {
      final phone = newPhone();
      phone.cubit.setAutoSync(false);
      await seedAccount(phone.secure);
      await phone.cubit.scanAndPair();
      await until(() => phone.state.isConnected);
      await wait(const Duration(milliseconds: 50));
      expect(sim.received.whereType<ReqSinceMsg>(), isEmpty);
    });
  });

  group('demo moments', () {
    test('on the demo wearable the moment goes through the full link (EVENT → save → ACK)', () async {
      final demoSim = VirtualWearableSim(deviceId: 'VW-01-DEMO');
      final phone = newPhone(demo: SimTransport(demoSim));
      await seedAccount(phone.secure);
      expect(await phone.cubit.pairDemoDevice(), isTrue);
      await until(() => phone.state.isConnected);
      expect(phone.state.isDemo, isTrue);
      final id = await phone.cubit.triggerDemoMoment();
      expect(id, isNotNull);
      await until(() => demoSim.lastAckUpTo == 1, reason: 'ACK');
      expect(phone.moments.single.eventId, id);
      expect((await phone.db.eventsDao.byId(id!))?.deviceId, 'VW-01-DEMO');
    });

    test(
      'while linked to VW-01 it stores a demo event without touching that link',
      () async {
        final demoSim = VirtualWearableSim(deviceId: 'VW-01-DEMO');
        final phone = newPhone(demo: SimTransport(demoSim));
        await seedAccount(phone.secure);
        await phone.cubit.scanAndPair();
        await until(() => phone.state.isConnected);
        final id = await phone.cubit.triggerDemoMoment();
        final row = await phone.db.eventsDao.byId(id!);
        expect(row?.source, 'demo');
        expect(row?.deviceId, 'VW-01-DEMO');
        expect(phone.moments.single.eventId, id);
        expect((await phone.outbox()).where((o) => o.ref == id), hasLength(1));
        expect(sim.received.whereType<AckMsg>(), isEmpty);
      },
    );
  });

  test(
    'forget() (account deleted) drops the link and returns to notPaired',
    () async {
      final phone = await pairedPhone();
      await phone.secure.clearAccount();
      await phone.cubit.forget();
      expect(phone.state.status, ConnectionStatus.notPaired);
      await wait(const Duration(milliseconds: 200));
      expect(
        phone.state.status,
        ConnectionStatus.notPaired,
        reason: 'no reconnect',
      );
    },
  );
}
