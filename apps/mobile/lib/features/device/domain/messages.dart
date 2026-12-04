import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:uuid/uuid.dart';

/// ONDA+ link protocol v1 (CLAUDE.md §4), the Dart mirror of
/// `packages/protocol/src/index.ts`.
///
/// Every frame is one JSON envelope:
/// `{ "v": 1, "type": "EVENT", "msgId": "<uuid v4>", "sentAt": <ms>, "payload": {…} }`.
///
/// The shape mirrors the future Bluetooth GATT design (§4.3), so a
/// `BleTransport` can replace the WebSocket without changing anything above
/// the transport. Messages are split by direction into [WearableMessage]
/// (wearable → phone) and [PhoneMessage] (phone → wearable); PING/PONG travel
/// both ways and implement both.

const int protocolVersion = 1;

/// Close code the wearable uses when it goes "out of range" (§5.2).
const int closeOutOfRange = 4000;

const _uuid = Uuid();
String newMsgId() => _uuid.v4();
int _nowMs() => clock.now().millisecondsSinceEpoch;

/// Protocol error codes (§4.2).
abstract final class ProtocolErrorCode {
  static const badVersion = 'BAD_VERSION';
  static const unknownType = 'UNKNOWN_TYPE';
  static const notBonded = 'NOT_BONDED';
  static const badPayload = 'BAD_PAYLOAD';
}

/// Thrown by the decoder; [code] is what an `ERROR` reply should carry.
class ProtocolException implements Exception {
  const ProtocolException(this.code, this.message);
  final String code;
  final String message;
  @override
  String toString() => 'ProtocolException($code: $message)';
}

/// Common envelope fields.
sealed class LinkMessage {
  LinkMessage({String? msgId, int? sentAt})
    : msgId = msgId ?? newMsgId(),
      sentAt = sentAt ?? _nowMs();

  final String msgId;

  /// Sender's clock, ms since epoch.
  final int sentAt;

  String get type;
  Map<String, Object?> payloadJson();

  Map<String, Object?> toJson() => {
    'v': protocolVersion,
    'type': type,
    'msgId': msgId,
    'sentAt': sentAt,
    'payload': payloadJson(),
  };

  String encode() => jsonEncode(toJson());

  @override
  String toString() => '$type ${jsonEncode(payloadJson())}';
}

/// Wearable → phone.
sealed class WearableMessage implements LinkMessage {}

/// Phone → wearable.
sealed class PhoneMessage implements LinkMessage {}

/// Wearable status block (STATUS payload and HELLO_OK.status).
class WearableStatus {
  const WearableStatus({
    required this.battery,
    required this.bufferCount,
    required this.bufferCapacity,
    required this.bufferFull,
    required this.firmware,
    required this.deviceNowMs,
    required this.hapticsOn,
  });

  final int battery;
  final int bufferCount;
  final int bufferCapacity;
  final bool bufferFull;
  final String firmware;
  final int deviceNowMs;
  final bool hapticsOn;

  factory WearableStatus.fromJson(Map<String, Object?> j) => WearableStatus(
    battery: _int(j, 'battery'),
    bufferCount: _int(j, 'bufferCount'),
    bufferCapacity: _int(j, 'bufferCapacity'),
    bufferFull: _bool(j, 'bufferFull'),
    firmware: _str(j, 'firmware'),
    deviceNowMs: _int(j, 'deviceNowMs'),
    hapticsOn: _bool(j, 'hapticsOn'),
  );

  Map<String, Object?> toJson() => {
    'battery': battery,
    'bufferCount': bufferCount,
    'bufferCapacity': bufferCapacity,
    'bufferFull': bufferFull,
    'firmware': firmware,
    'deviceNowMs': deviceNowMs,
    'hapticsOn': hapticsOn,
  };

  @override
  bool operator ==(Object other) =>
      other is WearableStatus &&
      other.battery == battery &&
      other.bufferCount == bufferCount &&
      other.bufferCapacity == bufferCapacity &&
      other.bufferFull == bufferFull &&
      other.firmware == firmware &&
      other.deviceNowMs == deviceNowMs &&
      other.hapticsOn == hapticsOn;

  @override
  int get hashCode => Object.hash(
    battery,
    bufferCount,
    bufferCapacity,
    bufferFull,
    firmware,
    deviceNowMs,
    hapticsOn,
  );
}

