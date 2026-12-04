/**
 * The virtual wearable's behaviour (CLAUDE.md §4 and §5), kept free of sockets so it can be
 * unit-tested with fake connections. `server.ts` only moves bytes between real WebSockets and
 * this class.
 *
 * It mirrors what the real ONDA+ firmware would do over Bluetooth:
 *  - it notices changes and buffers them with a per-epoch sequence number whether or not a phone
 *    is around ("works on its own");
 *  - the phone catches up by sequence number (REQ_SINCE) and frees slots only by ACKing after it
 *    has committed the events, so a phone crash never loses data;
 *  - pairing/auth is a challenge–response over a shared bond key (BLE LE Secure Connections will
 *    replace it, see §4.3).
 */
import { EventEmitter } from 'node:events';
import { createHmac, randomBytes as nodeRandomBytes, randomUUID, timingSafeEqual } from 'node:crypto';
import {
  CLOSE_OUT_OF_RANGE,
  envelope,
  type Envelope,
  type ErrorCode,
  type MessageType,
  type PayloadMap,
  type PhoneMessageType,
  type WearableStatus,
} from '@onda/protocol';
import { parsePhoneFrame } from './validate.js';
import { normalise, type StateStore } from './store.js';
import {
  CLOCK_OFFSETS,
  type AckedRow,
  type BufferedEvent,
  type LogLine,
  type PanelState,
  type WearableState,
} from './shared.js';

export const PING_EVERY_MS = 10_000;
export const STATUS_EVERY_MS = 30_000;
export const SILENCE_LIMIT_MS = 30_000;
export const ACKED_VISIBLE_MS = 2_000;
const LOG_LIMIT = 200;

/** Close codes. 4000 comes from the spec; the rest are standard WebSocket codes. */
export const CLOSE = {
  OUT_OF_RANGE: CLOSE_OUT_OF_RANGE, // 4000 — phone treats this as "out of range" (§6.4)
  POLICY: 1008, // wrong HELLO proof / not bonded
  TRY_AGAIN_LATER: 1013, // another phone already holds the link
  RESTART: 1012, // wearable was reset: phone must reconnect and read the new ADVERT/epoch
} as const;

/** The minimal surface the wearable needs from a phone connection. */
export interface PhoneConn {
  send(frame: string): void;
  close(code: number, reason: string): void;
  /** Abrupt loss with no close frame, like a Bluetooth link dropping. */
  terminate(): void;
}

type PhoneSession = {
  conn: PhoneConn;
  nonce: Buffer; // this connection's CHALLENGE; HELLO must prove the bond key over it
  linked: boolean; // true only after a valid HELLO or a PAIR_OK on this connection
  participantId: string | null;
  lastHeardAt: number;
  lastStatusKey: string | null; // last STATUS sent, minus deviceNowMs, for "STATUS on change"
};

export interface WearableDeps {
  store: StateStore;
  now?: () => number;
  uuid?: () => string;
  randomBytes?: (n: number) => Buffer;
}

export type WearableEvents = {
  state: [PanelState];
  cue: [{ seq: number }];
};

const hhmmss = (ms: number) => new Date(ms).toLocaleTimeString('en-GB', { hour12: false });

/**
 * HELLO proof, byte-exact (the Flutter app must match this):
 *
 *   key     = base64-decode(bondKey)   → the 32 raw bytes issued in PAIR_OK
 *   message = base64-decode(nonce)     → the 16 raw bytes sent in this connection's CHALLENGE
 *   proof   = base64-encode(HMAC-SHA256(key, message))   → 32 bytes → 44 chars, standard
 *             base64 alphabet (RFC 4648 §4, "+/"), with "=" padding
 *
 * We HMAC the decoded bytes, not the base64 text, so the result does not depend on how either
 * side formats base64. Dart: `base64Encode(Hmac(sha256, base64Decode(bondKey)).convert(base64Decode(nonce)).bytes)`.
 */
export function computeProof(bondKeyB64: string, nonceB64: string): string {
  return createHmac('sha256', Buffer.from(bondKeyB64, 'base64'))
    .update(Buffer.from(nonceB64, 'base64'))
    .digest('base64');
}

export class Wearable extends EventEmitter<WearableEvents> {
  state: WearableState;
  private phone: PhoneSession | null = null;
  private recentlyAcked: AckedRow[] = [];
  private dropMidSyncArmed = false;
  private lastSentEvent: PayloadMap['EVENT'] | null = null;
  private refusalLogged = false;
  private timers: NodeJS.Timeout[] = [];
  private readonly store: StateStore;
  private readonly now: () => number;
  private readonly uuid: () => string;
  private readonly randomBytes: (n: number) => Buffer;

