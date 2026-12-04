import 'dart:async';

import 'package:onda_pilot/features/moments/data/notification_service.dart';

/// Records moment notifications instead of showing them.
class FakeNotifier implements MomentNotifier {
  final shown = <String>[];
  final _taps = StreamController<String>.broadcast();
  @override
  Future<void> init() async {}
  @override
  Future<void> showMoment(String eventId) async => shown.add(eventId);
  @override
  Stream<String> get taps => _taps.stream;
  @override
  Future<String?> launchEventId() async => null;
}