// ---------------------------------------------------------------------------
// Wearable → phone
// ---------------------------------------------------------------------------

final class AdvertMsg extends LinkMessage implements WearableMessage {
  AdvertMsg({
    required this.deviceId,
    required this.name,
    required this.firmware,
    required this.battery,
    required this.bonded,
    required this.epoch,
    this.protocolVersionField = protocolVersion,
    super.msgId,
    super.sentAt,
  });
  final String deviceId;
  final String name;
  final String firmware;
  final int protocolVersionField;
  final int battery;
  final bool bonded;
  final int epoch;

  @override
  String get type => 'ADVERT';
  @override
  Map<String, Object?> payloadJson() => {
    'deviceId': deviceId,
    'name': name,
    'firmware': firmware,
    'protocolVersion': protocolVersionField,
    'battery': battery,
    'bonded': bonded,
    'epoch': epoch,
  };
}

final class ChallengeMsg extends LinkMessage implements WearableMessage {
  ChallengeMsg({required this.nonce, super.msgId, super.sentAt});

  /// 16 random bytes, base64.
  final String nonce;
  @override
  String get type => 'CHALLENGE';
  @override
  Map<String, Object?> payloadJson() => {'nonce': nonce};
}

final class PairOkMsg extends LinkMessage implements WearableMessage {
  PairOkMsg({required this.bondKey, super.msgId, super.sentAt});

  /// 32 random bytes, base64.
  final String bondKey;
  @override
  String get type => 'PAIR_OK';
  @override
  Map<String, Object?> payloadJson() => {'bondKey': bondKey};
}

final class HelloOkMsg extends LinkMessage implements WearableMessage {
  HelloOkMsg({
    required this.deviceNowMs,
    required this.status,
    super.msgId,
    super.sentAt,
  });
  final int deviceNowMs;
  final WearableStatus status;
  @override
  String get type => 'HELLO_OK';
  @override
  Map<String, Object?> payloadJson() => {
    'deviceNowMs': deviceNowMs,
    'status': status.toJson(),
  };
}

final class EventMsg extends LinkMessage implements WearableMessage {
  EventMsg({
    required this.eventId,
    required this.epoch,
    required this.seq,
    required this.deviceTimeMs,
    this.kind = 'change_detected',
    super.msgId,
    super.sentAt,
  });
  final String eventId;
  final int epoch;
  final int seq;
  final int deviceTimeMs;
  final String kind;
  @override
  String get type => 'EVENT';
  @override
  Map<String, Object?> payloadJson() => {
    'eventId': eventId,
    'epoch': epoch,
    'seq': seq,
    'deviceTimeMs': deviceTimeMs,
    'kind': kind,
  };
}

final class SyncDoneMsg extends LinkMessage implements WearableMessage {
  SyncDoneMsg({required this.lastSeq, super.msgId, super.sentAt});
  final int lastSeq;
  @override
  String get type => 'SYNC_DONE';
  @override
  Map<String, Object?> payloadJson() => {'lastSeq': lastSeq};
}

final class AckOkMsg extends LinkMessage implements WearableMessage {
  AckOkMsg({required this.freed, super.msgId, super.sentAt});
  final int freed;
  @override
  String get type => 'ACK_OK';
  @override
  Map<String, Object?> payloadJson() => {'freed': freed};
}

final class StatusMsg extends LinkMessage implements WearableMessage {
  StatusMsg({required this.status, super.msgId, super.sentAt});
  final WearableStatus status;
  @override
  String get type => 'STATUS';
  @override
  Map<String, Object?> payloadJson() => status.toJson();
}

final class ErrorMsg extends LinkMessage implements WearableMessage {
  ErrorMsg({
    required this.code,
    required this.message,
    super.msgId,
    super.sentAt,
  });
  final String code;
  final String message;
  @override
  String get type => 'ERROR';
  @override
  Map<String, Object?> payloadJson() => {'code': code, 'message': message};
}

// ---------------------------------------------------------------------------
// Phone → wearable
// ---------------------------------------------------------------------------

final class PairRequestMsg extends LinkMessage implements PhoneMessage {
  PairRequestMsg({required this.participantId, super.msgId, super.sentAt});
  final String participantId;
  @override
  String get type => 'PAIR_REQUEST';
  @override
  Map<String, Object?> payloadJson() => {'participantId': participantId};
}