  constructor(deps: WearableDeps) {
    super();
    this.store = deps.store;
    this.now = deps.now ?? Date.now;
    this.uuid = deps.uuid ?? randomUUID;
    this.randomBytes = deps.randomBytes ?? nodeRandomBytes;
    const loaded = this.store.load();
    this.state = normalise(loaded);
    if (!loaded) this.info('virtual wearable VW-01 started with a fresh state');
    else this.info(`virtual wearable VW-01 restarted · ${this.state.buffer.length} events in buffer · epoch ${this.state.epoch}`);
    this.commit();
  }

  // ---------------------------------------------------------------- derived values

  /** The wearable's own clock. Its offset is what the phone's time correction (§6.5) removes. */
  deviceNow(): number {
    return this.now() + this.state.clockOffsetMs;
  }

  /** Full = no free slot. Computed so Fill buffer, a drop and an ACK all keep it right. */
  get bufferFull(): boolean {
    return this.state.buffer.length >= this.state.bufferCapacity;
  }

  status(): WearableStatus {
    const s = this.state;
    return {
      battery: s.battery,
      bufferCount: s.buffer.length,
      bufferCapacity: s.bufferCapacity,
      bufferFull: this.bufferFull,
      firmware: s.firmware,
      deviceNowMs: this.deviceNow(),
      hapticsOn: s.hapticsOn,
    };
  }

  get isLinked(): boolean {
    return !!this.phone?.linked;
  }

  panelState(): PanelState {
    return {
      ...structuredClone(this.state),
      bufferFull: this.bufferFull,
      deviceNowMs: this.deviceNow(),
      phone: {
        connected: !!this.phone,
        linked: this.isLinked,
        participantId: this.phone?.participantId ?? null,
      },
      recentlyAcked: [...this.recentlyAcked],
      dropMidSyncArmed: this.dropMidSyncArmed,
    };
  }

  // ---------------------------------------------------------------- bookkeeping

  private log(dir: LogLine['dir'], text: string, level?: LogLine['level']) {
    const line: LogLine = { at: this.now(), dir, text };
    if (level) line.level = level;
    this.state.log.push(line);
    if (this.state.log.length > LOG_LIMIT) this.state.log.splice(0, this.state.log.length - LOG_LIMIT);
  }
  private info(text: string, level?: LogLine['level']) {
    this.log('info', text, level);
  }

  /** Persist after every change (§5.1) and push the new state to the panel. */
  private commit() {
    this.store.save(this.state);
    this.emit('state', this.panelState());
  }

  // ---------------------------------------------------------------- sending

  /** Send one frame to the connected phone. `logText: null` = don't log (PING/PONG, periodic STATUS). */
  private send<T extends MessageType>(type: T, payload: PayloadMap[T], logText?: string | null) {
    const p = this.phone;
    if (!p) return;
    // sentAt is the sender's clock (§4.1); for the wearable that is its (possibly wrong) device clock.
    const frame: Envelope<T> = envelope(type, payload, this.uuid(), this.deviceNow());
    p.conn.send(JSON.stringify(frame));
    if (logText !== null) this.log('out', logText ?? type);
  }

  private sendError(code: ErrorCode, message: string) {
    this.send('ERROR', { code, message }, `ERROR ${code}: ${message}`);
  }

  private sendStatus(opts: { force?: boolean; log?: boolean } = {}) {
    const p = this.phone;
    if (!p?.linked) return;
    const st = this.status();
    const { deviceNowMs: _ignored, ...rest } = st;
    const key = JSON.stringify(rest);
    if (!opts.force && key === p.lastStatusKey) return;
    p.lastStatusKey = key;
    this.send('STATUS', st, opts.log === false ? null : `STATUS battery ${st.battery}% · buffer ${st.bufferCount}/${st.bufferCapacity}${st.bufferFull ? ' · full' : ''}`);
  }

  private eventPayload(ev: BufferedEvent): PayloadMap['EVENT'] {
    return { eventId: ev.eventId, epoch: this.state.epoch, seq: ev.seq, deviceTimeMs: ev.deviceTimeMs, kind: 'change_detected' };
  }

  /** Send an EVENT and mark it sent. Caller logs (so catch-up batches log as one line). */
  private sendEvent(ev: BufferedEvent) {
    const payload = this.eventPayload(ev);
    this.send('EVENT', payload, null);
    ev.status = 'sent';
    this.lastSentEvent = payload;
  }

