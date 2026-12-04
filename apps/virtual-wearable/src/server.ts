/**
 * Socket layer: an express app on one HTTP server with two WebSocket endpoints.
 *   /link    — the phone (stands in for the Bluetooth GATT link)
 *   /control — the React panel ({cmd,args} in; {type:"STATE"|"CUE"|"ERROR"} out)
 * All behaviour lives in `Wearable`; this file only adapts sockets to it.
 */
import { createServer as createHttpServer, type Server } from 'node:http';
import type { AddressInfo } from 'node:net';
import express from 'express';
import { WebSocketServer, WebSocket, type RawData } from 'ws';
import { Wearable, type PhoneConn } from './wearable.js';
import { FileStore, type StateStore } from './store.js';
import type { ControlPush } from './shared.js';

export type ServerOptions = {
  port: number;
  host?: string;
  store?: StateStore;
  statePath?: string;
  /** Tests turn the 10 s / 30 s timers off and drive them by hand. */
  timers?: boolean;
};

export type RunningServer = {
  wearable: Wearable;
  http: Server;
  port: number;
  close(): Promise<void>;
};

export async function startServer(opts: ServerOptions): Promise<RunningServer> {
  const store = opts.store ?? new FileStore(opts.statePath ?? 'data/wearable-state.json');
  const wearable = new Wearable({ store });

  const app = express();
  app.get('/health', (_req, res) => {
    res.json({ ok: true, deviceId: wearable.state.deviceId, name: wearable.state.name });
  });

  const http = createHttpServer(app);
  // 64 KiB is far above any protocol frame; it stops a runaway client from exhausting memory.
  const linkWss = new WebSocketServer({ noServer: true, maxPayload: 64 * 1024 });
  const controlWss = new WebSocketServer({ noServer: true, maxPayload: 64 * 1024 });

  http.on('upgrade', (req, socket, head) => {
    const path = new URL(req.url ?? '/', 'http://localhost').pathname;
    const target = path === '/link' ? linkWss : path === '/control' ? controlWss : null;
    if (!target) {
      socket.destroy();
      return;
    }
    target.handleUpgrade(req, socket, head, (ws) => target.emit('connection', ws, req));
  });

  linkWss.on('connection', (ws: WebSocket) => {
    const conn: PhoneConn = {
      send: (frame) => {
        if (ws.readyState === WebSocket.OPEN) ws.send(frame);
      },
      close: (code, reason) => ws.close(code, reason),
      terminate: () => ws.terminate(),
    };
    ws.on('message', (data: RawData, isBinary: boolean) => {
      wearable.receive(conn, isBinary ? null : data.toString('utf8'));
    });
    ws.on('close', (code) => wearable.disconnectPhone(conn, code));
    ws.on('error', () => wearable.disconnectPhone(conn));
    wearable.connectPhone(conn);
  });

  const push = (ws: WebSocket, msg: ControlPush) => {
    if (ws.readyState === WebSocket.OPEN) ws.send(JSON.stringify(msg));
  };
  const broadcast = (msg: ControlPush) => controlWss.clients.forEach((c) => push(c, msg));

  controlWss.on('connection', (ws: WebSocket) => {
    push(ws, { type: 'STATE', state: wearable.panelState() });
    ws.on('message', (data: RawData) => {
      let input: unknown;
      try {
        input = JSON.parse(data.toString('utf8'));
      } catch {
        push(ws, { type: 'ERROR', message: 'Control messages must be JSON {cmd, args}' });
        return;
      }
      try {
        const err = wearable.control(input);
        if (err) push(ws, { type: 'ERROR', message: err });
      } catch (e) {
        push(ws, { type: 'ERROR', message: `Command failed: ${(e as Error).message}` });
      }
    });
    ws.on('error', () => {});
  });

  wearable.on('state', (state) => broadcast({ type: 'STATE', state }));
  wearable.on('cue', ({ seq }) => broadcast({ type: 'CUE', seq }));
  if (opts.timers !== false) wearable.startTimers();

  await new Promise<void>((resolve, reject) => {
    http.once('error', reject);
    // No host by default = dual-stack (::), so both ws://localhost→::1 and →127.0.0.1 work.
    if (opts.host) http.listen(opts.port, opts.host, () => resolve());
    else http.listen(opts.port, () => resolve());
  });
  const port = (http.address() as AddressInfo).port;

  return {
    wearable,
    http,
    port,
    close: async () => {
      wearable.dispose();
      for (const c of [...linkWss.clients, ...controlWss.clients]) c.terminate();
      linkWss.close();
      controlWss.close();
      await new Promise<void>((resolve) => http.close(() => resolve()));
    },
  };
}
