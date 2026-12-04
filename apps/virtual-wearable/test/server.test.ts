/**
 * End-to-end over real WebSockets: the full phone flow from CLAUDE.md §2 steps 1–3, plus the
 * panel control channel.
 */
import { afterEach, beforeEach, describe, expect, it } from 'vitest';
import { randomUUID } from 'node:crypto';
import WebSocket from 'ws';
import { startServer, type RunningServer } from '../src/server.js';
import { MemoryStore } from '../src/store.js';
import { computeProof } from '../src/wearable.js';

type Msg = { v: number; type: string; payload: any };

/** A tiny phone client that queues incoming frames so tests can await them in order. */
class Client {
  ws: WebSocket;
  private queue: Msg[] = [];
  private waiters: ((m: Msg) => void)[] = [];
  closed: Promise<number>;

  constructor(url: string) {
    this.ws = new WebSocket(url);
    this.ws.on('message', (d) => {
      const m = JSON.parse(d.toString());
      const w = this.waiters.shift();
      if (w) w(m);
      else this.queue.push(m);
    });
    this.closed = new Promise((r) => this.ws.on('close', (code) => r(code)));
  }
  next(): Promise<Msg> {
    const m = this.queue.shift();
    if (m) return Promise.resolve(m);
    return new Promise((resolve, reject) => {
      const t = setTimeout(() => reject(new Error('timed out waiting for a frame')), 2000);
      this.waiters.push((x) => {
        clearTimeout(t);
        resolve(x);
      });
    });
  }
  async nextOf(type: string): Promise<Msg> {
    for (;;) {
      const m = await this.next();
      if (m.type === type) return m;
    }
  }
  send(type: string, payload: object) {
    this.ws.send(JSON.stringify({ v: 1, type, msgId: randomUUID(), sentAt: Date.now(), payload }));
  }
}

let server: RunningServer;
let url: string;
beforeEach(async () => {
  server = await startServer({ port: 0, store: new MemoryStore(), timers: false });
  url = `ws://127.0.0.1:${server.port}`;
});
afterEach(async () => {
  await server.close();
});

describe('phone link over WebSocket', () => {
  it('walks pair → HELLO → REQ_SINCE → EVENTs → SYNC_DONE → ACK → ACK_OK', async () => {
    // pair
    const a = new Client(`${url}/link`);
    expect((await a.next()).type).toBe('ADVERT');
    expect((await a.next()).type).toBe('CHALLENGE');
    a.send('PAIR_REQUEST', { participantId: 'P-E2E001' });
    const { bondKey } = (await a.nextOf('PAIR_OK')).payload;
    a.ws.close();
    await a.closed;

    // three changes while the phone is away
    for (let i = 0; i < 3; i++) server.wearable.simulate();

    // reconnect with HELLO
    const b = new Client(`${url}/link`);
    const advert = await b.next();
    expect(advert.payload).toMatchObject({ bonded: true, epoch: 1 });
    const { nonce } = (await b.next()).payload;
    b.send('HELLO', { participantId: 'P-E2E001', proof: computeProof(bondKey, nonce) });
    const hello = await b.next();
    expect(hello.type).toBe('HELLO_OK');
    expect(hello.payload.status.bufferCount).toBe(3);

    b.send('TIME_SET', { phoneNowMs: Date.now() });
    b.send('REQ_SINCE', { afterSeq: 0, epoch: 1 });
    const seqs = [(await b.next()).payload.seq, (await b.next()).payload.seq, (await b.next()).payload.seq];
    expect(seqs).toEqual([1, 2, 3]);
    expect(await b.next()).toMatchObject({ type: 'SYNC_DONE', payload: { lastSeq: 3 } });

    b.send('ACK', { upToSeq: 3, epoch: 1 });
    expect(await b.next()).toMatchObject({ type: 'ACK_OK', payload: { freed: 3 } });
    expect(await b.next()).toMatchObject({ type: 'STATUS', payload: { bufferCount: 0 } });

    // live event while linked
    server.wearable.simulate();
    expect(await b.next()).toMatchObject({ type: 'EVENT', payload: { seq: 4 } });
    b.ws.close();
  });

  it('In range OFF closes the socket with 4000 and refuses reconnects', async () => {
    const a = new Client(`${url}/link`);
    await a.next();
    server.wearable.setInRange(false);
    expect(await a.closed).toBe(4000);
    const b = new Client(`${url}/link`);
    expect(await b.closed).toBe(4000);
  });

  it('a second phone gets ERROR and is closed', async () => {
    const a = new Client(`${url}/link`);
    await a.next();
    const b = new Client(`${url}/link`);
    expect((await b.next()).type).toBe('ERROR');
    expect(await b.closed).toBe(1013);
    a.ws.close();
  });

  it('bad frames get ERROR codes and the server keeps running', async () => {
    const a = new Client(`${url}/link`);
    await a.next(); await a.next();
    a.ws.send('{{{');
    expect((await a.next()).payload.code).toBe('BAD_PAYLOAD');
    a.ws.send(JSON.stringify({ v: 9, type: 'PING', msgId: randomUUID(), sentAt: 1, payload: {} }));
    expect((await a.next()).payload.code).toBe('BAD_VERSION');
    a.ws.send(JSON.stringify({ v: 1, type: 'NOPE', msgId: randomUUID(), sentAt: 1, payload: {} }));
    expect((await a.next()).payload.code).toBe('UNKNOWN_TYPE');
    a.send('PING', {});
    expect((await a.next()).type).toBe('PONG');
    a.ws.close();
  });
});

describe('panel control channel', () => {
  it('pushes STATE on connect and on every change, and CUE on simulate', async () => {
    const panel = new Client(`${url}/control`);
    const first = await panel.next();
    expect(first.type).toBe('STATE');
    panel.ws.send(JSON.stringify({ cmd: 'simulate' }));
    const seen: string[] = [];
    let state: any;
    while (!state || seen.indexOf('CUE') < 0) {
      const m: any = await panel.next();
      seen.push(m.type);
      if (m.type === 'STATE') state = m.state;
    }
    expect(state.buffer).toHaveLength(1);
    panel.ws.send(JSON.stringify({ cmd: 'nope' }));
    expect((await panel.nextOf('ERROR')) as any).toMatchObject({ message: expect.stringMatching(/Unknown command/) });
    panel.ws.close();
  });
});
