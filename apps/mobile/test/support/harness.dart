import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart' show TestFailure;
import 'package:mocktail/mocktail.dart';
import 'package:onda_pilot/core/logging/sync_logger.dart';
import 'package:onda_pilot/data/api/api_client.dart';
import 'package:onda_pilot/data/db/app_database.dart';
import 'package:onda_pilot/data/db/connection.dart';
import 'package:onda_pilot/data/secure/secure_store.dart';
import 'package:onda_pilot/features/device/application/device_cubit.dart';
import 'package:onda_pilot/features/device/data/sim_transport.dart';
import 'package:onda_pilot/features/device/domain/transport.dart';
import 'package:onda_pilot/features/moments/domain/moment.dart';
import 'package:onda_pilot/features/sync/sync_engine.dart';
import 'package:onda_pilot/features/sync/time_correction.dart';

class MockApiClient extends Mock implements ApiClient {}

class FakeEventDto extends Fake implements EventDto {}

void registerApiFallbacks() {
  registerFallbackValue(<EventDto>[]);
  registerFallbackValue(
    const SessionDto(
      sessionId: 's',
      startedAtMs: 0,
      endedAtMs: 0,
      plannedBreaths: 12,
      completedBreaths: 0,
      endedEarly: false,
      patternInSec: 4,
      patternOutSec: 6,
    ),
  );
  registerFallbackValue(
    const CheckinDto(checkinId: 'c', answer: 'same', atMs: 0),
  );
  registerFallbackValue(
    const ConsentDto(purpose: 'app', version: 'v', granted: true),
  );
}

/// Runs [body] inside fakeAsync and drives microtasks/timers until it finishes.
/// Drift's in-memory database is microtask based, so it works under fake time.
T runFake<T>(Future<T> Function(FakeAsync async) body, {DateTime? start}) {
  return fakeAsync((async) {
    T? result;
    Object? error;
    StackTrace? stack;
    var done = false;
    body(async).then(
      (v) {
        result = v;
        done = true;
      },
      onError: (Object e, StackTrace st) {
        error = e;
        stack = st;
        done = true;
      },
    );
    var guard = 0;
    while (!done) {
      async.elapse(const Duration(milliseconds: 10));
      if (++guard > 1000000) throw StateError('runFake: body never finished');
    }
    if (error != null) Error.throwWithStackTrace(error!, stack!);
    return result as T;
  }, initialTime: start ?? DateTime(2026, 12, 1, 14, 30));
}

/// Lets (real) time pass.
Future<void> wait(Duration d) => Future<void>.delayed(d);

/// Polls [condition] until true or [timeout] (then fails with [reason]).
Future<void> until(
  FutureOr<bool> Function() condition, {
  Duration timeout = const Duration(seconds: 5),
  String reason = 'condition',
}) async {
  final end = DateTime.now().add(timeout);
  while (!await condition()) {
    if (DateTime.now().isAfter(end)) {
      throw TestFailure('Timed out waiting for $reason');
    }
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
}

/// §6.4 timings scaled down 100× so state-machine tests run in real time.
/// (fakeAsync can't be used here: awaiting a broadcast-subscription cancel
/// completes in the root zone, outside fake time, and hangs.)
const fastTimings = DeviceTimings(
  reconnectBase: Duration(milliseconds: 30),
  reconnectMax: Duration(milliseconds: 150),
  fastRetryWindow: Duration(milliseconds: 600),
  pingInterval: Duration(milliseconds: 100),
  linkLostAfter: Duration(milliseconds: 300),
  handshakeTimeout: Duration(seconds: 2),
  scanTimeout: Duration(seconds: 2),
  registerTimeout: Duration(seconds: 1),
);

/// A wired phone: in-memory DB + engine + cubit against a [VirtualWearableSim].
class Phone {
  Phone._({
    required this.db,
    required this.secure,
    required this.kv,
    required this.log,
    required this.time,
    required this.engine,
    required this.cubit,
    required this.api,
    required this.transport,
  }) {
    _momentSub = engine.moments.listen(moments.add);
    _stateSub = cubit.stream.listen(states.add);
  }

  /// Builds a phone. Pass an existing [db]/[kv] to simulate an app restart.
  static Phone create({
    required DeviceTransport transport,
    AppDatabase? db,
    InMemorySecureKeyValue? kv,
    MockApiClient? api,
    SimTransport? demo,
    DeviceTimings timings = fastTimings,
    Duration ackDebounce = const Duration(milliseconds: 300),
    Duration gapRetryDelay = const Duration(seconds: 2),
  }) {
    final database = db ?? openMemoryDatabase();
    final store = kv ?? InMemorySecureKeyValue();
    final secure = SecureStore(store);
    final log = SyncLogger(dao: database.syncLogDao);
    final time = TimeCorrection(log: log);
    final engine = SyncEngine(
      db: database,
      log: log,
      time: time,
      ackDebounce: ackDebounce,
      gapRetryDelay: gapRetryDelay,
    );
    final mockApi = api ?? MockApiClient();
    if (api == null) {
      when(() => mockApi.registerDevice(any())).thenAnswer((_) async {});
    }
    final cubit = DeviceCubit(
      transport: transport,
      demoTransport: demo,
      secure: secure,
      db: database,
      engine: engine,
      time: time,
      api: mockApi,
      log: log,
      timings: timings,
    );
    return Phone._(
      db: database,
      secure: secure,
      kv: store,
      log: log,
      time: time,
      engine: engine,
      cubit: cubit,
      api: mockApi,
      transport: transport,
    );
  }

  final AppDatabase db;
  final SecureStore secure;
  final InMemorySecureKeyValue kv;
  final SyncLogger log;
  final TimeCorrection time;
  final SyncEngine engine;
  final DeviceCubit cubit;
  final MockApiClient api;
  final DeviceTransport transport;
  final List<MomentNoticed> moments = [];
  final List<DeviceState> states = [];
  late final StreamSubscription<MomentNoticed> _momentSub;
  late final StreamSubscription<DeviceState> _stateSub;

  List<ConnectionStatus> get statuses => states.map((s) => s.status).toList();
  DeviceState get state => cubit.state;

  Future<List<EventRow>> events() => db.eventsDao.all();
  Future<List<OutboxRow>> outbox() => db.outboxDao.all();
  Future<DeviceStateRow?> deviceRow(String id) => db.deviceStateDao.get(id);
  List<String> logLines() => log.entries.map((e) => e.text).toList();

  /// Stops this phone without closing the shared DB (an app kill).
  Future<void> kill() async {
    await _momentSub.cancel();
    await _stateSub.cancel();
    await cubit.close();
    await engine.dispose();
  }

  Future<void> dispose() async {
    await kill();
    await log.flush();
    await db.close();
  }
}

/// Seeds a stored account (as after invite redeem).
Future<void> seedAccount(SecureStore s) => s.saveAccount(
  accessToken: 'token',
  participantId: 'uuid-1',
  pseudoId: 'P-7F3A9C',
);
