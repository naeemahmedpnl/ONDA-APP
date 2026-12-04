import '../domain/transport.dart';

/// Real Bluetooth transport — built in the project, not in the demo (§12).
///
/// The mapping is already designed (CLAUDE.md §4.3): one ONDA+ GATT service;
/// Event characteristic (notify) carries EVENT and SYNC_DONE; Control
/// characteristic (write) carries REQ_SINCE, ACK, TIME_SET, PAIR_REQUEST and
/// HELLO; Status characteristic (read, notify) carries STATUS and ADVERT
/// fields; LE Secure Connections bonding replaces the HMAC challenge.
/// Because the frames are identical, swapping this in changes nothing above
/// [DeviceTransport].
class BleTransport implements DeviceTransport {
  @override
  Stream<DeviceAdvert> scan({Duration timeout = const Duration(seconds: 10)}) =>
      throw UnimplementedError(
        'BleTransport: see CLAUDE.md §4.3 (Bluetooth mapping)',
      );

  @override
  Future<DeviceLink> connect(String deviceId) => throw UnimplementedError(
    'BleTransport: see CLAUDE.md §4.3 (Bluetooth mapping)',
  );
}
