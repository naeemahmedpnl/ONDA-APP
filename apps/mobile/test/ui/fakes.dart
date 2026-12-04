import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:onda_pilot/data/api/api_client.dart';
import 'package:onda_pilot/features/moments/data/notification_service.dart';

/// Backend stand-in for widget tests: every call succeeds; "AAAA-0000" is
/// an unknown invite code.
class FakeApi extends Fake implements ApiClient {
  final calls = <String>[];

  @override
  Future<bool> health() async => true;

  @override
  Future<RedeemResponse> redeemInvite(String code) async {
    calls.add('redeem $code');
    if (code == 'AAAA-0000') {
      throw const ApiException(statusCode: 404, message: 'not found');
    }
    return const RedeemResponse(
      participantId: 'uuid-1',
      pseudoId: 'P-TEST01',
      accessToken: 'jwt',
    );
  }

  @override
  Future<void> registerDevice(String deviceId) async =>
      calls.add('device $deviceId');

  @override
  Future<BatchResult> uploadEvents(List<EventDto> events) async =>
      BatchResult(stored: events.length, duplicates: 0);

  @override
  Future<IdempotentResult> postSession(SessionDto s) async =>
      const IdempotentResult(ok: true, duplicate: false);

  @override
  Future<IdempotentResult> postCheckin(CheckinDto c) async =>
      const IdempotentResult(ok: true, duplicate: false);

  @override
  Future<void> postConsent(ConsentDto c) async => calls.add('consent');

  @override
  Future<Map<String, dynamic>> exportMe() async => {'participant': 'P-TEST01'};

  @override
  Future<void> deleteMe() async => calls.add('delete');
}

class FakeNotifier implements MomentNotifier {
  final _taps = StreamController<String>.broadcast();
  @override
  Future<void> init() async {}
  @override
  Future<void> showMoment(String eventId) async {}
  @override
  Stream<String> get taps => _taps.stream;
  @override
  Future<String?> launchEventId() async => null;
}
