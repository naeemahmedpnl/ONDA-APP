/**
 * Persistence for WearableState. The wearable must survive a restart with its buffer, bond,
 * epoch and sequence counter intact, exactly like flash storage on a real device — otherwise
 * a restart would reuse sequence numbers and the phone would ACK the wrong events.
 */
import { existsSync, mkdirSync, readFileSync, renameSync, writeFileSync } from 'node:fs';
import { dirname } from 'node:path';
import { DEVICE_ID, DEVICE_NAME, FIRMWARE, type WearableState } from './shared.js';

export interface StateStore {
  load(): WearableState | null;
  save(state: WearableState): void;
}

export function defaultState(): WearableState {
  return {
    deviceId: DEVICE_ID,
    name: DEVICE_NAME,
    firmware: FIRMWARE,
    epoch: 1,
    nextSeq: 1,
    battery: 82,
    bufferCapacity: 20,
    buffer: [],
    inRange: true,
    clockOffsetMs: 0,
    hapticsOn: true,
    bond: null,
    log: [],
  };
}

/** Merge a loaded file over the defaults; identity fields are always forced to the spec values. */
export function normalise(loaded: Partial<WearableState> | null | undefined): WearableState {
  const d = defaultState();
  if (!loaded || typeof loaded !== 'object') return d;
  return {
    ...d,
    ...loaded,
    deviceId: DEVICE_ID,
    name: DEVICE_NAME,
    firmware: FIRMWARE,
    hapticsOn: true,
    buffer: Array.isArray(loaded.buffer) ? loaded.buffer : [],
    log: Array.isArray(loaded.log) ? loaded.log.slice(-200) : [],
  };
}

export class MemoryStore implements StateStore {
  saved: WearableState | null = null;
  saves = 0;
  constructor(initial: WearableState | null = null) {
    this.saved = initial ? structuredClone(initial) : null;
  }
  load() {
    return this.saved ? structuredClone(this.saved) : null;
  }
  save(state: WearableState) {
    this.saved = structuredClone(state);
    this.saves++;
  }
}

export class FileStore implements StateStore {
  constructor(readonly path: string) {}

  load(): WearableState | null {
    if (!existsSync(this.path)) return null;
    try {
      return normalise(JSON.parse(readFileSync(this.path, 'utf8')));
    } catch (err) {
      // A corrupt file must not stop the demo: keep it aside for inspection and start fresh.
      const aside = `${this.path}.corrupt-${Date.now()}`;
      try { renameSync(this.path, aside); } catch { /* ignore */ }
      console.warn(`[wearable] could not read ${this.path} (${(err as Error).message}); moved to ${aside}`);
      return null;
    }
  }

  save(state: WearableState): void {
    mkdirSync(dirname(this.path), { recursive: true });
    // Write-then-rename so a crash mid-write never leaves a half-written state file.
    const tmp = `${this.path}.tmp`;
    writeFileSync(tmp, JSON.stringify(state, null, 2));
    renameSync(tmp, this.path);
  }
}
