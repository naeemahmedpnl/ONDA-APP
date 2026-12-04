import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:onda_pilot/features/device/application/device_cubit.dart';
import 'package:onda_pilot/features/device/data/sim_transport.dart';
import 'package:onda_pilot/features/device/data/ws_transport.dart';
import 'package:onda_pilot/features/device/domain/messages.dart';
import 'package:onda_pilot/features/device/domain/transport.dart';

import '../support/harness.dart';
import '../support/sim_ws_server.dart';

/// WebSocketTransport over a real socket (dart:io server hosting the Dart
/// wearable port), including the full DeviceCubit flow.
void main() {
  setUpAll(() {
    registerApiFallbacks();
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  late VirtualWearableSim sim;
  late SimWsServer server;
  setUp(() async {
    sim = VirtualWearableSim();
    server = await SimWsServer.start(sim);
  });
  tearDown(() => server.stop());

  test(
    'scan yields the ADVERT and hands the same socket to connect()',
    () async {
      final t = WebSocketTransport(server.uri);
      final advert = await t.scan().first;
      expect(advert.deviceId, 'VW-01');
      expect(advert.name, 'ONDA+ wearable (virtual)');
      final link = await t.connect('VW-01');
      final first = await link.messages.take(2).toList();
      expect(first.map((m) => m.type), ['ADVERT', 'CHALLENGE']);
      await link.close();
    },
  );

  test('connect when out of range: accepted then closed 4000 → TransportException(4000)', () async {
    sim.setInRange(false);
    final t = WebSocketTransport(server.uri);
    await expectLater(
      t.connect('VW-01'),
      throwsA(
        isA<TransportException>().having(
          (e) => e.closeCode,
          'closeCode',
          closeOutOfRange,
        ),
      ),
    );
    await expectLater(t.scan().first, throwsA(isA<TransportException>()));
  });

  test('nothing listening → TransportException', () async {
    final uri = server.uri;
    await server.stop();
    final t = WebSocketTransport(
      uri,
      connectTimeout: const Duration(seconds: 1),
    );
    await expectLater(t.connect('VW-01'), throwsA(isA<TransportException>()));
  });

  test(
    'full flow over WebSocket: pair, live event, out of range (4000), catch-up',
    () async {
      final phone = Phone.create(transport: WebSocketTransport(server.uri));
      await seedAccount(phone.secure);
      expect(await phone.cubit.scanAndPair(), isTrue);
      await until(() => phone.state.status == ConnectionStatus.connected);

      sim.simulateChange();
      await until(() => sim.lastAckUpTo == 1);
      expect(phone.moments, hasLength(1));

      sim.setInRange(false);
      await until(() => phone.state.isOutOfRange);
      sim.simulateChange();
      sim.simulateChange();
      sim.setInRange(true);
      await until(
        () => sim.bufferCount == 0 && phone.state.isConnected,
        timeout: const Duration(seconds: 5),
      );
      expect((await phone.events()).map((e) => e.seq), [1, 2, 3]);
      expect(sim.lastAckUpTo, 3);
      await phone.dispose();
    },
  );
}
