/**
 * Walks the phone side of the link against a running wearable (`npm run dev` first):
 *   connect → ADVERT/CHALLENGE → PAIR_REQUEST → PAIR_OK → reconnect → HELLO → HELLO_OK →
 *   TIME_SET → REQ_SINCE → EVENT… → SYNC_DONE → ACK → ACK_OK
 * It uses a throwaway participant id and will replace any existing bond on the wearable,
 * so press "Reset wearable" afterwards if you need a clean device for the demo.
 *
 *   npm run walkthrough              (ws://localhost:8787)
 *   WEARABLE_URL=ws://host:8787 npm run walkthrough
 */
import { randomUUID } from 'node:crypto';
import WebSocket from 'ws';
import { computeProof } from '../src/wearable.js';

const BASE = process.env.WEARABLE_URL ?? 'ws://localhost:8787';
type Msg = { type: string; payload: any };

function open(): Promise<{ ws: WebSocket; next: (type?: string) => Promise<Msg>; send: (t: string, p: object) => void }> {
  const ws = new WebSocket(`${BASE}/link`);
  const queue: Msg[] = [];
  const waiters: ((m: Msg) => void)[] = [];
  ws.on('message', (d) => {
    const m = JSON.parse(d.toString()) as Msg;
    if (m.type === 'PING') return ws.send(JSON.stringify({ v: 1, type: 'PONG', msgId: randomUUID(), sentAt: Date.now(), payload: {} }));
    console.log(`  ← ${m.type} ${JSON.stringify(m.payload)}`);
    const w = waiters.shift();
    if (w) w(m); else queue.push(m);
  });
  const nextAny = () => queue.length ? Promise.resolve(queue.shift()!) : new Promise<Msg>((r, j) => {
    const t = setTimeout(() => j(new Error('timeout')), 3000);
    waiters.push((m) => { clearTimeout(t); r(m); });
  });
  const next = async (type?: string) => {
    for (;;) {
      const m = await nextAny();
      if (!type || m.type === type) return m;
    }
  };
  const send = (type: string, payload: object) => {
    console.log(`  → ${type} ${JSON.stringify(payload)}`);
    ws.send(JSON.stringify({ v: 1, type, msgId: randomUUID(), sentAt: Date.now(), payload }));
  };
  return new Promise((resolve, reject) => {
    ws.once('open', () => resolve({ ws, next, send }));
    ws.once('error', reject);
  });
}

const participantId = `P-WALK${Math.floor(Math.random() * 1e4)}`;

console.log('1. pair');
const a = await open();
await a.next('ADVERT');
await a.next('CHALLENGE');
a.send('PAIR_REQUEST', { participantId });
const { bondKey } = (await a.next('PAIR_OK')).payload;
await new Promise((r) => { a.ws.once('close', r); a.ws.close(); });

console.log('2. reconnect with HELLO');
const b = await open();
const advert = await b.next('ADVERT');
const { nonce } = (await b.next('CHALLENGE')).payload;
b.send('HELLO', { participantId, proof: computeProof(bondKey, nonce) });
const hello = await b.next();
if (hello.type !== 'HELLO_OK') throw new Error(`expected HELLO_OK, got ${hello.type}`);

console.log('3. catch up');
b.send('TIME_SET', { phoneNowMs: Date.now() });
b.send('REQ_SINCE', { afterSeq: 0, epoch: advert.payload.epoch });
const seqs: number[] = [];
for (;;) {
  const m = await b.next();
  if (m.type === 'EVENT') seqs.push(m.payload.seq);
  if (m.type === 'SYNC_DONE') break;
}
console.log(`   received ${seqs.length} events: [${seqs.join(', ')}]`);
const upTo = seqs.length ? Math.max(...seqs) : 0;
b.send('ACK', { upToSeq: upTo, epoch: advert.payload.epoch });
const ackOk = await b.next('ACK_OK');
console.log(`OK: walkthrough complete · freed ${ackOk.payload.freed}`);
b.ws.close();
