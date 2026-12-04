import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Minimal key-value contract so tests can swap Keychain/Keystore for memory.
abstract class SecureKeyValue {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

/// Keychain (iOS) / EncryptedSharedPreferences-backed Keystore (Android).
class FlutterSecureKeyValue implements SecureKeyValue {
  FlutterSecureKeyValue([FlutterSecureStorage? storage])
    : _s = storage ?? const FlutterSecureStorage();
  final FlutterSecureStorage _s;

  @override
  Future<String?> read(String key) => _s.read(key: key);
  @override
  Future<void> write(String key, String value) =>
      _s.write(key: key, value: value);
  @override
  Future<void> delete(String key) => _s.delete(key: key);
}

class InMemorySecureKeyValue implements SecureKeyValue {
  final Map<String, String> values = {};
  @override
  Future<String?> read(String key) async => values[key];
  @override
  Future<void> write(String key, String value) async => values[key] = value;
  @override
  Future<void> delete(String key) async => values.remove(key);
}

/// The wearable bond stored on the phone after PAIR_OK.
class Bond {
  const Bond({
    required this.deviceId,
    required this.bondKey,
    required this.participantId,
  });
  final String deviceId;

  /// base64 of the 32 random bytes the wearable generated.
  final String bondKey;

  /// The id sent in PAIR_REQUEST / HELLO.
  final String participantId;
}

/// Secrets the app keeps out of the database (§6.2 data/secure):
/// bond key, access token, participant ids and the database key.
class SecureStore {
  SecureStore(this._kv, {Random? random}) : _random = random ?? Random.secure();

  final SecureKeyValue _kv;
  final Random _random;

  static const _kToken = 'access_token';
  static const _kParticipantId = 'participant_id';
  static const _kPseudoId = 'pseudo_id';
  static const _kBondDevice = 'bond_device_id';
  static const _kBondKey = 'bond_key';
  static const _kBondParticipant = 'bond_participant';
  static const _kDeviceRegistered = 'device_registered';
  static const _kDbKey = 'db_key';

  static const _accountKeys = [
    _kToken,
    _kParticipantId,
    _kPseudoId,
    _kBondDevice,
    _kBondKey,
    _kBondParticipant,
    _kDeviceRegistered,
  ];

  // ---- account -------------------------------------------------------------
  Future<String?> get accessToken => _kv.read(_kToken);
  Future<String?> get participantId => _kv.read(_kParticipantId);
  Future<String?> get pseudoId => _kv.read(_kPseudoId);

  Future<void> saveAccount({
    required String accessToken,
    required String participantId,
    required String pseudoId,
  }) async {
    await _kv.write(_kToken, accessToken);
    await _kv.write(_kParticipantId, participantId);
    await _kv.write(_kPseudoId, pseudoId);
  }

  // ---- bond ----------------------------------------------------------------
  Future<Bond?> get bond async {
    final device = await _kv.read(_kBondDevice);
    final key = await _kv.read(_kBondKey);
    final participant = await _kv.read(_kBondParticipant);
    if (device == null || key == null || participant == null) return null;
    return Bond(deviceId: device, bondKey: key, participantId: participant);
  }

  Future<void> saveBond(Bond bond) async {
    await _kv.write(_kBondDevice, bond.deviceId);
    await _kv.write(_kBondKey, bond.bondKey);
    await _kv.write(_kBondParticipant, bond.participantId);
    await _kv.delete(_kDeviceRegistered);
  }

  Future<void> clearBond() async {
    await _kv.delete(_kBondDevice);
    await _kv.delete(_kBondKey);
    await _kv.delete(_kBondParticipant);
    await _kv.delete(_kDeviceRegistered);
  }

  /// Whether `POST /devices` succeeded for the current bond.
  Future<bool> get deviceRegistered async =>
      (await _kv.read(_kDeviceRegistered)) == '1';
  Future<void> setDeviceRegistered() => _kv.write(_kDeviceRegistered, '1');

  // ---- database key ---------------------------------------------------------
  /// Returns the hex-encoded 32-byte SQLCipher key, creating it on first run.
  Future<({String keyHex, bool created})> databaseKey() async {
    final existing = await _kv.read(_kDbKey);
    if (existing != null && existing.length == 64) {
      return (keyHex: existing, created: false);
    }
    final bytes = List<int>.generate(32, (_) => _random.nextInt(256));
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    await _kv.write(_kDbKey, hex);
    return (keyHex: hex, created: true);
  }

  /// Account deletion: forget token, ids and bond.
  ///
  /// The database key is kept on purpose: the database was just wiped row by
  /// row and is still open with that key; deleting the key would orphan the
  /// open file and force a destructive re-create on next launch.
  Future<void> clearAccount() async {
    for (final k in _accountKeys) {
      await _kv.delete(k);
    }
  }
}