  /** Close the phone link from our side and forget the session immediately. */
  private dropPhone(how: { code: number; reason: string } | 'terminate') {
    const p = this.phone;
    if (!p) return;
    this.phone = null;
    if (how === 'terminate') p.conn.terminate();
    else p.conn.close(how.code, how.reason);
  }

  // ---------------------------------------------------------------- events

  /**
   * Create one buffered event, or drop it if every slot holds an un-ACKed event.
   * Dropping the newest is the demo policy (§5.2); ONDA+ decides the real one.
   */
  private createEvent(): BufferedEvent | null {
    if (this.bufferFull) {
      this.info('buffer full: event dropped', 'warn');
      return null;
    }
    const ev: BufferedEvent = {
      eventId: this.uuid(),
      seq: this.state.nextSeq++,
      deviceTimeMs: this.deviceNow(),
      status: 'waiting',
    };
    this.state.buffer.push(ev);
    return ev;
  }

  // ---------------------------------------------------------------- phone link

  /**
   * A phone opened `/link`. Returns false if it was refused (and already closed).
   * On accept we send ADVERT then a fresh CHALLENGE, like a BLE device advertising and then
   * asking the central to authenticate.
   */
  connectPhone(conn: PhoneConn): boolean {
    if (!this.state.inRange) {
      // Out of range: the phone can't "see" us. Close with 4000 so it shows "Phone not nearby".
      // Log only the first refusal; the phone retries every 3–15 s.
      if (!this.refusalLogged) {
        this.info('phone tried to connect while out of range: refused', 'warn');
        this.refusalLogged = true;
        this.commit();
      }
      conn.close(CLOSE.OUT_OF_RANGE, 'out of range');
      return false;
    }
    if (this.phone) {
      // One phone at a time (§5.2). The protocol has no "busy" code; see docs/OPEN_QUESTIONS.md.
      const frame = envelope('ERROR', { code: 'NOT_BONDED', message: 'Another phone is already connected to VW-01 (one phone at a time)' }, this.uuid(), this.deviceNow());
      conn.send(JSON.stringify(frame));
      conn.close(CLOSE.TRY_AGAIN_LATER, 'another phone is connected');
      this.info('second phone refused: one phone at a time', 'warn');
      this.commit();
      return false;
    }
    const nonce = this.randomBytes(16);
    this.phone = { conn, nonce, linked: false, participantId: null, lastHeardAt: this.now(), lastStatusKey: null };
    this.info('phone connected');
    const s = this.state;
    this.send('ADVERT', {
      deviceId: s.deviceId,
      name: s.name,
      firmware: s.firmware,
      protocolVersion: 1,
      battery: s.battery,
      bonded: s.bond !== null,
      epoch: s.epoch,
    }, `ADVERT ${s.deviceId} · epoch ${s.epoch} · ${s.bond ? 'bonded' : 'not bonded'}`);
    this.send('CHALLENGE', { nonce: nonce.toString('base64') }, 'CHALLENGE (16-byte nonce)');
    this.commit();
    return true;
  }

  /** The socket closed (from either side). Ignore sockets that were refused or already dropped. */
  disconnectPhone(conn: PhoneConn, code?: number) {
    if (this.phone?.conn !== conn) return;
    this.phone = null;
    this.info(`phone disconnected${code ? ` (code ${code})` : ''}`, 'warn');
    this.commit();
  }

  /** One raw text frame from the phone. Never throws: bad input becomes an ERROR frame. */
  receive(conn: PhoneConn, raw: string | null) {
    const p = this.phone;
    if (!p || p.conn !== conn) return; // late frame from a socket we already dropped
    p.lastHeardAt = this.now();
    try {
      if (raw === null) {
        this.sendError('BAD_PAYLOAD', 'Binary frames are not supported; send JSON text');
      } else {
        const parsed = parsePhoneFrame(raw);
        if (!parsed.ok) {
          this.log('in', `invalid frame (${parsed.code})`);
          this.sendError(parsed.code, parsed.message);
        } else {
          this.handle(p, parsed.msg);
        }
      }
    } catch (err) {
      // Defensive: a bug here must not take the wearable down mid-demo.
      this.info(`internal error handling frame: ${(err as Error).message}`, 'warn');
    }
    this.commit();
  }

