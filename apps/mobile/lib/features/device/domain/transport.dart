import 'messages.dart';

/// What a scan finds: the ADVERT fields (§4.2).
class DeviceAdvert {
  const DeviceAdvert({
    required this.deviceId,
    required this.name,
    required this.firmware,
    required this.battery,
    required this.bonded,
    required this.epoch,
  });

  factory DeviceAdvert.fromMessage(AdvertMsg m) => DeviceAdvert(
    deviceId: m.deviceId,
    name: m.name,
    firmware: m.firmware,
    battery: m.battery,
    bonded: m.bonded,
    epoch: m.epoch,
  );

  final String deviceId;
  final String name;
  final String firmware;
  final int battery;
  final bool bonded;
  final int epoch;

  @override
  bool operator ==(Object other) =>
      other is DeviceAdvert &&
      other.deviceId == deviceId &&
      other.name == name &&
      other.firmware == firmware &&
      other.battery == battery &&
      other.bonded == bonded &&
      other.epoch == epoch;

  @override
  int get hashCode =>
      Object.hash(deviceId, name, firmware, battery, bonded, epoch);
}

enum LinkStateKind { connecting, open, closed }

/// Transport-level link state: connecting, open, closed(reason).
class LinkState {
  const LinkState._(this.kind, {this.closeCode, this.reason});
  const LinkState.connecting() : this._(LinkStateKind.connecting);
  const LinkState.open() : this._(LinkStateKind.open);
  const LinkState.closed({int? code, String? reason})
    : this._(LinkStateKind.closed, closeCode: code, reason: reason);

  final LinkStateKind kind;

  /// WebSocket close code; [closeOutOfRange] (4000) means the wearable went
  /// out of range on purpose.
  final int? closeCode;
  final String? reason;

  bool get isClosed => kind == LinkStateKind.closed;
  bool get isOutOfRange => closeCode == closeOutOfRange;

  @override
  bool operator ==(Object other) =>
      other is LinkState &&
      other.kind == kind &&
      other.closeCode == closeCode &&
      other.reason == reason;

  @override
  int get hashCode => Object.hash(kind, closeCode, reason);

  @override
  String toString() => isClosed ? 'closed($closeCode, $reason)' : kind.name;
}

/// The swap point (§6.3): WebSocket for the demo, in-process Sim for tests and
/// "Try a demo moment", Bluetooth later. Nothing above this interface knows
/// which one is in use.
abstract class DeviceTransport {
  /// Finds nearby wearables. Completes (or errors) within [timeout].
  Stream<DeviceAdvert> scan({Duration timeout = const Duration(seconds: 10)});

  /// Opens a link to [deviceId]. The link replays the wearable's ADVERT and
  /// CHALLENGE as its first messages.
  Future<DeviceLink> connect(String deviceId);
}

/// One open connection to a wearable.
///
/// [messages] and [state] are single-subscription streams that buffer until
/// listened to, so nothing sent by the wearable right after connect is lost.
abstract class DeviceLink {
  Stream<WearableMessage> get messages;
  Stream<LinkState> get state;
  Future<void> send(PhoneMessage m);
  Future<void> close();
}

/// Thrown by transports when the wearable can't be reached.
class TransportException implements Exception {
  const TransportException(this.message, {this.closeCode});
  final String message;
  final int? closeCode;
  @override
  String toString() => 'TransportException($message)';
}
