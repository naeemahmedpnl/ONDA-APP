/**
 * ONDA+ link protocol, version 1.
 *
 * JSON over WebSocket, one message per frame. The shape deliberately mirrors the future
 * Bluetooth GATT design (see CLAUDE.md §4.3) so a BleTransport can replace the WebSocket
 * without changing anything above the transport layer.
 *
 * W→P = wearable to phone, P→W = phone to wearable.
 */

export const PROTOCOL_VERSION = 1 as const;

/** Close code the wearable uses when it goes "out of range" (CLAUDE.md §5.2). */
export const CLOSE_OUT_OF_RANGE = 4000;

export type ErrorCode = 'BAD_VERSION' | 'UNKNOWN_TYPE' | 'NOT_BONDED' | 'BAD_PAYLOAD';

export interface WearableStatus {
  battery: number;
  bufferCount: number;
  bufferCapacity: number;
  bufferFull: boolean;
  firmware: string;
  deviceNowMs: number;
  hapticsOn: boolean;
}

export interface PayloadMap {
  // W→P
  ADVERT: {
    deviceId: string;
    name: string;
    firmware: string;
    protocolVersion: 1;
    battery: number;
    bonded: boolean;
    epoch: number;
  };
  CHALLENGE: { nonce: string };
  PAIR_OK: { bondKey: string };
  HELLO_OK: { deviceNowMs: number; status: WearableStatus };
  EVENT: { eventId: string; epoch: number; seq: number; deviceTimeMs: number; kind: 'change_detected' };
  SYNC_DONE: { lastSeq: number };
  ACK_OK: { freed: number };
  STATUS: WearableStatus;
  ERROR: { code: ErrorCode; message: string };
  // P→W
  PAIR_REQUEST: { participantId: string };
  HELLO: { participantId: string; proof: string };
  TIME_SET: { phoneNowMs: number };
  REQ_SINCE: { afterSeq: number; epoch: number };
  ACK: { upToSeq: number; epoch: number };
  STATUS_REQ: Record<string, never>;
  // both
  PING: Record<string, never>;
  PONG: Record<string, never>;
}

export type MessageType = keyof PayloadMap;

export interface Envelope<T extends MessageType = MessageType> {
  v: typeof PROTOCOL_VERSION;
  type: T;
  msgId: string;
  sentAt: number;
  payload: PayloadMap[T];
}

export type WearableMessageType =
  | 'ADVERT' | 'CHALLENGE' | 'PAIR_OK' | 'HELLO_OK' | 'EVENT' | 'SYNC_DONE'
  | 'ACK_OK' | 'STATUS' | 'ERROR' | 'PING' | 'PONG';

export type PhoneMessageType =
  | 'PAIR_REQUEST' | 'HELLO' | 'TIME_SET' | 'REQ_SINCE' | 'ACK' | 'STATUS_REQ' | 'PING' | 'PONG';

export const MESSAGE_TYPES: readonly MessageType[] = [
  'ADVERT', 'CHALLENGE', 'PAIR_REQUEST', 'PAIR_OK', 'HELLO', 'HELLO_OK', 'TIME_SET',
  'REQ_SINCE', 'EVENT', 'SYNC_DONE', 'ACK', 'ACK_OK', 'STATUS', 'STATUS_REQ', 'PING', 'PONG', 'ERROR',
];

export function isMessageType(t: unknown): t is MessageType {
  return typeof t === 'string' && (MESSAGE_TYPES as readonly string[]).includes(t);
}

/** Build an envelope. `msgId` and `sentAt` are supplied by the caller so this stays pure. */
export function envelope<T extends MessageType>(
  type: T,
  payload: PayloadMap[T],
  msgId: string,
  sentAt: number,
): Envelope<T> {
  return { v: PROTOCOL_VERSION, type, msgId, sentAt, payload };
}
