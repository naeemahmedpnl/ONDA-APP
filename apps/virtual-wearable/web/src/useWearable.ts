import { useCallback, useEffect, useRef, useState } from 'react';
import type { ControlCommand, ControlPush, PanelState } from '../../src/shared';

const CONTROL_URL =
  (import.meta.env.VITE_WEARABLE_CONTROL as string | undefined) ?? `ws://${location.hostname || 'localhost'}:8787/control`;

export type WearableConn = {
  state: PanelState | null;
  online: boolean;
  /** Increments on every CUE so the ring animation can be restarted with a React key. */
  cueCount: number;
  lastCueSeq: number | null;
  send: (c: ControlCommand) => void;
};

/** Connects to the wearable's /control socket and reconnects every second if it drops. */
export function useWearable(): WearableConn {
  const [state, setState] = useState<PanelState | null>(null);
  const [online, setOnline] = useState(false);
  const [cueCount, setCueCount] = useState(0);
  const [lastCueSeq, setLastCueSeq] = useState<number | null>(null);
  const wsRef = useRef<WebSocket | null>(null);

  useEffect(() => {
    let stopped = false;
    let retry: ReturnType<typeof setTimeout> | undefined;

    const open = () => {
      const ws = new WebSocket(CONTROL_URL);
      wsRef.current = ws;
      ws.onopen = () => setOnline(true);
      ws.onmessage = (e) => {
        let msg: ControlPush;
        try {
          msg = JSON.parse(e.data as string);
        } catch {
          return;
        }
        if (msg.type === 'STATE') setState(msg.state);
        else if (msg.type === 'CUE') {
          setCueCount((n) => n + 1);
          setLastCueSeq(msg.seq);
        } else if (msg.type === 'ERROR') console.warn('[wearable]', msg.message);
      };
      ws.onclose = () => {
        setOnline(false);
        if (!stopped) retry = setTimeout(open, 1000);
      };
    };
    open();
    return () => {
      stopped = true;
      clearTimeout(retry);
      wsRef.current?.close();
    };
  }, []);

  const send = useCallback((c: ControlCommand) => {
    const ws = wsRef.current;
    if (ws && ws.readyState === WebSocket.OPEN) ws.send(JSON.stringify(c));
  }, []);

  return { state, online, cueCount, lastCueSeq, send };
}