  private handle(p: PhoneSession, msg: Envelope<PhoneMessageType>) {
    switch (msg.type) {
      case 'PING':
        this.send('PONG', {}, null);
        return;
      case 'PONG':
        return; // lastHeardAt already updated
      case 'PAIR_REQUEST':
        return this.onPairRequest(p, (msg as Envelope<'PAIR_REQUEST'>).payload);
      case 'HELLO':
        return this.onHello(p, (msg as Envelope<'HELLO'>).payload);
    }
    // Everything below needs an authenticated link: no data leaves the wearable before that.
    if (!p.linked) {
      this.log('in', `${msg.type} before HELLO`);
      this.sendError('NOT_BONDED', `Send HELLO (or pair) before ${msg.type}`);
      return;
    }
    switch (msg.type) {
      case 'TIME_SET': {
        const { phoneNowMs } = (msg as Envelope<'TIME_SET'>).payload;
        // Informational only: we deliberately keep our wrong clock so the phone's correction
        // can be demonstrated (§4.2).
        this.log('in', `TIME_SET from phone ${hhmmss(phoneNowMs)} (wearable clock unchanged)`);
        return;
      }
      case 'REQ_SINCE':
        return this.onReqSince((msg as Envelope<'REQ_SINCE'>).payload);
      case 'ACK':
        return this.onAck((msg as Envelope<'ACK'>).payload);
      case 'STATUS_REQ':
        this.log('in', 'STATUS_REQ');
        this.sendStatus({ force: true });
        return;
    }
  }

  private onPairRequest(p: PhoneSession, { participantId }: PayloadMap['PAIR_REQUEST']) {
    this.log('in', `PAIR_REQUEST from ${participantId}`);
    const prev = this.state.bond;
    const bondKey = this.randomBytes(32).toString('base64');
    this.state.bond = { participantId, bondKey };
    // Pairing again replaces the bond so a reinstalled demo app can pair without a Reset.
    if (prev && prev.participantId !== participantId) this.info(`previous bond (${prev.participantId}) replaced`, 'warn');
    p.linked = true;
    p.participantId = participantId;
    this.send('PAIR_OK', { bondKey }, 'PAIR_OK (32-byte bond key)');
    this.info(`paired with ${participantId} · bond stored · phone linked`, 'ok');
    // Screen 7 shows battery straight away, so give the phone a STATUS now.
    this.sendStatus({ force: true });
  }

  private onHello(p: PhoneSession, { participantId, proof }: PayloadMap['HELLO']) {
    this.log('in', `HELLO from ${participantId}`);
    const bond = this.state.bond;
    let ok = false;
    if (bond && bond.participantId === participantId) {
      const expected = Buffer.from(computeProof(bond.bondKey, p.nonce.toString('base64')), 'base64');
      const given = Buffer.from(proof, 'base64');
      ok = given.length === expected.length && timingSafeEqual(given, expected);
    }
    if (!ok) {
      const why = !bond ? 'this wearable has no bond' : bond.participantId !== participantId ? 'unknown participant' : 'wrong proof';
      this.sendError('NOT_BONDED', `HELLO rejected: ${why}`);
      this.info(`HELLO rejected (${why}): link closed`, 'warn');
      this.dropPhone({ code: CLOSE.POLICY, reason: 'not bonded' });
      return;
    }
    p.linked = true;
    p.participantId = participantId;
    const status = this.status();
    const { deviceNowMs: _i, ...rest } = status;
    p.lastStatusKey = JSON.stringify(rest);
    this.send('HELLO_OK', { deviceNowMs: status.deviceNowMs, status }, `HELLO_OK device time ${hhmmss(status.deviceNowMs)}`);
    this.info(`phone linked (${participantId})`, 'ok');
  }

  private onReqSince({ afterSeq, epoch }: PayloadMap['REQ_SINCE']) {
    this.log('in', `REQ_SINCE after seq ${afterSeq} · epoch ${epoch}`);
    let batch: BufferedEvent[] = [];
    if (epoch !== this.state.epoch) {
      // Sequence numbers from another epoch mean nothing now; the phone learns the current
      // epoch from ADVERT and must ask again with it.
      this.info(`REQ_SINCE for epoch ${epoch} ignored (current epoch ${this.state.epoch})`, 'warn');
    } else {
      batch = this.state.buffer.filter((e) => e.seq > afterSeq).sort((a, b) => a.seq - b.seq);
    }

    if (this.dropMidSyncArmed) {
      this.dropMidSyncArmed = false;
      const half = batch.slice(0, Math.ceil(batch.length / 2));
      half.forEach((e) => this.sendEvent(e));
      if (half.length) this.log('out', `EVENT seq ${half.map((e) => e.seq).join(', ')} (catch-up)`);
      this.info(`drop link mid-sync: sent ${half.length} of ${batch.length}, link closed`, 'warn');
      this.dropPhone('terminate');
      return;
    }

    batch.forEach((e) => this.sendEvent(e));
    if (batch.length) this.log('out', `EVENT seq ${batch.map((e) => e.seq).join(', ')} (catch-up)`);
    // lastSeq = newest seq this epoch has assigned, so the phone can tell it has everything.
    const lastSeq = this.state.nextSeq - 1;
    this.send('SYNC_DONE', { lastSeq }, `SYNC_DONE last seq ${lastSeq}`);
  }

