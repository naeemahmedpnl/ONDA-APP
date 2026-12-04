import { randomUUID } from 'node:crypto';
import type { Envelope, MessageType, PayloadMap } from '@onda/protocol';
import { Wearable, computeProof, type PhoneConn } from '../src/wearable.js';
import { MemoryStore, type StateStore } from '../src/store.js';

export type Frame = Envelope<MessageType>;

/** A phone connection that records what the wearable sends and how it closed. */
export class FakePhone implements PhoneConn {
  frames: Frame[] = [];
  closed: { code: number; reason: string } | 'terminated' | null = null;

  constructor(private readonly w: Wearable) {}

  send(frame: string) {
    if (!this.closed) this.frames.push(JSON.parse(frame));
  }
  close(code: number, reason: string) {
    this.closed = { code, reason };
  }
  terminate() {
    this.closed = 'terminated';
  }

  connect() {
    return this.w.connectPhone(this);
  }
  raw(text: string) {
    this.w.receive(this, text);
  }
  sendMsg<T extends MessageType>(type: T, payload: PayloadMap[T], overrides: Record<string, unknown> = {}) {
    this.raw(JSON.stringify({ v: 1, type, msgId: randomUUID(), sentAt: Date.now(), payload, ...overrides }));
  }
  types() {
    return this.frames.map((f) => f.type);
  }
  ofType<T extends MessageType>(type: T): PayloadMap[T][] {
    return this.frames.filter((f) => f.type === type).map((f) => f.payload as PayloadMap[T]);
  }
  last() {
    return this.frames.at(-1)!;
  }
  clear() {
    this.frames = [];
  }
  get nonce() {
    return this.ofType('CHALLENGE').at(-1)!.nonce;
  }
}

export function makeWearable(opts: { store?: StateStore; now?: () => number } = {}) {
  const store = opts.store ?? new MemoryStore();
  const w = new Wearable({ store, now: opts.now });
  return { w, store };
}

/** Connect and pair a phone; returns the linked fake phone and the bond key it received. */
export function pairedPhone(w: Wearable, participantId = 'P-TEST01') {
  const phone = new FakePhone(w);
  phone.connect();
  phone.sendMsg('PAIR_REQUEST', { participantId });
  const bondKey = phone.ofType('PAIR_OK')[0].bondKey;
  return { phone, bondKey, participantId };
}

/** Connect and authenticate with HELLO using an existing bond. */
export function helloPhone(w: Wearable, participantId: string, bondKey: string) {
  const phone = new FakePhone(w);
  phone.connect();
  phone.sendMsg('HELLO', { participantId, proof: computeProof(bondKey, phone.nonce) });
  return phone;
}
