# Virtual wearable (VW-01, demo)

**ONDA+ wearable (virtual)**: a stand-in for the real wearable that runs on this Mac. It is not real hardware and holds no real data. It replaces only the Bluetooth link. The phone talks to it over a WebSocket using the same messages the GATT design will carry (CLAUDE.md §4).

| What | Where |
|---|---|
| Phone link | `ws://localhost:8787/link` |
| Panel control channel | `ws://localhost:8787/control` |
| Health check | `http://localhost:8787/health` |
| Control panel | `http://localhost:5174` |
| Persisted state | `data/wearable-state.json` (gitignored; written after every change) |

## Run

```bash
npm i
npm run dev        # server :8787 (tsx watch) + panel :5174 (Vite), together
npm test           # vitest: wearable logic + real-socket end-to-end tests
npm run typecheck  # tsc --noEmit (server, panel and tests)
npm run walkthrough  # with `npm run dev` running: a scripted phone pairs, says HELLO, syncs, ACKs
```

To start from a clean device, stop the server and delete `data/`, or press **Reset wearable** (this clears the buffer and bond and starts a new epoch).

## Layout

- `src/wearable.ts`: the `Wearable` class. All behaviour from §5.2 and §5.3 lives here: pairing and auth, buffer, REQ_SINCE, ACK, STATUS, keep-alive, and the 9 panel controls. It has no sockets, so the tests drive it with fake connections.
- `src/validate.ts`: checks phone frames against the JSON Schemas in `packages/protocol/schemas` (ajv).
- `src/store.ts`: `FileStore` (write the file, then rename it) and `MemoryStore` for tests.
- `src/server.ts`: express plus `ws`. It only adapts sockets to `Wearable`.
- `src/shared.ts`: `WearableState` (§5.1), panel state, and control command types. The panel imports these.
- `web/`: the React + Vite panel (§5.4).
- `test/`: vitest suites.

## Protocol notes for the phone app

**HELLO proof (byte-exact).** The HMAC runs over the decoded bytes, not over the base64 text:

```
key     = base64Decode(bondKey)            // the 32 raw bytes from PAIR_OK
message = base64Decode(nonce)              // the 16 raw bytes from this connection's CHALLENGE
proof   = base64Encode(HMAC-SHA256(key, message))   // standard alphabet "+/", with "=" padding (44 chars)
```

Dart: `base64Encode(Hmac(sha256, base64Decode(bondKey)).convert(base64Decode(nonce)).bytes)`

Test vector:
- bondKey `AAECAwQFBgcICQoLDA0ODxAREhMUFRYXGBkaGxwdHh8=` (bytes 0x00 to 0x1f)
- nonce `oKGio6SlpqeoqaqrrK2urw==` (bytes 0xa0 to 0xaf)
- proof `sUiXJ7JgKg4EfLI3WApMeVqvkCPFvGsLhlx/oX4KI2c=`

Every connection gets a fresh nonce, so a proof cannot be replayed on a later connection.

**Connection lifecycle**

- On connect the wearable sends `ADVERT`, then `CHALLENGE`.
- The phone is *linked* only after `PAIR_OK` (first pairing) or `HELLO_OK`. Live `EVENT`s, `REQ_SINCE`, `ACK`, `TIME_SET` and `STATUS_REQ` need a link. Before that, they get `ERROR NOT_BONDED`, but the socket stays open.
- After `PAIR_OK` the wearable also sends `STATUS`, so screen 7 can show battery right away.
- A wrong HELLO proof, an unknown participant, or no bond → `ERROR NOT_BONDED`, then close 1008.

**Close codes**

| Code | Meaning |
|---|---|
| 4000 | Out of range: the panel switch is off. While it stays off, new connections are accepted and closed at once with 4000. |
| 1013 | Another phone is already connected (one at a time). This comes after `ERROR NOT_BONDED` with the message "Another phone is already connected…". |
| 1012 | Wearable reset: pair again. |
| 1006 | Abrupt drop: Drop link mid-sync, or 30 s with no frame from the phone. |

**Errors.** Any frame that fails these checks gets an `ERROR` and the link stays open:

| Code | Cause |
|---|---|
| `BAD_VERSION` | `v` is not 1 |
| `UNKNOWN_TYPE` | Unknown type, or a type only the wearable sends |
| `BAD_PAYLOAD` | Not JSON, not an object, or fails the schema |

**Clock.** `deviceNowMs`, `deviceTimeMs` and `sentAt` all use the wearable's own clock, which is now + the clock offset. `TIME_SET` is logged and never changes that clock.

**Keep-alive and STATUS**

- The wearable sends `PING` every 10 s and answers `PING` with `PONG`. Any frame from the phone counts as alive.
- The wearable sends `STATUS` every 30 s.
- It also sends `STATUS` when battery, buffer count or bufferFull changes, after every `ACK`, and when the clock offset changes.

**SYNC_DONE.lastSeq** is the newest seq assigned in the current epoch.

**bufferFull** is true when no slot is free: after Fill buffer, or after a drop.

`docs/OPEN_QUESTIONS.md` (rows W1–W9) lists the assumptions behind these choices.
