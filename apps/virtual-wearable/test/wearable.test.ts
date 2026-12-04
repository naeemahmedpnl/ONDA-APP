import { afterEach, describe, expect, it } from 'vitest';
import { createHmac } from 'node:crypto';
import { mkdtempSync, rmSync, readFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { Wearable, computeProof, CLOSE, SILENCE_LIMIT_MS } from '../src/wearable.js';
import { FileStore, MemoryStore } from '../src/store.js';
import { FakePhone, helloPhone, makeWearable, pairedPhone } from './helpers.js';

const made: Wearable[] = [];
function setup(opts: Parameters<typeof makeWearable>[0] = {}) {
  const r = makeWearable(opts);
  made.push(r.w);
  return r;
}
afterEach(() => {
  made.splice(0).forEach((w) => w.dispose());
});

const b64Bytes = (s: string) => Buffer.from(s, 'base64').length;

// ------------------------------------------------------------------ connect + pairing

describe('connect and pairing (§4.2)', () => {
  it('sends ADVERT then a 16-byte CHALLENGE on connect', () => {
    const { w } = setup();
    const phone = new FakePhone(w);
    expect(phone.connect()).toBe(true);
    expect(phone.types()).toEqual(['ADVERT', 'CHALLENGE']);
    expect(phone.ofType('ADVERT')[0]).toEqual({
      deviceId: 'VW-01', name: 'ONDA+ wearable (virtual)', firmware: '0.4.1',
      protocolVersion: 1, battery: 82, bonded: false, epoch: 1,
    });
    expect(b64Bytes(phone.nonce)).toBe(16);
    for (const f of phone.frames) expect(f.v).toBe(1);
  });

  it('PAIR_REQUEST → PAIR_OK with a 32-byte bond key, stores the bond and links the phone', () => {
    const { w } = setup();
    const { phone, bondKey } = pairedPhone(w, 'P-7F3A9C');
    expect(b64Bytes(bondKey)).toBe(32);
    expect(w.state.bond).toEqual({ participantId: 'P-7F3A9C', bondKey });
    expect(w.isLinked).toBe(true);
    expect(phone.types()).toEqual(['ADVERT', 'CHALLENGE', 'PAIR_OK', 'STATUS']);
  });

  it('HELLO with the right proof → HELLO_OK {deviceNowMs, status}', () => {
    const { w } = setup();
    const { phone: first, bondKey, participantId } = pairedPhone(w);
    w.disconnectPhone(first);
    const phone = new FakePhone(w);
    phone.connect();
    expect(phone.ofType('ADVERT')[0].bonded).toBe(true);
    // Independent computation of the documented convention: HMAC over the decoded bytes.
    const proof = createHmac('sha256', Buffer.from(bondKey, 'base64')).update(Buffer.from(phone.nonce, 'base64')).digest('base64');
    phone.sendMsg('HELLO', { participantId, proof });
    const ok = phone.ofType('HELLO_OK')[0];
    expect(ok).toBeDefined();
    expect(ok.status).toMatchObject({ battery: 82, bufferCount: 0, bufferCapacity: 20, bufferFull: false, firmware: '0.4.1', hapticsOn: true });
    expect(w.isLinked).toBe(true);
  });

  it('computeProof matches a fixed known-answer vector', () => {
    expect(computeProof('AAECAwQFBgcICQoLDA0ODxAREhMUFRYXGBkaGxwdHh8=', 'oKGio6SlpqeoqaqrrK2urw=='))
      .toBe('sUiXJ7JgKg4EfLI3WApMeVqvkCPFvGsLhlx/oX4KI2c=');
  });

  it('HELLO with a wrong proof → ERROR NOT_BONDED and close', () => {
    const { w } = setup();
    const { phone: first, participantId } = pairedPhone(w);
    w.disconnectPhone(first);
    const phone = new FakePhone(w);
    phone.connect();
    phone.sendMsg('HELLO', { participantId, proof: computeProof(Buffer.alloc(32, 7).toString('base64'), phone.nonce) });
    expect(phone.ofType('ERROR')[0].code).toBe('NOT_BONDED');
    expect(phone.closed).toEqual({ code: CLOSE.POLICY, reason: 'not bonded' });
    expect(w.isLinked).toBe(false);
  });

  it('HELLO replaying a proof from an earlier connection fails (fresh nonce each time)', () => {
    const { w } = setup();
    const { phone: first, bondKey, participantId } = pairedPhone(w);
    const oldProof = computeProof(bondKey, first.nonce);
    w.disconnectPhone(first);
    const phone = new FakePhone(w);
    phone.connect();
    phone.sendMsg('HELLO', { participantId, proof: oldProof });
    expect(phone.ofType('ERROR')[0].code).toBe('NOT_BONDED');
  });

  it('HELLO when the wearable has no bond → NOT_BONDED', () => {
    const { w } = setup();
    const phone = new FakePhone(w);
    phone.connect();
    phone.sendMsg('HELLO', { participantId: 'P-X', proof: computeProof(Buffer.alloc(32).toString('base64'), phone.nonce) });
    expect(phone.ofType('ERROR')[0].code).toBe('NOT_BONDED');
    expect(phone.closed).not.toBeNull();
  });

  it('refuses data requests before HELLO, without closing', () => {
    const { w } = setup();
    w.simulate();
    const phone = new FakePhone(w);
    phone.connect();
    phone.sendMsg('REQ_SINCE', { afterSeq: 0, epoch: 1 });
    expect(phone.ofType('EVENT')).toHaveLength(0);
    expect(phone.ofType('ERROR')[0].code).toBe('NOT_BONDED');
    expect(phone.closed).toBeNull();
  });

  it('one phone at a time: a second connection gets ERROR and is closed', () => {
    const { w } = setup();
    pairedPhone(w);
    const second = new FakePhone(w);
    expect(second.connect()).toBe(false);
    expect(second.types()).toEqual(['ERROR']);
    expect(second.closed).toMatchObject({ code: CLOSE.TRY_AGAIN_LATER });
    expect(w.isLinked).toBe(true);
  });
});

// ------------------------------------------------------------------ protocol errors

describe('bad frames never crash the wearable (§4.1)', () => {
  it('wrong v → BAD_VERSION', () => {
    const { w } = setup();
    const phone = new FakePhone(w);
    phone.connect();
    phone.sendMsg('PING', {}, { v: 2 });
    expect(phone.ofType('ERROR')[0].code).toBe('BAD_VERSION');
  });

  it('unknown type → UNKNOWN_TYPE; wearable-only type from the phone → UNKNOWN_TYPE', () => {
    const { w } = setup();
    const phone = new FakePhone(w);
    phone.connect();
    phone.raw(JSON.stringify({ v: 1, type: 'FIRMWARE_UPDATE', msgId: '00000000-0000-4000-8000-000000000001', sentAt: 1, payload: {} }));
    phone.raw(JSON.stringify({ v: 1, type: 'EVENT', msgId: '00000000-0000-4000-8000-000000000002', sentAt: 1, payload: {} }));
    expect(phone.ofType('ERROR').map((e) => e.code)).toEqual(['UNKNOWN_TYPE', 'UNKNOWN_TYPE']);
  });

  it('schema violations and junk → BAD_PAYLOAD, link stays open', () => {
    const { w } = setup();
    const { phone } = pairedPhone(w);
    phone.clear();
    phone.raw('not json');
    phone.raw('[1,2]');
    phone.sendMsg('ACK', { upToSeq: -1, epoch: 1 });
    phone.raw(JSON.stringify({ v: 1, type: 'ACK', msgId: 'nope', sentAt: 1, payload: { upToSeq: 1, epoch: 1 } }));
    phone.raw(JSON.stringify({ v: 1, type: 'ACK', msgId: '00000000-0000-4000-8000-000000000003', sentAt: 1, payload: { upToSeq: 1, epoch: 1, extra: true } }));
    w.receive(phone, null); // binary frame
    expect(phone.ofType('ERROR').map((e) => e.code)).toEqual(Array(6).fill('BAD_PAYLOAD'));
    expect(phone.closed).toBeNull();
    expect(w.isLinked).toBe(true);
  });
});

// ------------------------------------------------------------------ buffer, REQ_SINCE, ACK

describe('buffer and sync (§5.2)', () => {
  it('buffers events while no phone is linked, status waiting, seq from 1', () => {
    const { w } = setup();
    w.simulate(); w.simulate(); w.simulate();
    expect(w.state.buffer.map((e) => [e.seq, e.status])).toEqual([[1, 'waiting'], [2, 'waiting'], [3, 'waiting']]);
    expect(new Set(w.state.buffer.map((e) => e.eventId)).size).toBe(3);
    expect(w.state.nextSeq).toBe(4);
  });

  it('sends a live EVENT when linked and marks it sent', () => {
    const { w } = setup();
    const { phone } = pairedPhone(w);
    phone.clear();
    w.simulate();
    expect(phone.ofType('EVENT')).toEqual([{ eventId: w.state.buffer[0].eventId, epoch: 1, seq: 1, deviceTimeMs: w.state.buffer[0].deviceTimeMs, kind: 'change_detected' }]);
    expect(w.state.buffer[0].status).toBe('sent');
    expect(phone.ofType('STATUS').at(-1)!.bufferCount).toBe(1);
  });

  it('REQ_SINCE returns seq > afterSeq in ascending order, then SYNC_DONE', () => {
    const { w } = setup();
    for (let i = 0; i < 5; i++) w.simulate();
    w.state.buffer.reverse(); // order in storage must not matter
    const { phone } = pairedPhone(w);
    phone.clear();
    phone.sendMsg('REQ_SINCE', { afterSeq: 2, epoch: 1 });
    expect(phone.types()).toEqual(['EVENT', 'EVENT', 'EVENT', 'SYNC_DONE']);
    expect(phone.ofType('EVENT').map((e) => e.seq)).toEqual([3, 4, 5]);
    expect(phone.ofType('SYNC_DONE')[0]).toEqual({ lastSeq: 5 });
    const statuses = Object.fromEntries(w.state.buffer.map((e) => [e.seq, e.status]));
    expect(statuses).toEqual({ 1: 'waiting', 2: 'waiting', 3: 'sent', 4: 'sent', 5: 'sent' });
  });

  it('REQ_SINCE for another epoch sends no events', () => {
    const { w } = setup();
    w.simulate();
    const { phone } = pairedPhone(w);
    phone.clear();
    phone.sendMsg('REQ_SINCE', { afterSeq: 0, epoch: 99 });
    expect(phone.types()).toEqual(['SYNC_DONE']);
  });

  it('ACK frees slots up to seq, replies ACK_OK {freed}, then STATUS', () => {
    const { w } = setup();
    for (let i = 0; i < 4; i++) w.simulate();
    const { phone } = pairedPhone(w);
    phone.sendMsg('REQ_SINCE', { afterSeq: 0, epoch: 1 });
    phone.clear();
    phone.sendMsg('ACK', { upToSeq: 3, epoch: 1 });
    expect(phone.types()).toEqual(['ACK_OK', 'STATUS']);
    expect(phone.ofType('ACK_OK')[0]).toEqual({ freed: 3 });
    expect(phone.ofType('STATUS')[0].bufferCount).toBe(1);
    expect(w.state.buffer.map((e) => e.seq)).toEqual([4]);
    expect(w.panelState().recentlyAcked.map((r) => r.seq)).toEqual([1, 2, 3]);
  });

  it('ACK for another epoch frees nothing', () => {
    const { w } = setup();
    w.simulate();
    const { phone } = pairedPhone(w);
    phone.clear();
    phone.sendMsg('ACK', { upToSeq: 10, epoch: 7 });
    expect(phone.ofType('ACK_OK')[0]).toEqual({ freed: 0 });
    expect(w.state.buffer).toHaveLength(1);
  });

  it('full buffer drops the new event, flags bufferFull; an ACK clears it', () => {
    const { w } = setup();
    for (let i = 0; i < 20; i++) w.simulate();
    expect(w.bufferFull).toBe(true);
    const before = structuredClone(w.state.buffer);
    let cues = 0;
    w.on('cue', () => cues++);
    w.simulate();
    expect(cues).toBe(0); // dropped events give no cue
    expect(w.state.buffer).toEqual(before);
    expect(w.state.nextSeq).toBe(21); // a dropped event never takes a seq, so no gaps appear
    expect(w.state.log.at(-1)).toMatchObject({ text: 'buffer full: event dropped', level: 'warn' });
    const { phone } = pairedPhone(w);
    expect(phone.ofType('STATUS')[0].bufferFull).toBe(true);
    phone.sendMsg('ACK', { upToSeq: 1, epoch: 1 });
    expect(w.bufferFull).toBe(false);
    expect(phone.ofType('STATUS').at(-1)!.bufferFull).toBe(false);
  });
});

// ------------------------------------------------------------------ persistence

describe('persistence (§5.1)', () => {
  it('saves after every change', () => {
    const store = new MemoryStore();
    const { w } = setup({ store });
    const n = store.saves;
    w.simulate();
    expect(store.saves).toBeGreaterThan(n);
    expect(store.saved!.buffer).toHaveLength(1);
  });

  it('survives a restart: buffer, bond, epoch, nextSeq, settings', () => {
    const dir = mkdtempSync(join(tmpdir(), 'vw-'));
    try {
      const path = join(dir, 'data', 'wearable-state.json');
      const { w: a } = setup({ store: new FileStore(path) });
      const { bondKey } = pairedPhone(a, 'P-PERSIST');
      a.simulate(); a.simulate(); a.simulate();
      a.setBattery(40);
      a.setClockOffset(-7_200_000);
      a.setInRange(false);
      a.dispose();
      const onDisk = JSON.parse(readFileSync(path, 'utf8'));
      expect(onDisk.buffer).toHaveLength(3);

      const { w: b } = setup({ store: new FileStore(path) });
      expect(b.state.buffer).toEqual(a.state.buffer);
      expect(b.state.nextSeq).toBe(4);
      expect(b.state.epoch).toBe(1);
      expect(b.state.bond).toEqual({ participantId: 'P-PERSIST', bondKey });
      expect(b.state.battery).toBe(40);
      expect(b.state.clockOffsetMs).toBe(-7_200_000);
      expect(b.state.inRange).toBe(false);
      // and the restarted wearable keeps counting from where it left off
      b.setInRange(true);
      b.simulate();
      expect(b.state.buffer.at(-1)!.seq).toBe(4);
      // the bond still authenticates after restart
      const phone = helloPhone(b, 'P-PERSIST', bondKey);
      expect(phone.ofType('HELLO_OK')).toHaveLength(1);
    } finally {
      rmSync(dir, { recursive: true, force: true });
    }
  });

  it('keeps only the last 200 log lines', () => {
    const { w } = setup();
    for (let i = 0; i < 260; i++) w.setBattery(i % 2 ? 50 : 51);
    expect(w.state.log).toHaveLength(200);
  });
});

// ------------------------------------------------------------------ the 9 controls

describe('scenario controls (§5.3)', () => {
  it('1. Simulate a detected change: creates an event and emits a cue', () => {
    const { w } = setup();
    const cues: number[] = [];
    w.on('cue', ({ seq }) => cues.push(seq));
    expect(w.control({ cmd: 'simulate' })).toBeNull();
    expect(w.state.buffer).toHaveLength(1);
    expect(cues).toEqual([1]);
  });

  it('2. In range OFF closes the phone with 4000 and refuses new phones until ON', () => {
    const { w } = setup();
    const { phone, bondKey, participantId } = pairedPhone(w);
    w.control({ cmd: 'setInRange', args: { value: false } });
    expect(phone.closed).toEqual({ code: 4000, reason: 'out of range' });
    expect(w.isLinked).toBe(false);
    const retry = new FakePhone(w);
    expect(retry.connect()).toBe(false);
    expect(retry.frames).toHaveLength(0);
    expect(retry.closed).toMatchObject({ code: 4000 });
    // events keep buffering while away
    w.simulate(); w.simulate();
    expect(w.state.buffer.every((e) => e.status === 'waiting')).toBe(true);
    w.control({ cmd: 'setInRange', args: { value: true } });
    const back = helloPhone(w, participantId, bondKey);
    expect(back.ofType('HELLO_OK')).toHaveLength(1);
  });

  it('3. Battery updates the value and sends STATUS', () => {
    const { w } = setup();
    const { phone } = pairedPhone(w);
    phone.clear();
    w.control({ cmd: 'setBattery', args: { value: 12 } });
    expect(w.state.battery).toBe(12);
    expect(phone.ofType('STATUS')).toHaveLength(1);
    expect(phone.ofType('STATUS')[0].battery).toBe(12);
    expect(w.control({ cmd: 'setBattery', args: { value: 140 } })).toMatch(/0–100/);
    expect(w.state.battery).toBe(12);
  });

  it('4. Clock offset shifts new events and deviceNowMs, not old events', () => {
    let now = 1_764_590_000_000;
    const { w } = setup({ now: () => now });
    w.simulate();
    expect(w.state.buffer[0].deviceTimeMs).toBe(now);
    const { phone, bondKey, participantId } = pairedPhone(w);
    phone.clear();
    w.control({ cmd: 'setClockOffset', args: { value: -7_200_000 } });
    expect(phone.ofType('STATUS')[0].deviceNowMs).toBe(now - 7_200_000);
    now += 1000;
    w.simulate();
    expect(w.state.buffer[0].deviceTimeMs).toBe(now - 1000);
    expect(w.state.buffer[1].deviceTimeMs).toBe(now - 7_200_000);
    w.disconnectPhone(phone);
    const again = helloPhone(w, participantId, bondKey);
    expect(again.ofType('HELLO_OK')[0].deviceNowMs).toBe(now - 7_200_000);
    w.control({ cmd: 'setClockOffset', args: { value: 7_200_000 } });
    expect(w.deviceNow()).toBe(now + 7_200_000);
    expect(w.control({ cmd: 'setClockOffset', args: { value: 5 } })).toMatch(/setClockOffset/);
  });

  it('5. Fill buffer creates events until full and sends none live', () => {
    const { w } = setup();
    w.simulate();
    const { phone } = pairedPhone(w);
    phone.clear();
    w.control({ cmd: 'fillBuffer' });
    expect(w.state.buffer).toHaveLength(20);
    expect(w.state.buffer.map((e) => e.seq)).toEqual(Array.from({ length: 20 }, (_, i) => i + 1));
    expect(phone.ofType('EVENT')).toHaveLength(0);
    expect(phone.ofType('STATUS').at(-1)).toMatchObject({ bufferCount: 20, bufferFull: true });
  });

  it('6. Send duplicate re-sends the last EVENT with the same eventId', () => {
    const { w } = setup();
    const { phone } = pairedPhone(w);
    w.simulate();
    w.control({ cmd: 'sendDuplicate' });
    const events = phone.ofType('EVENT');
    expect(events).toHaveLength(2);
    expect(events[1]).toEqual(events[0]);
    expect(w.state.buffer).toHaveLength(1);
  });

  it('7. Send out of order creates 2 events and sends n+1 before n', () => {
    const { w } = setup();
    w.simulate();
    const { phone } = pairedPhone(w);
    phone.clear();
    w.control({ cmd: 'sendOutOfOrder' });
    expect(phone.ofType('EVENT').map((e) => e.seq)).toEqual([3, 2]);
    expect(w.state.buffer.map((e) => e.seq)).toEqual([1, 2, 3]);
  });

  it('8. Drop link mid-sync: next REQ_SINCE sends half the batch then drops the link', () => {
    const { w } = setup();
    for (let i = 0; i < 5; i++) w.simulate();
    const { phone, bondKey, participantId } = pairedPhone(w);
    w.control({ cmd: 'dropLinkMidSync' });
    expect(w.panelState().dropMidSyncArmed).toBe(true);
    phone.clear();
    phone.sendMsg('REQ_SINCE', { afterSeq: 0, epoch: 1 });
    expect(phone.ofType('EVENT').map((e) => e.seq)).toEqual([1, 2, 3]);
    expect(phone.ofType('SYNC_DONE')).toHaveLength(0);
    expect(phone.closed).toBe('terminated');
    expect(w.isLinked).toBe(false);
    expect(w.state.buffer).toHaveLength(5); // nothing freed without an ACK
    // reconnect: the wearable resends everything un-ACKed and the drop is disarmed
    const again = helloPhone(w, participantId, bondKey);
    again.sendMsg('REQ_SINCE', { afterSeq: 0, epoch: 1 });
    expect(again.ofType('EVENT').map((e) => e.seq)).toEqual([1, 2, 3, 4, 5]);
    expect(again.ofType('SYNC_DONE')).toEqual([{ lastSeq: 5 }]);
  });

  it('9. Reset clears buffer and bond, epoch+1, nextSeq=1, and closes the link', () => {
    const { w } = setup();
    const { phone } = pairedPhone(w);
    w.simulate(); w.simulate();
    w.control({ cmd: 'reset' });
    expect(w.state.buffer).toEqual([]);
    expect(w.state.bond).toBeNull();
    expect(w.state.epoch).toBe(2);
    expect(w.state.nextSeq).toBe(1);
    expect(phone.closed).toMatchObject({ code: CLOSE.RESTART });
    const fresh = new FakePhone(w);
    fresh.connect();
    expect(fresh.ofType('ADVERT')[0]).toMatchObject({ bonded: false, epoch: 2 });
    w.simulate();
    expect(w.state.buffer[0].seq).toBe(1);
  });

  it('rejects unknown or malformed commands without throwing', () => {
    const { w } = setup();
    expect(w.control({ cmd: 'selfDestruct' })).toMatch(/Unknown command/);
    expect(w.control(null)).toMatch(/object/);
    expect(w.control({ cmd: 'setInRange', args: { value: 'yes' } })).toMatch(/boolean/);
  });
});

// ------------------------------------------------------------------ keep-alive

describe('PING/PONG and STATUS timers (§4.2)', () => {
  it('answers PING with PONG and sends PING on tick', () => {
    const { w } = setup();
    const { phone } = pairedPhone(w);
    phone.clear();
    phone.sendMsg('PING', {});
    w.tickPing();
    expect(phone.types()).toEqual(['PONG', 'PING']);
  });

  it('periodic STATUS goes to a linked phone', () => {
    const { w } = setup();
    const { phone } = pairedPhone(w);
    phone.clear();
    w.tickStatus();
    expect(phone.types()).toEqual(['STATUS']);
  });

  it('30 s of silence drops the link; any frame resets the timer', () => {
    let now = 1_000_000;
    const { w } = setup({ now: () => now });
    const { phone } = pairedPhone(w);
    now += SILENCE_LIMIT_MS - 1;
    w.checkSilence();
    expect(phone.closed).toBeNull();
    phone.sendMsg('PONG', {});
    now += SILENCE_LIMIT_MS - 1;
    w.checkSilence();
    expect(phone.closed).toBeNull();
    now += 1;
    w.checkSilence();
    expect(phone.closed).toBe('terminated');
    expect(w.isLinked).toBe(false);
  });

  it('TIME_SET is logged and does not change the wearable clock', () => {
    const { w } = setup();
    w.setClockOffset(-7_200_000);
    const { phone } = pairedPhone(w);
    phone.sendMsg('TIME_SET', { phoneNowMs: Date.now() });
    expect(w.state.clockOffsetMs).toBe(-7_200_000);
    expect(w.state.log.some((l) => l.dir === 'in' && l.text.startsWith('TIME_SET'))).toBe(true);
  });
});