final class HelloMsg extends LinkMessage implements PhoneMessage {
  HelloMsg({
    required this.participantId,
    required this.proof,
    super.msgId,
    super.sentAt,
  });
  final String participantId;

  /// base64(HMAC-SHA256(key = bondKey bytes, message = nonce bytes)).
  final String proof;
  @override
  String get type => 'HELLO';
  @override
  Map<String, Object?> payloadJson() => {
    'participantId': participantId,
    'proof': proof,
  };
}

final class TimeSetMsg extends LinkMessage implements PhoneMessage {
  TimeSetMsg({required this.phoneNowMs, super.msgId, super.sentAt});
  final int phoneNowMs;
  @override
  String get type => 'TIME_SET';
  @override
  Map<String, Object?> payloadJson() => {'phoneNowMs': phoneNowMs};
}

final class ReqSinceMsg extends LinkMessage implements PhoneMessage {
  ReqSinceMsg({
    required this.afterSeq,
    required this.epoch,
    super.msgId,
    super.sentAt,
  });
  final int afterSeq;
  final int epoch;
  @override
  String get type => 'REQ_SINCE';
  @override
  Map<String, Object?> payloadJson() => {'afterSeq': afterSeq, 'epoch': epoch};
}

final class AckMsg extends LinkMessage implements PhoneMessage {
  AckMsg({
    required this.upToSeq,
    required this.epoch,
    super.msgId,
    super.sentAt,
  });
  final int upToSeq;
  final int epoch;
  @override
  String get type => 'ACK';
  @override
  Map<String, Object?> payloadJson() => {'upToSeq': upToSeq, 'epoch': epoch};
}

final class StatusReqMsg extends LinkMessage implements PhoneMessage {
  StatusReqMsg({super.msgId, super.sentAt});
  @override
  String get type => 'STATUS_REQ';
  @override
  Map<String, Object?> payloadJson() => const {};
}

// ---------------------------------------------------------------------------
// Both directions
// ---------------------------------------------------------------------------

final class PingMsg extends LinkMessage
    implements WearableMessage, PhoneMessage {
  PingMsg({super.msgId, super.sentAt});
  @override
  String get type => 'PING';
  @override
  Map<String, Object?> payloadJson() => const {};
}

final class PongMsg extends LinkMessage
    implements WearableMessage, PhoneMessage {
  PongMsg({super.msgId, super.sentAt});
  @override
  String get type => 'PONG';
  @override
  Map<String, Object?> payloadJson() => const {};
}

// ---------------------------------------------------------------------------
// Decoding
// ---------------------------------------------------------------------------

/// Decodes a frame received by the phone. Throws [ProtocolException] with
/// BAD_VERSION / UNKNOWN_TYPE / BAD_PAYLOAD — callers log it and carry on
/// (§4.1: "never crash").
WearableMessage decodeWearableMessage(String raw) {
  final env = _envelope(raw);
  final p = env.payload;
  final id = env.msgId;
  final at = env.sentAt;
  return switch (env.type) {
    'ADVERT' => AdvertMsg(
      deviceId: _str(p, 'deviceId'),
      name: _str(p, 'name'),
      firmware: _str(p, 'firmware'),
      protocolVersionField: _int(p, 'protocolVersion'),
      battery: _int(p, 'battery'),
      bonded: _bool(p, 'bonded'),
      epoch: _int(p, 'epoch'),
      msgId: id,
      sentAt: at,
    ),
    'CHALLENGE' => ChallengeMsg(nonce: _str(p, 'nonce'), msgId: id, sentAt: at),
    'PAIR_OK' => PairOkMsg(bondKey: _str(p, 'bondKey'), msgId: id, sentAt: at),
    'HELLO_OK' => HelloOkMsg(
      deviceNowMs: _int(p, 'deviceNowMs'),
      status: WearableStatus.fromJson(_map(p, 'status')),
      msgId: id,
      sentAt: at,
    ),
    'EVENT' => EventMsg(
      eventId: _str(p, 'eventId'),
      epoch: _int(p, 'epoch'),
      seq: _int(p, 'seq'),
      deviceTimeMs: _int(p, 'deviceTimeMs'),
      kind: _str(p, 'kind'),
      msgId: id,
      sentAt: at,
    ),
    'SYNC_DONE' => SyncDoneMsg(
      lastSeq: _int(p, 'lastSeq'),
      msgId: id,
      sentAt: at,
    ),
    'ACK_OK' => AckOkMsg(freed: _int(p, 'freed'), msgId: id, sentAt: at),
    'STATUS' => StatusMsg(
      status: WearableStatus.fromJson(p),
      msgId: id,
      sentAt: at,
    ),
    'ERROR' => ErrorMsg(
      code: _str(p, 'code'),
      message: _str(p, 'message'),
      msgId: id,
      sentAt: at,
    ),
    'PING' => PingMsg(msgId: id, sentAt: at),
    'PONG' => PongMsg(msgId: id, sentAt: at),
    _ => throw ProtocolException(
      ProtocolErrorCode.unknownType,
      'Unknown wearable message type ${env.type}',
    ),
  };
}

