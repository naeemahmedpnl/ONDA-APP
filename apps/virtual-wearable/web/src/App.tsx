import { useEffect, useRef, useState } from 'react';
import type { LogLine, PanelState } from '../../src/shared';
import { useWearable } from './useWearable';

const hhmmss = (ms: number) => new Date(ms).toLocaleTimeString('en-GB', { hour12: false });
const shortId = (id: string) => `${id.slice(0, 4)}…${id.slice(-3)}`;
const plural = (n: number, word: string) => `${n} ${word}${n === 1 ? '' : 's'}`;

export function App() {
  const { state, online, cueCount, lastCueSeq, send } = useWearable();
  const disabled = !online || !state;

  return (
    <div className="frame">
      <header className="header">
        <div className="brand-row">
          <img src="/brand/logo_dark.png" alt="ONDA+" width={150} height={44} />
          <span className="brand-divider" aria-hidden="true" />
          <div>
            <div className="title-row">
              <h1>Virtual wearable</h1>
              <span className="chip chip-info">VW-01</span>
            </div>
            <p className="subtitle">Runs on this Mac and sends the same messages a Bluetooth wearable would.</p>
          </div>
        </div>
        <LinkPill state={state} online={online} />
      </header>

      <main className="main">
        <section className="card left" aria-label="Wearable controls">
          <CueRing cueCount={cueCount} seq={lastCueSeq} />
          <button className="btn-primary" disabled={disabled} onClick={() => send({ cmd: 'simulate' })}>
            Simulate a detected change
          </button>

          <div className="rows">
            <div className="row">
              <span id="lbl-range" className="row-label">In range</span>
              <Switch
                labelledBy="lbl-range"
                checked={state?.inRange ?? true}
                disabled={disabled}
                onChange={(value) => send({ cmd: 'setInRange', args: { value } })}
              />
            </div>
            <BatteryRow state={state} disabled={disabled} onCommit={(value) => send({ cmd: 'setBattery', args: { value } })} />
            <div className="row">
              <label htmlFor="vw-clock" className="row-label">Clock offset</label>
              <select
                id="vw-clock"
                className="select"
                disabled={disabled}
                value={String(state?.clockOffsetMs ?? 0)}
                onChange={(e) => send({ cmd: 'setClockOffset', args: { value: Number(e.target.value) } })}
              >
                <option value="0">On time</option>
                <option value="-7200000">2 h behind</option>
                <option value="7200000">2 h ahead</option>
              </select>
            </div>
            <div className="row row-last">
              <span className="row-label">
                Buffer {state?.buffer.length ?? 0} of {state?.bufferCapacity ?? 20}
                {state?.bufferFull && <span className="chip chip-warning chip-inline">Full</span>}
              </span>
              <button className="btn-small" disabled={disabled} onClick={() => send({ cmd: 'fillBuffer' })}>
                Fill buffer
              </button>
            </div>
          </div>

          <div className="scenarios" role="group" aria-labelledby="lbl-scenarios">
            <div id="lbl-scenarios" className="group-label">Scenarios</div>
            <div className="scenario-grid">
              <button className="btn-secondary" disabled={disabled} onClick={() => send({ cmd: 'sendDuplicate' })}>
                Send duplicate
              </button>
              <button className="btn-secondary" disabled={disabled} onClick={() => send({ cmd: 'sendOutOfOrder' })}>
                Send out of order
              </button>
              <button
                className={`btn-secondary${state?.dropMidSyncArmed ? ' armed' : ''}`}
                disabled={disabled}
                aria-pressed={!!state?.dropMidSyncArmed}
                onClick={() => send({ cmd: 'dropLinkMidSync' })}
              >
                {state?.dropMidSyncArmed ? 'Drops on next sync' : 'Drop link mid-sync'}
              </button>
              <button
                className="btn-secondary btn-destructive"
                disabled={disabled}
                onClick={() => {
                  if (window.confirm('Reset the virtual wearable? This clears its buffer and bond and starts a new epoch.')) send({ cmd: 'reset' });
                }}
              >
                Reset wearable
              </button>
            </div>
          </div>
        </section>

        <div className="right">
          <BufferCard state={state} />
          <MessagesLog log={state?.log ?? []} />
        </div>
      </main>
    </div>
  );
}

function LinkPill({ state, online }: { state: PanelState | null; online: boolean }) {
  let tone: 'success' | 'warning' | 'neutral' = 'neutral';
  let text = 'No phone';
  if (!online || !state) text = 'Wearable server offline';
  else if (!state.inRange) {
    tone = 'warning';
    text = `Phone out of range · holding ${plural(state.buffer.length, 'event')}`;
  } else if (state.phone.linked) {
    tone = 'success';
    text = 'Phone linked';
  }
  return (
    <span className={`pill pill-${tone}`} role="status" aria-live="polite">
      <span className="dot" aria-hidden="true" />
      {text}
    </span>
  );
}

function CueRing({ cueCount, seq }: { cueCount: number; seq: number | null }) {
  return (
    <div className="cue-area" aria-live="polite">
      <div className="cue-ring">
        {/* Re-keyed on every CUE so the 1.6 s pulse restarts each time. */}
        {cueCount > 0 && <div key={cueCount} className="cue-pulse" aria-hidden="true" />}
        <div className="cue-core">
          <span className="cue-title">{seq === null ? 'Ready' : 'Cue given'}</span>
          <span className="cue-sub">{seq === null ? 'no cue yet' : `seq ${seq}`}</span>
        </div>
      </div>
    </div>
  );
}