  private onAck({ upToSeq, epoch }: PayloadMap['ACK']) {
    let freed = 0;
    if (epoch !== this.state.epoch) {
      this.log('in', `ACK up to seq ${upToSeq} · epoch ${epoch}`);
      this.info(`ACK for epoch ${epoch} ignored (current epoch ${this.state.epoch})`, 'warn');
    } else {
      // The phone only ACKs after committing, so these slots can be reused safely.
      const removed = this.state.buffer.filter((e) => e.seq <= upToSeq);
      this.state.buffer = this.state.buffer.filter((e) => e.seq > upToSeq);
      freed = removed.length;
      const at = this.now();
      this.recentlyAcked.push(...removed.map((e) => ({ eventId: e.eventId, seq: e.seq, deviceTimeMs: e.deviceTimeMs, ackedAt: at })));
      if (removed.length) this.schedulePruneAcked();
      this.log('in', `ACK up to seq ${upToSeq} · ${freed} slot${freed === 1 ? '' : 's'} freed`);
    }
    this.send('ACK_OK', { freed }, `ACK_OK freed ${freed}`);
    this.sendStatus({ force: true });
  }

  private schedulePruneAcked() {
    const t = setTimeout(() => {
      const cutoff = this.now() - ACKED_VISIBLE_MS;
      this.recentlyAcked = this.recentlyAcked.filter((r) => r.ackedAt > cutoff);
      this.timers = this.timers.filter((x) => x !== t);
      this.emit('state', this.panelState()); // transient list only: nothing to persist
    }, ACKED_VISIBLE_MS + 50);
    this.timers.push(t);
  }

  // ---------------------------------------------------------------- periodic work

  tickPing() {
    if (this.phone) this.send('PING', {}, null);
  }

  tickStatus() {
    this.sendStatus({ force: true, log: false });
  }

  /** 30 s with no frame at all from the phone = link lost (§4.2). */
  checkSilence() {
    const p = this.phone;
    if (p && this.now() - p.lastHeardAt >= SILENCE_LIMIT_MS) {
      this.info('link lost: nothing from the phone for 30 s', 'warn');
      this.dropPhone('terminate');
      this.commit();
    }
  }

  startTimers() {
    this.timers.push(
      setInterval(() => this.tickPing(), PING_EVERY_MS),
      setInterval(() => this.tickStatus(), STATUS_EVERY_MS),
      setInterval(() => this.checkSilence(), 1_000),
    );
  }

  dispose() {
    this.timers.forEach((t) => clearTimeout(t));
    this.timers = [];
  }

  // ---------------------------------------------------------------- panel controls (§5.3)

  /** Run one panel command. Returns an error message for bad input, otherwise null. */
  control(input: unknown): string | null {
    if (typeof input !== 'object' || input === null) return 'Command must be an object {cmd, args}';
    const { cmd, args } = input as { cmd?: unknown; args?: Record<string, unknown> };
    const value = args && typeof args === 'object' ? args.value : undefined;
    switch (cmd) {
      case 'simulate':
        this.simulate();
        break;
      case 'setInRange':
        if (typeof value !== 'boolean') return 'setInRange needs args.value: boolean';
        this.setInRange(value);
        break;
      case 'setBattery':
        if (typeof value !== 'number' || !Number.isFinite(value) || value < 0 || value > 100) return 'setBattery needs args.value: 0–100';
        this.setBattery(Math.round(value));
        break;
      case 'setClockOffset':
        if (typeof value !== 'number' || !(CLOCK_OFFSETS as readonly number[]).includes(value)) return 'setClockOffset needs args.value: 0, -7200000 or 7200000';
        this.setClockOffset(value);
        break;
      case 'fillBuffer':
        this.fillBuffer();
        break;
      case 'sendDuplicate':
        this.sendDuplicate();
        break;
      case 'sendOutOfOrder':
        this.sendOutOfOrder();
        break;
      case 'dropLinkMidSync':
        this.armDropMidSync();
        break;
      case 'reset':
        this.reset();
        break;
      default:
        return `Unknown command ${JSON.stringify(cmd)}`;
    }
    return null;
  }