/// Decodes a frame received by the wearable (used by SimTransport).
PhoneMessage decodePhoneMessage(String raw) {
  final env = _envelope(raw);
  final p = env.payload;
  final id = env.msgId;
  final at = env.sentAt;
  return switch (env.type) {
    'PAIR_REQUEST' => PairRequestMsg(
      participantId: _str(p, 'participantId'),
      msgId: id,
      sentAt: at,
    ),
    'HELLO' => HelloMsg(
      participantId: _str(p, 'participantId'),
      proof: _str(p, 'proof'),
      msgId: id,
      sentAt: at,
    ),
    'TIME_SET' => TimeSetMsg(
      phoneNowMs: _int(p, 'phoneNowMs'),
      msgId: id,
      sentAt: at,
    ),
    'REQ_SINCE' => ReqSinceMsg(
      afterSeq: _int(p, 'afterSeq'),
      epoch: _int(p, 'epoch'),
      msgId: id,
      sentAt: at,
    ),
    'ACK' => AckMsg(
      upToSeq: _int(p, 'upToSeq'),
      epoch: _int(p, 'epoch'),
      msgId: id,
      sentAt: at,
    ),
    'STATUS_REQ' => StatusReqMsg(msgId: id, sentAt: at),
    'PING' => PingMsg(msgId: id, sentAt: at),
    'PONG' => PongMsg(msgId: id, sentAt: at),
    _ => throw ProtocolException(
      ProtocolErrorCode.unknownType,
      'Unknown phone message type ${env.type}',
    ),
  };
}

typedef _Env = ({
  String type,
  String msgId,
  int sentAt,
  Map<String, Object?> payload,
});

_Env _envelope(String raw) {
  final Object? decoded;
  try {
    decoded = jsonDecode(raw);
  } on FormatException catch (e) {
    throw ProtocolException(
      ProtocolErrorCode.badPayload,
      'Not JSON: ${e.message}',
    );
  }
  if (decoded is! Map<String, Object?>) {
    throw const ProtocolException(
      ProtocolErrorCode.badPayload,
      'Frame is not an object',
    );
  }
  if (decoded['v'] != protocolVersion) {
    throw ProtocolException(
      ProtocolErrorCode.badVersion,
      'Unsupported protocol version ${decoded['v']}',
    );
  }
  final type = decoded['type'];
  if (type is! String) {
    throw const ProtocolException(ProtocolErrorCode.badPayload, 'Missing type');
  }
  return (
    type: type,
    msgId: _str(decoded, 'msgId'),
    sentAt: _int(decoded, 'sentAt'),
    payload: _map(decoded, 'payload'),
  );
}

String _str(Map<String, Object?> j, String k) {
  final v = j[k];
  if (v is String) return v;
  throw ProtocolException(
    ProtocolErrorCode.badPayload,
    '"$k" must be a string',
  );
}

int _int(Map<String, Object?> j, String k) {
  final v = j[k];
  if (v is int) return v;
  if (v is double && v == v.roundToDouble()) return v.toInt();
  throw ProtocolException(
    ProtocolErrorCode.badPayload,
    '"$k" must be an integer',
  );
}

bool _bool(Map<String, Object?> j, String k) {
  final v = j[k];
  if (v is bool) return v;
  throw ProtocolException(
    ProtocolErrorCode.badPayload,
    '"$k" must be a boolean',
  );
}

Map<String, Object?> _map(Map<String, Object?> j, String k) {
  final v = j[k];
  if (v is Map<String, Object?>) return v;
  throw ProtocolException(
    ProtocolErrorCode.badPayload,
    '"$k" must be an object',
  );
}
