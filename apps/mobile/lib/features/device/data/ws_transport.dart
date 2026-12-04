import 'dart:async';

import 'package:web_socket_channel/web_socket_channel.dart';

import '../domain/messages.dart';
import '../domain/transport.dart';

/// Opens a raw channel; injectable for tests.
typedef ChannelConnector = WebSocketChannel Function(Uri uri);

/// The demo transport: JSON frames over `ws://localhost:8787/link` stand in for
/// the Bluetooth GATT characteristics (§4.3).
///
/// `scan()` opens the socket and yields the wearable's ADVERT. That socket is
/// then kept for a short while and handed to the next `connect()` for the same
/// device, because the wearable accepts only one phone at a time (§5.2) and a
/// close/re-open race would get the second socket rejected.
class WebSocketTransport implements DeviceTransport {
  WebSocketTransport(
    this.uri, {
    ChannelConnector? connector,
    this.connectTimeout = const Duration(seconds: 5),
    this.pendingTtl = const Duration(seconds: 30),
  }) : _connector = connector ?? WebSocketChannel.connect;

  final Uri uri;
  final ChannelConnector _connector;
  final Duration connectTimeout;
  final Duration pendingTtl;

  WebSocketLink? _pending;
  String? _pendingDeviceId;
  Timer? _pendingTimer;

  @override
  Stream<DeviceAdvert> scan({
    Duration timeout = const Duration(seconds: 10),
  }) async* {
    _dropPending();
    final link = await _open(timeout);
    final AdvertMsg advert;
    try {
      advert = await link.firstAdvert.timeout(timeout);
    } on Object {
      await link.close();
      throw const TransportException('No wearable found');
    }
    _pending = link;
    _pendingDeviceId = advert.deviceId;
    _pendingTimer = Timer(pendingTtl, _dropPending);
    yield DeviceAdvert.fromMessage(advert);
  }

  @override
  Future<DeviceLink> connect(String deviceId) async {
    final pending = _pending;
    if (pending != null && _pendingDeviceId == deviceId && !pending.isClosed) {
      _pendingTimer?.cancel();
      _pending = null;
      _pendingDeviceId = null;
      return pending;
    }
    _dropPending();
    final link = await _open(connectTimeout);
    try {
      final advert = await link.firstAdvert.timeout(connectTimeout);
      if (advert.deviceId != deviceId) {
        await link.close();
        throw TransportException(
          'Expected $deviceId, found ${advert.deviceId}',
        );
      }
    } on TransportException {
      rethrow;
    } on Object {
      await link.close();
      throw TransportException(
        'Wearable did not answer',
        closeCode: link.closeCode,
      );
    }
    return link;
  }

  Future<WebSocketLink> _open(Duration timeout) async {
    final WebSocketChannel channel;
    try {
      channel = _connector(uri);
      await channel.ready.timeout(timeout);
    } on Object catch (e) {
      throw TransportException('Cannot reach the wearable at $uri ($e)');
    }
    return WebSocketLink(channel);
  }

  void _dropPending() {
    _pendingTimer?.cancel();
    _pendingTimer = null;
    final p = _pending;
    _pending = null;
    _pendingDeviceId = null;
    if (p != null) unawaited(p.close());
  }
}

/// One WebSocket = one link. Frames are decoded here; undecodable frames are
/// surfaced as stream errors (never crash, §4.1).
class WebSocketLink implements DeviceLink {
  WebSocketLink(this._channel) {
    _stateCtrl.add(const LinkState.open());
    _sub = _channel.stream.listen(
      (data) {
        if (data is! String) {
          _msgCtrl.addError(
            const ProtocolException(
              ProtocolErrorCode.badPayload,
              'Binary frame',
            ),
          );
          return;
        }
        try {
          final m = decodeWearableMessage(data);
          if (m is AdvertMsg && !_advert.isCompleted) _advert.complete(m);
          _msgCtrl.add(m);
        } on ProtocolException catch (e) {
          _msgCtrl.addError(e);
        }
      },
      onError: (Object e) => _finish(reason: '$e'),
      onDone: () =>
          _finish(code: _channel.closeCode, reason: _channel.closeReason),
      cancelOnError: false,
    );
  }

  final WebSocketChannel _channel;
  late final StreamSubscription<dynamic> _sub;
  final _msgCtrl = StreamController<WearableMessage>();
  final _stateCtrl = StreamController<LinkState>();
  final _advert = Completer<AdvertMsg>();
  bool _closed = false;
  int? closeCode;

  bool get isClosed => _closed;

  /// Completes with the first ADVERT the wearable sends after connect.
  Future<AdvertMsg> get firstAdvert => _advert.future;

  @override
  Stream<WearableMessage> get messages => _msgCtrl.stream;

  @override
  Stream<LinkState> get state => _stateCtrl.stream;

  @override
  Future<void> send(PhoneMessage m) async {
    if (_closed) throw const TransportException('Link is closed');
    _channel.sink.add(m.encode());
  }

  @override
  Future<void> close() async {
    if (_closed) return;
    _finish(code: 1000, reason: 'phone closed');
    // Don't wait for the closing handshake; the link is already finished.
    unawaited(
      _channel.sink.close(1000, 'phone closed').catchError((Object _) {}),
    );
  }

  void _finish({int? code, String? reason}) {
    if (_closed) return;
    _closed = true;
    closeCode = code;
    if (!_advert.isCompleted) {
      _advert.completeError(
        TransportException('Closed before ADVERT', closeCode: code),
      );
      _advert.future.ignore();
    }
    unawaited(_sub.cancel());
    // Report "closed" only after every frame received before the close has
    // been delivered, so the listener never drops a frame that arrived first.
    unawaited(
      _msgCtrl.close().whenComplete(() {
        _stateCtrl.add(LinkState.closed(code: code, reason: reason));
        unawaited(_stateCtrl.close());
      }),
    );
  }
}
