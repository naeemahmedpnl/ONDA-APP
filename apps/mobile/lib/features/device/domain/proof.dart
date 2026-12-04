import 'dart:convert';

import 'package:crypto/crypto.dart';

/// HELLO proof (§4.2): `base64(HMAC-SHA256(key = bondKey bytes, message = nonce bytes))`.
///
/// Both inputs are base64 strings on the wire; the HMAC is over the *decoded*
/// bytes so the phone and the Node wearable agree byte-for-byte. Proving
/// knowledge of the bond key on every reconnect stands in for Bluetooth LE
/// Secure Connections bonding (§4.3).
String helloProof({required String bondKeyB64, required String nonceB64}) {
  final key = base64Decode(bondKeyB64);
  final nonce = base64Decode(nonceB64);
  return base64Encode(Hmac(sha256, key).convert(nonce).bytes);
}