  /** "Simulate a detected change" (§5.2). */
  simulate() {
    const ev = this.createEvent();
    if (ev) {
      this.info(`change detected · cue given · seq ${ev.seq} stored`, 'ok');
      this.emit('cue', { seq: ev.seq });
      if (this.isLinked) {
        this.sendEvent(ev);
        this.log('out', `EVENT seq ${ev.seq} (live)`);
      }
    }
    this.sendStatus();
    this.commit();
  }

  setInRange(on: boolean) {
    if (on === this.state.inRange) return;
    this.state.inRange = on;
    if (on) {
      this.refusalLogged = false;
      this.info('back in range of the phone', 'ok');
    } else {
      this.info(`phone out of range · holding ${this.state.buffer.length} events`, 'warn');
      this.dropPhone({ code: CLOSE.OUT_OF_RANGE, reason: 'out of range' });
    }
    this.commit();
  }

  setBattery(pct: number) {
    if (pct === this.state.battery) return;
    this.state.battery = pct;
    this.info(`battery set to ${pct}%`);
    this.sendStatus();
    this.commit();
  }

  setClockOffset(ms: number) {
    if (ms === this.state.clockOffsetMs) return;
    this.state.clockOffsetMs = ms;
    this.info(`clock offset: ${ms === 0 ? 'on time' : ms < 0 ? '2 h behind' : '2 h ahead'}`, ms === 0 ? undefined : 'warn');
    // deviceNowMs jumped, which the phone can't see in its change check, so force a STATUS.
    this.sendStatus({ force: true });
    this.commit();
  }

  /** Create events until the buffer is full. Nothing is sent live: these are "stored while away". */
  fillBuffer() {
    const created: BufferedEvent[] = [];
    while (!this.bufferFull) created.push(this.createEvent()!);
    if (created.length) this.info(`fill buffer: created seq ${created[0].seq}–${created.at(-1)!.seq} (not sent)`, 'warn');
    else this.info('fill buffer: buffer already full', 'warn');
    this.sendStatus();
    this.commit();
  }

  /** Re-send the last EVENT sent, same eventId, to prove the phone dedupes. */
  sendDuplicate() {
    if (!this.lastSentEvent) this.info('send duplicate: no event has been sent yet', 'warn');
    else if (!this.isLinked) this.info('send duplicate: no phone linked', 'warn');
    else {
      this.send('EVENT', this.lastSentEvent, `EVENT seq ${this.lastSentEvent.seq} (duplicate, same eventId)`);
    }
    this.commit();
  }

  /** Create two events and send seq n+1 before n, to prove the phone orders by seq. */
  sendOutOfOrder() {
    const a = this.createEvent();
    const b = a ? this.createEvent() : null;
    if (a) {
      this.info(`out of order: created seq ${a.seq}${b ? ` and ${b.seq}` : ''}`, 'ok');
      if (this.isLinked) {
        if (b) this.sendEvent(b);
        this.sendEvent(a);
        this.log('out', b ? `EVENT seq ${b.seq} then seq ${a.seq} (out of order)` : `EVENT seq ${a.seq} (live)`);
      }
    }
    this.sendStatus();
    this.commit();
  }

  armDropMidSync() {
    this.dropMidSyncArmed = true;
    this.info('drop link mid-sync armed: next REQ_SINCE sends half, then the link drops', 'warn');
    this.commit();
  }

  /** Factory reset: new epoch so old sequence numbers can never be confused with new ones. */
  reset() {
    const s = this.state;
    s.buffer = [];
    s.bond = null;
    s.epoch += 1;
    s.nextSeq = 1;
    this.recentlyAcked = [];
    this.lastSentEvent = null;
    this.dropMidSyncArmed = false;
    this.info(`wearable reset: buffer and bond cleared · epoch ${s.epoch}`, 'warn');
    // The bond is gone, so the current link is no longer authenticated. Close it; the phone
    // reconnects, sees bonded:false and the new epoch in ADVERT.
    this.dropPhone({ code: CLOSE.RESTART, reason: 'wearable reset' });
    this.commit();
  }
}
