/**
 * Types shared by the wearable server and the control panel (the panel imports these with
 * `import type`, so nothing here may have runtime side effects).
 *
 * `WearableState` is exactly CLAUDE.md §5.1 plus one optional `level` on log lines (so the
 * panel can colour "ok" and "warning" lines without guessing from the text).
 */

export const DEVICE_ID = 'VW-01' as const;
export const DEVICE_NAME = 'ONDA+ wearable (virtual)' as const;
export const FIRMWARE = '0.4.1' as const;

export type BufferedEvent = {
  eventId: string;
  seq: number;
  deviceTimeMs: number;
  status: 'waiting' | 'sent';
};

export type LogLine = {
  at: number;
  dir: 'in' | 'out' | 'info';
  text: string;
  /** Only used for `info` lines: green "ok" or amber "warn". Absent = neutral. */
  level?: 'ok' | 'warn';
};

export type WearableState = {
  deviceId: typeof DEVICE_ID;
  name: typeof DEVICE_NAME;
  firmware: typeof FIRMWARE;
  epoch: number; // +1 on Reset
  nextSeq: number; // starts at 1
  battery: number; // 0–100, default 82
  bufferCapacity: number; // default 20
  buffer: BufferedEvent[];
  inRange: boolean; // default true
  clockOffsetMs: number; // 0, -7200000 or +7200000
  hapticsOn: true;
  bond: { participantId: string; bondKey: string } | null;
  log: LogLine[]; // last 200
};

/** Rows that were just acknowledged; kept for ~2 s so the panel can fade them out. Not persisted. */
export type AckedRow = { eventId: string; seq: number; deviceTimeMs: number; ackedAt: number };

/** What the server pushes to the panel: the persisted state plus live, non-persisted facts. */
export type PanelState = WearableState & {
  bufferFull: boolean;
  deviceNowMs: number;
  phone: { connected: boolean; linked: boolean; participantId: string | null };
  recentlyAcked: AckedRow[];
  dropMidSyncArmed: boolean;
};

export const CLOCK_OFFSETS = [0, -7_200_000, 7_200_000] as const;

/** Panel → server on `/control`. One entry per §5.3 control. */
export type ControlCommand =
  | { cmd: 'simulate' }
  | { cmd: 'setInRange'; args: { value: boolean } }
  | { cmd: 'setBattery'; args: { value: number } }
  | { cmd: 'setClockOffset'; args: { value: number } }
  | { cmd: 'fillBuffer' }
  | { cmd: 'sendDuplicate' }
  | { cmd: 'sendOutOfOrder' }
  | { cmd: 'dropLinkMidSync' }
  | { cmd: 'reset' };

/** Server → panel on `/control`. */
export type ControlPush =
  | { type: 'STATE'; state: PanelState }
  | { type: 'CUE'; seq: number }
  | { type: 'ERROR'; message: string };