function Switch(props: { checked: boolean; disabled?: boolean; labelledBy: string; onChange: (v: boolean) => void }) {
  return (
    <button
      type="button"
      role="switch"
      aria-checked={props.checked}
      aria-labelledby={props.labelledBy}
      disabled={props.disabled}
      className={`switch${props.checked ? ' on' : ''}`}
      onClick={() => props.onChange(!props.checked)}
    >
      <span className="knob" />
    </button>
  );
}

function BatteryRow({ state, disabled, onCommit }: { state: PanelState | null; disabled: boolean; onCommit: (v: number) => void }) {
  const server = state?.battery ?? 82;
  const [local, setLocal] = useState<number | null>(null);
  const timer = useRef<ReturnType<typeof setTimeout>>();
  // While the slider moves, show the local value and send it after a short pause, so dragging
  // doesn't flood the phone with STATUS frames.
  const change = (v: number) => {
    setLocal(v);
    clearTimeout(timer.current);
    timer.current = setTimeout(() => {
      onCommit(v);
      setLocal(null);
    }, 150);
  };
  useEffect(() => () => clearTimeout(timer.current), []);
  const value = local ?? server;
  return (
    <div className="row">
      <label htmlFor="vw-battery" className="row-label">Battery</label>
      <div className="battery">
        <input
          id="vw-battery"
          type="range"
          min={0}
          max={100}
          value={value}
          disabled={disabled}
          onChange={(e) => change(Number(e.target.value))}
        />
        <span className="battery-value">{value}%</span>
      </div>
    </div>
  );
}

type Row = { eventId: string; seq: number; deviceTimeMs: number; status: 'waiting' | 'sent' | 'acked' };

function BufferCard({ state }: { state: PanelState | null }) {
  const rows: Row[] = [
    ...(state?.recentlyAcked ?? []).map((r) => ({ ...r, status: 'acked' as const })),
    ...(state?.buffer ?? []),
  ].sort((a, b) => a.seq - b.seq);
  const used = state?.buffer.length ?? 0;
  const cap = state?.bufferCapacity ?? 20;
  const scroller = useRef<HTMLDivElement>(null);
  useEffect(() => {
    const el = scroller.current;
    if (el) el.scrollTop = el.scrollHeight;
  }, [rows.length]);

  return (
    <section className="card buffer" aria-labelledby="buffer-title">
      <h2 id="buffer-title">Event buffer</h2>
      <div className="table-scroll" ref={scroller}>
        <table>
          <thead>
            <tr>
              <th scope="col" className="col-seq">Seq</th>
              <th scope="col">Event ID</th>
              <th scope="col">Device time</th>
              <th scope="col" className="col-status">Status</th>
            </tr>
          </thead>
          <tbody>
            {rows.map((r) => (
              <tr key={r.eventId} className={r.status === 'acked' ? 'acked' : undefined}>
                <td>{r.seq}</td>
                <td className="mono">{shortId(r.eventId)}</td>
                <td className="tabular">{hhmmss(r.deviceTimeMs)}</td>
                <td>
                  {r.status === 'waiting' && <span className="chip chip-warning">Waiting for phone</span>}
                  {r.status === 'sent' && <span className="chip chip-neutral">Sent</span>}
                  {r.status === 'acked' && <span className="chip chip-success">Acknowledged</span>}
                </td>
              </tr>
            ))}
          </tbody>
        </table>
        {rows.length === 0 && <p className="empty">No events in the buffer.</p>}
      </div>
      <div className="progress-row">
        <div className="progress" role="progressbar" aria-valuemin={0} aria-valuemax={cap} aria-valuenow={used} aria-label="Buffer slots in use">
          <div className="progress-fill" style={{ width: `${Math.min(100, (used / cap) * 100)}%` }} />
        </div>
        <span className="progress-label">{used} of {cap} slots in use</span>
      </div>
    </section>
  );
}

const GLYPH: Record<string, string> = { out: '→', in: '←', ok: '●', warn: '○', info: '·' };

function lineKind(l: LogLine): 'out' | 'in' | 'ok' | 'warn' | 'info' {
  if (l.dir !== 'info') return l.dir;
  return l.level ?? 'info';
}

function MessagesLog({ log }: { log: LogLine[] }) {
  const scroller = useRef<HTMLDivElement>(null);
  const lastAt = log.at(-1)?.at;
  useEffect(() => {
    const el = scroller.current;
    if (el) el.scrollTop = el.scrollHeight;
  }, [log.length, lastAt]);
  return (
    <section className="log" aria-labelledby="log-title">
      <h2 id="log-title">Messages</h2>
      <div className="log-lines" ref={scroller} role="log" aria-live="off">
        {log.map((l, i) => {
          const kind = lineKind(l);
          return (
            <div key={`${l.at}-${i}`} className="log-line">
              <span className="log-time">{hhmmss(l.at)}</span>{' '}
              <span className={`log-${kind}`}>
                {GLYPH[kind]} {l.text}
              </span>
            </div>
          );
        })}
      </div>
    </section>
  );
}
