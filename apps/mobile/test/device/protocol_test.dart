import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:onda_pilot/features/device/data/ble_transport.dart';
import 'package:onda_pilot/features/device/domain/messages.dart';
import 'package:onda_pilot/features/device/domain/proof.dart';

/// The Dart codec must agree with packages/protocol (the Node wearable's
/// source of truth): every example decodes and re-encodes to the same JSON.
void main() {
  final examplesDir = Directory('../../packages/protocol/examples');
  final uuidV4 = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
  );

  group('packages/protocol examples round-trip', () {
    final files = examplesDir.existsSync()
        ? (examplesDir
              .listSync()
              .whereType<File>()
              .where((f) => f.path.endsWith('.json'))
              .toList()
            ..sort((a, b) => a.path.compareTo(b.path)))
        : <File>[];

    test(
      'examples are present',
      () => expect(files.length, greaterThanOrEqualTo(10)),
    );

    for (final f in files) {
      test(f.uri.pathSegments.last, () {
        final raw = f.readAsStringSync();
        final json = jsonDecode(raw) as Map<String, Object?>;
        const phoneTypes = {
          'PAIR_REQUEST',
          'HELLO',
          'TIME_SET',
          'REQ_SINCE',
          'ACK',
          'STATUS_REQ',
        };
        final LinkMessage m = phoneTypes.contains(json['type'])
            ? decodePhoneMessage(raw)
            : decodeWearableMessage(raw);
        expect(m.type, json['type']);
        expect(m.toJson(), json);
      });
    }
  });

  group('envelope', () {
    test('new messages get v=1, a uuid v4 msgId and sentAt', () {
      final m = ReqSinceMsg(afterSeq: 3, epoch: 1);
      final j = jsonDecode(m.encode()) as Map<String, Object?>;
      expect(j['v'], 1);
      expect(j['msgId'], matches(uuidV4));
      expect(j['sentAt'], isA<int>());
      expect(j['payload'], {'afterSeq': 3, 'epoch': 1});
    });

    test('PING/PONG decode in both directions', () {
      final ping = PingMsg().encode();
      expect(decodeWearableMessage(ping), isA<PingMsg>());
      expect(decodePhoneMessage(ping), isA<PingMsg>());
      expect(decodeWearableMessage(PongMsg().encode()), isA<PongMsg>());
    });

    String frame(Object? v, String type, Map<String, Object?> payload) =>
        jsonEncode({
          'v': v,
          'type': type,
          'msgId': '00000000-0000-4000-8000-000000000001',
          'sentAt': 1,
          'payload': payload,
        });

    test('other version → BAD_VERSION', () {
      expect(
        () => decodeWearableMessage(frame(2, 'PING', {})),
        throwsA(
          isA<ProtocolException>().having((e) => e.code, 'code', 'BAD_VERSION'),
        ),
      );
    });

    test(
      'unknown type → UNKNOWN_TYPE (and a phone type is unknown to the phone)',
      () {
        expect(
          () => decodeWearableMessage(frame(1, 'FLY', {})),
          throwsA(
            isA<ProtocolException>().having(
              (e) => e.code,
              'code',
              'UNKNOWN_TYPE',
            ),
          ),
        );
        expect(
          () => decodeWearableMessage(
            frame(1, 'ACK', {'upToSeq': 1, 'epoch': 1}),
          ),
          throwsA(
            isA<ProtocolException>().having(
              (e) => e.code,
              'code',
              'UNKNOWN_TYPE',
            ),
          ),
        );
      },
    );

    test('bad payload / not JSON → BAD_PAYLOAD', () {
      expect(
        () => decodeWearableMessage(frame(1, 'EVENT', {'eventId': 'x'})),
        throwsA(
          isA<ProtocolException>().having((e) => e.code, 'code', 'BAD_PAYLOAD'),
        ),
      );
      expect(
        () => decodeWearableMessage('not json'),
        throwsA(
          isA<ProtocolException>().having((e) => e.code, 'code', 'BAD_PAYLOAD'),
        ),
      );
      expect(
        () => decodeWearableMessage('[1,2]'),
        throwsA(
          isA<ProtocolException>().having((e) => e.code, 'code', 'BAD_PAYLOAD'),
        ),
      );
    });
  });

  group('HELLO proof', () {
    test('matches the Node wearable test vector', () {
      expect(
        helloProof(
          bondKeyB64: 'AAECAwQFBgcICQoLDA0ODxAREhMUFRYXGBkaGxwdHh8=',
          nonceB64: 'oKGio6SlpqeoqaqrrK2urw==',
        ),
        'sUiXJ7JgKg4EfLI3WApMeVqvkCPFvGsLhlx/oX4KI2c=',
      );
    });

    test('depends on both key and nonce', () {
      const key = 'AAECAwQFBgcICQoLDA0ODxAREhMUFRYXGBkaGxwdHh8=';
      final a = helloProof(
        bondKeyB64: key,
        nonceB64: base64Encode(List.filled(16, 1)),
      );
      final b = helloProof(
        bondKeyB64: key,
        nonceB64: base64Encode(List.filled(16, 2)),
      );
      expect(a, isNot(b));
    });
  });

  test('BleTransport is a stub pointing to §4.3', () {
    expect(
      () => BleTransport().scan(),
      throwsA(
        isA<UnimplementedError>().having(
          (e) => e.message,
          'message',
          contains('§4.3'),
        ),
      ),
    );
    expect(
      () => BleTransport().connect('VW-01'),
      throwsA(isA<UnimplementedError>()),
    );
  });
}
