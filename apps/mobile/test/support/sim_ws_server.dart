import 'dart:async';
import 'dart:io';

import 'package:onda_pilot/features/device/data/sim_transport.dart';

/// Serves a [VirtualWearableSim] on `ws://127.0.0.1:<port>/link`, so the real
/// WebSocketTransport can be tested without Node. Out of range behaves like
/// the Node wearable: the socket is accepted, then closed with 4000.
class SimWsServer {
  SimWsServer._(this.sim, this._server);

  final VirtualWearableSim sim;
  final HttpServer _server;

  static Future<SimWsServer> start(VirtualWearableSim sim) async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final s = SimWsServer._(sim, server);
    server.listen(s._onRequest);
    return s;
  }

  Uri get uri => Uri.parse('ws://127.0.0.1:${_server.port}/link');

  Future<void> _onRequest(HttpRequest req) async {
    if (req.uri.path != '/link' ||
        !WebSocketTransformer.isUpgradeRequest(req)) {
      req.response.statusCode = HttpStatus.notFound;
      await req.response.close();
      return;
    }
    final ws = await WebSocketTransformer.upgrade(req);
    final conn = _WsConn(ws);
    if (!sim.acceptPhone(conn)) return;
    ws.listen((data) {
      if (data is String) sim.receiveFrame(conn, data);
    }, onDone: () => sim.phoneDisconnected(conn));
  }

  Future<void> stop() => _server.close(force: true);
}

class _WsConn implements SimPhoneConnection {
  _WsConn(this.ws);
  final WebSocket ws;
  @override
  void deliver(String frame) => ws.add(frame);
  @override
  void closeFromWearable(int code, String reason) =>
      unawaited(ws.close(code == 1006 ? 4999 : code, reason)); // 1006 can't be sent
}
