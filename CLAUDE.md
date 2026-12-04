# ONDA+ Pilot Preview — Build Spec

> Put this file at the root of the repo as `CLAUDE.md`. Claude Code reads it automatically.
> The folder `design-reference/` holds the exact screen designs as HTML (open any file in a browser).
> This spec is the source of truth. Where the spec and a reference file differ, follow the spec.

---

## 0. Rules for whoever builds this

1. Build exactly what this spec describes. Do not add features, screens or data types that are not here.
2. Never present the demo as a real wearable or real data. The device is always named **"ONDA+ wearable (virtual)"** or **"Virtual device VW-01 · demo"**.
3. No real participant data anywhere. Seed data and test accounts only.
4. Build in the order of **§13 Build order**. Each milestone must pass its checks before the next starts.
5. Every behaviour in **§2 Demo script** is an acceptance test. The demo is done when all 7 steps run without a cut.
6. Prefer simple, readable code over clever code. Comment the *why* in the sync engine and the protocol.
7. If something here is impossible or ambiguous, stop and write the question in `docs/OPEN_QUESTIONS.md`. Don't guess silently.

---

## 1. What we are building

**ONDA+ Pilot Preview** is a working demo, built by DevellumTech specifically for ONDA+ (Quantum Canary Limited), to show how we would build their pilot companion app. ONDA+ makes a screen-free wearable that notices a physiological change and gives a haptic cue. The phone app receives those events, offers a short guided breathing pause and a check-in, and syncs everything to a UK backend.

There is no hardware yet. So the demo replaces **only the Bluetooth link** with a local WebSocket connection to a **virtual wearable** running on the Mac. Everything else is the real code: device protocol, sync engine, encrypted local storage, outbox, backend and dedupe.

### 1.1 The four parts

| Part | What it is | Tech | Runs on |
|---|---|---|---|
| **Mobile app** | The participant app. All 15 ONDA+ screens plus invite entry, sync log and support sheet. | Flutter (Dart 3), BLoC, Clean Architecture | iOS Simulator (primary), Android emulator |
| **Virtual wearable** | Pretends to be the ONDA+ wearable. Has a web control panel with a "Simulate a detected change" button and test scenarios. | Node 20+ TypeScript server (`ws`, `express`) + React/Vite control panel | Mac, `localhost:8787` (link) and `localhost:5174` (panel) |
| **Backend** | UK-style API: invites, auth, event upload with dedupe, sessions, check-ins, consents, export, delete, hash-chained audit log. | NestJS 10+, Prisma, PostgreSQL 16 | Mac, `localhost:3000`, Postgres in Docker |
| **Admin web** | Admin console: invites, participants (pseudonymous), demo sync inspector, audit log. Password + TOTP login. | React 18 + Vite + TypeScript, React Router, TanStack Query | Mac, `localhost:5173` |

### 1.2 What the demo proves (say this in the video)

- The wearable works on its own: it cues and stores events with no phone.
- The phone catches up by sequence number, with no gaps and no duplicates.
- The phone acknowledges an event only after saving it, so a crash loses nothing.
- The outbox uploads with retries; the server stores each event exactly once, even when uploads repeat.
- Wrong wearable clocks are corrected; full buffers and low battery are surfaced.
- Employers have no access; admins see pseudonymous IDs, not identities, next to data.

---

## 2. Demo script = acceptance tests

Layout for recording: **virtual wearable panel** (left), **iOS Simulator** (right), **admin web Sync inspector** (bottom or second screen). Each step must work live, in one take.

| # | Action | Must happen |
|---|---|---|
| 1 | In the app: Welcome → invite code → Privacy first → Meet your ONDA+ → Connect | App finds **VW-01**, pairs (bond stored on both sides), shows Almost ready (7) with Connected ✓, battery, wear position. Then You're ready (9) → Home (10). Panel shows "Phone linked". |
| 2 | Panel: switch **In range** OFF. Press **Simulate a detected change** 3 times. | Panel shows the cue animation each time and buffer 1 → 2 → 3 "Waiting for phone". App Device screen shows **13 · Works on its own** (Phone not nearby). |
| 3 | Panel: switch **In range** ON. | App reconnects within 5 s, sends TIME_SET + REQ_SINCE, receives 3 events in order, saves, sends one ACK. Panel buffer shows them Acknowledged then freed. Sync log shows every line. No duplicates. |
| 4 | Press **Simulate** once more (in range). | App shows a local notification / Home banner "A moment was noticed". Open → 38 → 14 → 15/16 breathing (in 4 s, out 6 s) → 17 → 18 check-in → Home list updated. |
| 5 | Stop the backend (Ctrl+C). Simulate 2 changes. Restart backend. | Events save on phone; outbox shows "2 waiting"; after restart they upload automatically. Sync inspector shows each event once. Press **Replay outbox** in the app: server reports duplicates ignored; inspector count does not change. |
| 6 | Panel: **Drop link mid-sync** with 5 buffered events, or stop the app from Xcode mid-sync, then reopen. | On reopen nothing is lost or repeated: wearable resends un-acked events, the app dedupes by event ID. |
| 7 | Panel: clock **2 h behind**, then **Fill buffer**, then battery **12%**. | App shows correct local times (not 2 h off) and logs the corrected offset; Device screen and Home chip show **Storage full** and **Battery low** warnings. |

---

## 3. Architecture

```
┌──────────────────────────┐   ws://localhost:8787/link   ┌───────────────────────────┐
│ Mobile app (Flutter)     │◀───────────────────────────▶│ Virtual wearable (Node)    │
│  UI (BLoC) → Domain      │   JSON frames = GATT stand-in │  state + buffer (JSON file)│
│  DeviceTransport ─┬─ WS  │                              │  /control ws ◀─ panel (React)│
│                   ├─ Sim │                              └───────────────────────────┘
│                   └─ BLE (stub, later)                  
│  Drift DB (SQLCipher)    │   HTTPS (http in dev)        ┌───────────────────────────┐
│  Outbox uploader ────────┼─────────────────────────────▶│ Backend (NestJS + Prisma)  │
└──────────────────────────┘   localhost:3000/v1          │  PostgreSQL 16 (Docker)    │
                                                          └─────────────▲─────────────┘
                                         localhost:5173 Admin web ──────┘
```

### 3.1 Repo layout

```
onda-pilot-preview/
  CLAUDE.md
  docker-compose.yml            # postgres:16, port 5432, volume
  .env.example
  design-reference/             # HTML screen designs (read-only)
  docs/OPEN_QUESTIONS.md
  packages/protocol/            # TS types + JSON Schemas for the link protocol (shared by wearable + tests)
  apps/virtual-wearable/        # Node server (src/) + React panel (web/)
  apps/backend/                 # NestJS + Prisma
  apps/admin-web/               # React + Vite
  apps/mobile/                  # Flutter
```

### 3.2 Ports and config

| Thing | Value |
|---|---|
| Backend | `http://localhost:3000/v1` |
| Admin web | `http://localhost:5173` |
| Wearable link (phone) | `ws://localhost:8787/link` |
| Wearable control (panel) | `ws://localhost:8787/control` |
| Wearable panel | `http://localhost:5174` |
| Postgres | `localhost:5432`, db `onda`, user `onda` |
| Mobile config | `--dart-define=API_BASE=http://localhost:3000/v1 --dart-define=WEARABLE_WS=ws://localhost:8787/link` |
| Android emulator | replace `localhost` with `10.0.2.2` |
| iOS | `Info.plist`: `NSAppTransportSecurity → NSAllowsLocalNetworking = YES` |

`.env.example` (backend): `DATABASE_URL`, `JWT_SECRET`, `ADMIN_PASSWORD`, `ADMIN_TOTP_SECRET` (base32), `DEMO_MODE=true`, `INVITE_TTL_HOURS=24`.

---

## 4. Link protocol (phone ⇄ wearable)

JSON over WebSocket, one message per frame. It mirrors the future Bluetooth GATT design so the real `BleTransport` can replace the WebSocket without touching the app above the transport.

### 4.1 Envelope

```json
{ "v": 1, "type": "EVENT", "msgId": "uuid-v4", "sentAt": 1764590000000, "payload": { } }
```

- `v` protocol version, always `1`. Reject other versions with `ERROR {code:"BAD_VERSION"}`.
- `sentAt` sender's clock in ms since epoch.
- Unknown `type` → `ERROR {code:"UNKNOWN_TYPE"}`; never crash.

### 4.2 Messages

| Direction | type | payload | Notes |
|---|---|---|---|
| W→P | `ADVERT` | `{deviceId, name, firmware, protocolVersion:1, battery, bonded, epoch}` | Sent as soon as the phone connects. `name` = "ONDA+ wearable (virtual)". |
| W→P | `CHALLENGE` | `{nonce}` | 16 random bytes, base64. Sent right after ADVERT. |
| P→W | `PAIR_REQUEST` | `{participantId}` | Only during first pairing (screen 6 → 7). |
| W→P | `PAIR_OK` | `{bondKey}` | 32 random bytes, base64. Wearable stores `{participantId, bondKey}`. Phone stores bondKey in secure storage. |
| P→W | `HELLO` | `{participantId, proof}` | `proof = base64(HMAC-SHA256(bondKey, nonce))`. Every reconnect. |
| W→P | `HELLO_OK` | `{deviceNowMs, status}` | `status` as in STATUS. Wrong proof → `ERROR {code:"NOT_BONDED"}` and close. |
| P→W | `TIME_SET` | `{phoneNowMs}` | Informational; wearable logs it, does **not** change its clock (so we can demo correction). |
| P→W | `REQ_SINCE` | `{afterSeq, epoch}` | Ask for every buffered event with `seq > afterSeq` in this epoch. |
| W→P | `EVENT` | `{eventId, epoch, seq, deviceTimeMs, kind:"change_detected"}` | Live (if linked) or catch-up. `eventId` UUID v4, never reused. |
| W→P | `SYNC_DONE` | `{lastSeq}` | After a catch-up batch. |
| P→W | `ACK` | `{upToSeq, epoch}` | Phone has **committed** all events up to this seq. |
| W→P | `ACK_OK` | `{freed}` | Number of buffer slots freed. |
| W→P | `STATUS` | `{battery, bufferCount, bufferCapacity, bufferFull, firmware, deviceNowMs, hapticsOn}` | On change and every 30 s. |
| P→W | `STATUS_REQ` | `{}` | |
| both | `PING` / `PONG` | `{}` | Every 10 s; 30 s silence = link lost. |
| W→P | `ERROR` | `{code, message}` | Codes: `BAD_VERSION`, `UNKNOWN_TYPE`, `NOT_BONDED`, `BAD_PAYLOAD`. |

### 4.3 Bluetooth mapping (for later, document only)

| GATT item | Carries |
|---|---|
| ONDA+ service (UUID from ONDA+ hardware team) | All of the below |
| Event characteristic (notify) | `EVENT`, `SYNC_DONE` |
| Control characteristic (write) | `REQ_SINCE`, `ACK`, `TIME_SET`, `PAIR_REQUEST`, `HELLO` |
| Status characteristic (read, notify) | `STATUS`, `ADVERT` fields |
| Bonding | LE Secure Connections replaces the HMAC challenge |

---

## 5. Virtual wearable (`apps/virtual-wearable`)

### 5.1 State (persisted to `data/wearable-state.json` after every change)

```ts
type WearableState = {
  deviceId: "VW-01"; name: "ONDA+ wearable (virtual)"; firmware: "0.4.1";
  epoch: number;               // +1 on Reset
  nextSeq: number;             // starts at 1
  battery: number;             // 0–100, default 82
  bufferCapacity: number;      // default 20
  buffer: { eventId: string; seq: number; deviceTimeMs: number; status: "waiting" | "sent" }[];
  inRange: boolean;            // default true
  clockOffsetMs: number;       // 0, -7200000 or +7200000
  hapticsOn: true;
  bond: { participantId: string; bondKey: string } | null;
  log: { at: number; dir: "in" | "out" | "info"; text: string }[];   // last 200
};
```

### 5.2 Behaviour

- **Simulate a detected change:** if buffer is full of unacked events, drop the new event, set `bufferFull=true`, log `buffer full: event dropped` (demo policy; ONDA+ decides the real policy). Otherwise create `{eventId: uuid, seq: nextSeq++, deviceTimeMs: Date.now() + clockOffsetMs}`, push to buffer, trigger the cue animation (panel), and if a phone is linked and bonded, send `EVENT` immediately (`status:"sent"`).
- **REQ_SINCE:** send every buffered event with `seq > afterSeq` (same epoch) in ascending seq order, then `SYNC_DONE`.
- **ACK:** remove events with `seq ≤ upToSeq`, reply `ACK_OK {freed}`, clear `bufferFull` if space now exists, send `STATUS`.
- **In range OFF:** close the phone socket with code 4000 and refuse new phone connections until ON.
- **One phone at a time.** A second connection gets `ERROR` and is closed.
- **Battery:** changes only via the panel slider (no drain simulation).

### 5.3 Scenario controls (panel → server via `/control`)

| Control | Effect |
|---|---|
| Simulate a detected change | as above |
| In range (switch) | as above |
| Battery (slider 0–100) | updates battery, sends STATUS |
| Clock offset (select: On time / 2 h behind / 2 h ahead) | sets `clockOffsetMs` for new events and `deviceNowMs` |
| Fill buffer | creates events until buffer is full (no live send) |
| Send duplicate | re-sends the last sent EVENT with the same eventId |
| Send out of order | creates 2 events, sends seq n+1 before n |
| Drop link mid-sync | on next REQ_SINCE, sends half the batch then closes the socket |
| Reset wearable | clears buffer and bond, `epoch+1`, `nextSeq=1` |

Control channel messages: panel sends `{cmd, args}`; server pushes `{type:"STATE", state}` on every change and `{type:"CUE"}` for the animation.

### 5.4 Panel UI

Design: `design-reference/91-virtual-wearable-v1-restyle.html`. **Restyle it with the v2 tokens in §9** (Plus Jakarta Sans, ONDA blue `#1565D8`, paper `#F7F9FC`). Frame 1200×760, fixed. Keep the layout:

- Header: "Virtual wearable" (26/32, 800) + chip "VW-01"; subtitle "Runs on this Mac and sends the same messages a Bluetooth wearable would." (14, `#5A6B82`). Right: link status pill — green "Phone linked" / amber "Phone out of range · holding N events" / grey "No phone".
- Left card 380 wide: cue ring (120 circle, 2px `#1565D8` border, pulse animation 1.6 s on CUE), primary button "Simulate a detected change", then rows (52 high): In range (switch), Battery (slider + %), Clock offset (select), Buffer N of 20 + "Fill buffer". Below: a "Scenarios" group with Send duplicate, Send out of order, Drop link mid-sync, Reset wearable (secondary buttons, 40 high).
- Right top card "Event buffer": table Seq · Event ID (mono, first4…last3) · Device time (HH:mm:ss) · Status chip (Waiting for phone amber / Sent grey / Acknowledged fades out after 2 s). Progress bar "N of 20 slots in use".
- Right bottom: "Messages" log, dark `#0F1B2D`, JetBrains Mono 13/22, newest at bottom, auto-scroll, colours: out `#8FB0F5`, in `#DCE5FB`, ok `#7FD1A8`, warning `#F2C46B`.

---

## 6. Mobile app (`apps/mobile`)

### 6.1 Packages (latest stable; let `flutter pub add` resolve versions)

`flutter_bloc`, `equatable`, `go_router`, `drift`, `drift_flutter` or `sqlite3_flutter_libs`, `sqlcipher_flutter_libs`, `path_provider`, `flutter_secure_storage`, `web_socket_channel`, `dio`, `uuid`, `crypto`, `flutter_local_notifications`, `connectivity_plus`, `share_plus`, `flutter_svg`, `intl`. Dev: `drift_dev`, `build_runner`, `bloc_test`, `mocktail`.

Font: bundle **Plus Jakarta Sans** (400, 500, 600, 700, 800) as assets (no runtime font download). Icons: copy the inline SVG paths from `design-reference/` into `assets/icons/*.svg` and render with `flutter_svg` (stroke icons, 1.8–2 px).

Encryption: Drift over SQLCipher, key = 32 random bytes in `flutter_secure_storage`. If SQLCipher setup blocks progress on the simulator, use plain Drift, keep going, and log the blocker in `docs/OPEN_QUESTIONS.md`.

### 6.2 Folder structure (Clean Architecture)

```
lib/
  main.dart                 # reads dart-defines, builds DI, runs App
  app/                      # App widget, GoRouter, theme
  core/
    theme/                  # tokens.dart, typography.dart, theme.dart
    widgets/                # OndaButton, OndaCard, ListRow, Chip, BackButton44, BrandMark, RingHero, TabBar, Switch row, ProgressBar, WarningBanner
    logging/                # SyncLogger (ring buffer 200 + DB)
    config.dart
  data/
    db/                     # Drift database, tables, DAOs
    api/                    # ApiClient (dio), DTOs
    secure/                 # SecureStore (bond key, token, db key)
  features/
    onboarding/             # welcome, invite, privacy_intro, ready
    device/
      domain/               # DeviceTransport, DeviceLink, messages, ConnectionState
      data/                 # ws_transport.dart, sim_transport.dart, ble_transport.dart (stub)
      application/          # DeviceCubit (connection state machine), PairingCubit
      presentation/         # pair, connect, device, sync_details, sync_log
    sync/                   # SyncEngine, OutboxUploader, TimeCorrection
    moments/                # Moment model, MomentsRepository, home, moment(38)
    pause/                  # BreathingEngine, intro(14), session(15/16), complete(17), check_in(18), support sheet
    privacy/                # privacy(33), consents, export, delete
```

### 6.3 Device transport (the swap point)

```dart
abstract class DeviceTransport {
  Stream<DeviceAdvert> scan({Duration timeout = const Duration(seconds: 10)});
  Future<DeviceLink> connect(String deviceId);
}
abstract class DeviceLink {
  Stream<WearableMessage> get messages;
  Stream<LinkState> get state;        // connecting, open, closed(reason)
  Future<void> send(PhoneMessage m);
  Future<void> close();
}
```

- `WebSocketTransport` — the demo. `scan()` opens the socket and yields the ADVERT.
- `SimTransport` — an in-process Dart port of the wearable logic (§5.2), used for "Try a demo moment" (no wearable) and for tests.
- `BleTransport` — stub that throws `UnimplementedError` with a comment pointing to §4.3.

### 6.4 Connection state machine (DeviceCubit)

States: `notPaired → scanning → pairing → linked → connecting → connected ⇄ syncing → outOfRange → reconnecting → connected`.
- Reconnect while app is in foreground: every 3 s, backing off to 15 s.
- `outOfRange` when the socket closes with 4000 or 30 s without PONG.
- On `connected`: send `HELLO`, wait `HELLO_OK`, compute time offset (§6.5), send `TIME_SET`, then `REQ_SINCE(lastAckedSeq, epoch)` → `syncing`.

### 6.5 Time correction

On `HELLO_OK`: `rttMid = (sendTime + receiveTime) / 2`; `offsetMs = rttMid − deviceNowMs`. For each event: `correctedTimeMs = deviceTimeMs + offsetMs`. Store **both**. Show corrected time everywhere. If `|offsetMs| > 60 000`, log `clock offset −2:00:03 corrected`.

### 6.6 Sync engine (the heart — unit test it thoroughly)

```
on EVENT e:
  in one DB transaction:
    insert into events (event_id PK, device_id, epoch, seq, device_time, corrected_time, received_at, source)
      ON CONFLICT(event_id) DO NOTHING
    if inserted: insert into outbox(kind='event', ref=event_id)
  if not inserted: log "duplicate ignored seq=…"
  if live and corrected_time >= now − 5 min: emit MomentNoticed(event)   # §6.8
  schedule ack (debounce 300 ms, or immediately on SYNC_DONE)

ack():
  upTo = highest seq s such that every seq in (lastAckedSeq, s] exists for (device, epoch)
  if upTo > lastAckedSeq:
    send ACK(upTo, epoch); persist lastAckedSeq = upTo     # only ever after commit
  if a gap remains: after 2 s send REQ_SINCE(lastAckedSeq, epoch) again

new epoch seen (ADVERT.epoch > stored): reset lastAckedSeq = 0 for that device, log "wearable reset".
```

Rules: never ACK before commit; never delete local events because of an ACK; duplicates are harmless.

### 6.7 Outbox uploader

- Tables: `outbox(id, kind: event|session|checkin|consent, ref, created_at, attempts, next_try_at, sent_at, last_error)`.
- Loop: on new item, every 5 s, and on connectivity change: take ≤ 50 unsent, `POST /v1/events/batch` (or sessions/checkins/consents), mark `sent_at` on 2xx.
- Network error or 5xx: `next_try_at = now + min(60 s, 2^attempts s)`. 4xx: park with `last_error`, log.
- **Replay outbox** (sync log screen, demo only): re-POST the last 10 *sent* events. Server answers duplicates; log `server: 0 new · 10 duplicates ignored`.

### 6.8 Moments

- A **moment** is an event whose corrected time is within 5 minutes when it reaches the phone. Older events are stored and listed as "Noticed while away".
- On a moment: if app in foreground → Home banner (and a top snackbar with "Open" on other screens); if background → local notification, silent: title "Your ONDA+ noticed a change", body "Take a moment?". Tap → screen 38.
- Home counts: *moments noticed* = events today (corrected time, local day); *pauses taken* = sessions today with ≥ 1 completed breath.

### 6.9 Breathing engine (screens 15/16 are one screen with two phases)

- Pattern: **in 4 s, out 6 s**, **12 breaths = 2:00**. Constant `BreathPattern(inSec: 4, outSec: 6, breaths: 12)` — marked "demo pattern"; ONDA+ will confirm.
- Ticker drives: phase (`in`/`out`), per-phase countdown (4→1, 6→1), breath index, total remaining (mm:ss).
- Circle: scale 0.74 → 1.0 over the inhale (easeInOut), 1.0 → 0.74 over the exhale. Respect `MediaQuery.disableAnimations` (no scaling, text only).
- **Pause** freezes everything; button label becomes **Resume**.
- **End session** → saves session `endedEarly=true` → 18.
- Completion → saves session → 17.
- Session record: `{sessionId, momentEventId?, startedAt, endedAt, plannedBreaths:12, completedBreaths, endedEarly, pattern:{inSec:4,outSec:6}}` → outbox.

### 6.10 Check-in and support

- Answers: `better | same | worse | skipped`, saved with `sessionId` → outbox.
- **Worse** → support bottom sheet (§10.18) before returning Home.

### 6.11 Routes (go_router)

| Route | Screen | Design file |
|---|---|---|
| `/welcome` | 2 Welcome | 02 |
| `/invite` | Invite code | (spec §10.2) |
| `/privacy-intro` | 4 Privacy first | 04 |
| `/pair` | 6 Meet your ONDA+ | 06 |
| `/connect` | 7 Almost ready | 07 |
| `/ready` | 9 You're ready | 09 |
| `/home` (tab) | 10 Home | 10 |
| `/pause` (tab) → `/pause/intro` | 14 Take a moment | 14 |
| `/pause/session` | 15/16 Breathing | 15, 16 |
| `/pause/complete` | 17 Pause complete | 17 |
| `/pause/check-in` | 18 How are you now | 18 |
| `/device` (tab) | Device — connected or 13 | 13 + §10.11 |
| `/device/sync` | 35 Sync your moments | 35 |
| `/device/log` | Sync log (demo view) | 90 |
| `/privacy` (tab) | 33 Privacy and data | 33 |
| `/moment/:eventId` | 38 Something has changed | 38 |

Start route: `/welcome` if no token, `/pair` if token but no bond, else `/home`.
Tabs: Home · Pause · Device · Privacy (Insights and You are hidden for the pilot).

### 6.12 Screen priority

- **P0 (needed for the demo video):** 6, 7, 9, 10, 13 + Device connected, 35, Sync log, 38, 14, 15/16, 17, 18.
- **P1 (complete the set):** 2, Invite, 4, 33 (with export, delete, research consent), Support sheet.
Build P0 first, but ship all of them.

---

## 7. Backend (`apps/backend`)

### 7.1 Prisma schema

```prisma
model Participant {
  id          String   @id @default(uuid())
  pseudoId    String   @unique            // e.g. "P-7F3A9C", shown everywhere
  createdAt   DateTime @default(now())
  deletedAt   DateTime?
  devices     Device[]
  events      Event[]
  sessions    Session[]
  checkins    Checkin[]
  consents    Consent[]
}
model Identity {                          // kept apart from data; admins see it only on Invites
  participantId String @id
  email         String?
  inviteCode    String
}
model Invite {
  code        String   @id                // "ABCD-1234"
  email       String?
  createdAt   DateTime @default(now())
  expiresAt   DateTime                    // +24 h
  usedAt      DateTime?
  revokedAt   DateTime?
}
model Device {
  id            String @id @default(uuid())
  participantId String
  deviceId      String                    // "VW-01"
  pairedAt      DateTime @default(now())
  participant   Participant @relation(fields: [participantId], references: [id])
  @@unique([participantId, deviceId])
}
model Event {
  eventId        String   @id             // dedupe key
  participantId  String
  deviceId       String
  epoch          Int
  seq            Int
  deviceTime     DateTime
  correctedTime  DateTime
  receivedAt     DateTime @default(now())
  kind           String                   // "change_detected"
  participant    Participant @relation(fields: [participantId], references: [id], onDelete: Cascade)
}
model Session {
  sessionId        String @id
  participantId    String
  momentEventId    String?
  startedAt        DateTime
  endedAt          DateTime
  plannedBreaths   Int
  completedBreaths Int
  endedEarly       Boolean
  patternInSec     Int
  patternOutSec    Int
  participant      Participant @relation(fields: [participantId], references: [id], onDelete: Cascade)
}
model Checkin {
  checkinId     String @id
  participantId String
  sessionId     String?
  answer        String                   // better | same | worse | skipped
  at            DateTime
  participant   Participant @relation(fields: [participantId], references: [id], onDelete: Cascade)
}
model Consent {
  id            String @id @default(uuid())
  participantId String
  purpose       String                   // "app" | "research"
  version       String                   // "2026-12-01"
  granted       Boolean
  at            DateTime @default(now())
  participant   Participant @relation(fields: [participantId], references: [id], onDelete: Cascade)
}
model UploadStat {
  id          Int @id @default(autoincrement())
  at          DateTime @default(now())
  participantId String
  stored      Int
  duplicates  Int
}
model AuditLog {
  id        Int      @id @default(autoincrement())
  at        DateTime @default(now())
  actor     String                     // "participant:P-7F3A9C" | "admin" | "system"
  action    String                     // "invite.create", "events.upload", ...
  target    String?
  details   Json
  prevHash  String
  hash      String                     // sha256(prevHash + canonical JSON of {at,actor,action,target,details})
}
```

### 7.2 Endpoints (all under `/v1`, JSON)

Participant (Bearer JWT, 30 days):

| Method & path | Body → Response | Notes |
|---|---|---|
| `POST /auth/invite/redeem` | `{code}` → `{participantId, pseudoId, accessToken}` | 404 unknown, 410 expired/used/revoked with `{reason}`. Marks used. Audit. |
| `POST /devices` | `{deviceId}` → `{ok}` | Called after PAIR_OK. |
| `POST /events/batch` | `{events:[{eventId, deviceId, epoch, seq, deviceTime, correctedTime, kind}]}` → `{stored, duplicates, storedIds, duplicateIds}` | `INSERT … ON CONFLICT (eventId) DO NOTHING RETURNING`. Writes UploadStat + audit. Max 100. |
| `POST /sessions` | session → `{ok, duplicate}` | idempotent by sessionId |
| `POST /checkins` | checkin → `{ok, duplicate}` | idempotent by checkinId |
| `POST /me/consents` | `{purpose, version, granted}` → `{ok}` | append-only history |
| `GET /me/export` | → `{participant, consents, devices, events, sessions, checkins}` | audit |
| `DELETE /me` | → `{ok}` | hard-delete events/sessions/checkins/devices, soft-delete participant, delete Identity. Audit keeps the action, not the data. |
| `GET /health` | → `{ok:true}` | used by the app's Server status |

Admin (Bearer admin JWT, 12 h; login needs password **and** TOTP — this is the "mandatory MFA"):

| Method & path | Notes |
|---|---|
| `POST /admin/login` `{password, totp}` | `otplib` TOTP check |
| `GET /admin/overview` | `{participants, eventsStored, duplicatesIgnored, lastUploadAt, invitesOpen}` |
| `GET/POST /admin/invites`, `POST /admin/invites/:code/revoke` | create = random `XXXX-XXXX` (no 0/O/1/I), 24 h, optional email |
| `GET /admin/participants` | pseudoId, device, last upload, counts. **No email here.** |
| `DELETE /admin/participants/:id` | same as DELETE /me |
| `GET /admin/sync-inspector?after=<iso>` | **Only when `DEMO_MODE=true`**, else 404. Recent events (pseudoId, deviceId, epoch, seq, eventId, correctedTime, receivedAt) + totals. |
| `GET /admin/audit`, `POST /admin/audit/verify` | verify recomputes the chain → `{ok, brokenAt?}` |

Dev only (`DEMO_MODE=true`): `POST /dev/invite` → `{code}` for quick testing.

### 7.3 Backend rules

- CORS: allow `localhost:5173` and `localhost:5174`.
- Validation: `class-validator` DTOs; reject unknown fields.
- No employer role or endpoint exists. Admin routes never return physiological data beyond the demo sync inspector's event markers.
- Seed script: 1 admin (from env), 0 participants, 1 open invite printed to console.

---

## 8. Admin web (`apps/admin-web`)

Desktop web app, 1280 wide, fluid down to 1024. Same tokens as §9 (paper background, white cards, ONDA blue). Left sidebar 240 wide (navy `#0B1B33`, white text, ring mark + "ONDA+ Admin"), content area padding 32.

| Page | Content |
|---|---|
| **Login** | Centered card 400 wide: "ONDA+ Admin", Password field, 6-digit code field ("Authenticator code"), primary "Sign in". Error text `#A4421A`. |
| **Overview** | 4 stat cards (Participants, Events stored, Duplicates ignored, Open invites) 30/36 800 numbers; "Last upload 12 s ago". |
| **Invites** | "Create invite" (optional email) → shows code in a mono chip with Copy. Table: Code · Email · Created · Expires (countdown) · Status chip (Open/Used/Expired/Revoked) · Revoke. |
| **Participants** | Table: Pseudonymous ID · Device · Events · Pauses · Last upload · Delete (confirm dialog). Note above table: "Identities are stored separately and never shown next to data." |
| **Sync inspector** (demo) | Banner "Demo view — not part of the pilot admin console". Live table (poll 2 s): Received · Pseudonymous ID · Device · Seq · Event ID (mono) · Device time · Corrected time. New rows highlight `#EEF4FC` for 3 s. Top counters: Stored · Duplicates ignored (big numbers). |
| **Audit log** | Table: Time · Actor · Action · Target · Hash (first 10). "Verify chain" button → green "Chain intact" or red "Broken at #N". |

---

## 9. Design system (exact)

### 9.1 Colour tokens

| Token | Hex | Use |
|---|---|---|
| `navy` | `#0B1B33` | Headings, body ink on light screens |
| `deepBlue` | `#0C2550` | Background of calm screens (38, 14, 15, 16, 17), Home moment banner |
| `deepBlueRaised` | `#13386F` | Inner circles and tiles on deep blue |
| `deepLine` | `#1E4380` | Borders, inactive progress on deep blue |
| `onDeepBody` | `#CFDBEE` | Body text on deep blue |
| `onDeepMuted` | `#A9B8CF` | Secondary text on deep blue |
| `primary` | `#1565D8` | Primary buttons, links, active tab, toggles |
| `primaryPressed` | `#0F4FAE` | Pressed/hover |
| `sky` | `#22B5E8` | Ring motif only (never text) |
| `skyLight` | `#5CC8F0` | Ring motif and active progress on deep blue |
| `paper` | `#F7F9FC` | App background (light screens) |
| `surface` | `#FFFFFF` | Cards, tab bar |
| `mist` | `#EEF4FC` | Tinted cards, icon tiles |
| `border` | `#E2E8F1` | Card borders, back button |
| `divider` | `#EEF1F6` | Row dividers inside cards |
| `borderStrong` | `#C8D7EE` | Secondary button border |
| `textMuted` | `#5A6B82` | Captions, inactive tab |
| `textBody` | `#3F5068` | Body text on mist |
| `chevron` | `#8A99AE` | Row chevrons |
| `track` | `#EDF0F5` | Progress track, neutral chip bg |
| `success` / `successBg` / `successDot` | `#136B47` / `#E4F4EC` / `#1E9E63` | Connected, Better |
| `warning` / `warningBg` / `warningDot` | `#8A4B08` / `#FCF1DE` / `#C77A12` | Phone not nearby, storage full, battery low |
| `worse` / `worseBg` | `#A4421A` / `#FCEDE6` | Worse option, destructive |
| `logBg` | `#0F1B2D` | Sync log panel |

All text pairs above pass WCAG AA (4.5:1). Never put text on `sky`.

### 9.2 Typography — Plus Jakarta Sans

| Style | Size/line | Weight | Tracking | Use |
|---|---|---|---|---|
| `display` | 40/46 | 800 | −1.2 | Welcome headline |
| `heroCalm` | 34/40 | 800 | −1.0 | 38, 17 headlines |
| `heroReady` | 36/42 | 800 | −1.0 | 9 headline |
| `h1` | 30/36 | 800 | −0.8 | Screen titles |
| `h2` | 24/30 | 800 | −0.5 | Section headline (13) |
| `breathNumber` | 64/72 (in) · 56/64 (out) | 800 | −2 | Breath countdown |
| `stat` | 30/36 | 800 | 0 | Home counts |
| `tileStat` | 22 | 800 | 0 | 17 tiles |
| `title` | 17/24 | 700 | 0 | Card titles, big options |
| `rowTitle` | 15/20 | 700 | 0 | List row titles |
| `button` | 16 | 700 | 0 | Primary/secondary |
| `body` | 16/24 | 400 | 0 | Body |
| `bodySmall` | 15/22 | 400 | 0 | Subtitles |
| `caption` | 13/18 | 400–600 | 0 | Row subtitles |
| `micro` | 12/18 | 400–700 | 0 | Footnotes, chips |
| `overline` | 12 | 700 | +2 | "SECONDS" |
| `tab` | 11.5 | 600 / 700 active | 0 | Tab labels |

### 9.3 Layout, shape, motion

- Design frame: **390 × 844**. Horizontal padding **24**. Top padding 20–24, bottom 32–40 (plus safe area).
- Spacing steps: 4, 6, 8, 10, 12, 14, 16, 18, 22, 24, 28.
- Radius: primary/secondary buttons **16**; cards **18**; small cards/tiles **14–16**; icon tiles **10** (36 px), **12** (40–44 px); back button **14**; chips **999**.
- No shadows, no gradients, no glows. Borders are 1 px.
- Motion: breathing scale as §6.9; cue pulse 1.6 s ease-out; screen transitions default platform. All motion off when reduce-motion is on.
- Touch targets ≥ 44 px.

### 9.4 Components

| Component | Spec |
|---|---|
| **PrimaryButton** | 56 high, full width, radius 16, `primary` bg, white `button` text. On deep blue: white bg, `deepBlue` text. Disabled: bg `#B9CDEE`. |
| **SecondaryButton** | 52 high, radius 16, white bg, 1 px `borderStrong`, `primary` text 15/700. On deep blue: transparent, 1 px `deepLine`, white text. |
| **TextButton** | 44–48 high, `primary` 14–15/600 (white on deep blue). |
| **BackButton44** | 44×44, radius 14, white bg, 1 px `border`, chevron-left 20 px stroke 2 `navy`. On deep blue: transparent, 1 px `deepLine`, white chevron. |
| **BrandMark** | Ring: circle r 8.5 stroke 3 `sky` + dot r 2 at top-right (26×26 box) + "ONDA+" 17/800 −0.2. **Placeholder** until ONDA+ supplies the official logo file. |
| **Card** | white, 1 px `border`, radius 18, padding 16–18. |
| **MistCard** | `mist` bg, radius 18, padding 12–16, no border. |
| **ListRow** | height 52–62, padding 0 16, icon tile 36 (`mist`, radius 10, icon 18 `primary`), title `rowTitle`, subtitle `caption` `textMuted`, trailing chevron 16 `chevron` or value; divider `divider`. |
| **Chip** | radius 999, padding 4–7 × 10–12, `micro` 700. Variants: success, warning, neutral (`track` / `textBody`), info (`mist` / `primary`). Status chips may lead with an 8 px dot. |
| **Switch** | platform switch, active `primary`. |
| **SegmentedControl** | track `#EDF1F7` radius 14 padding 4; segment 44 high radius 11; selected = white bg + 1 px `borderStrong` + `primary` 15/700 text. |
| **ProgressBar** | 8 high, radius 4, `track` bg, fill `primary` (sync) or `sky` (storage). |
| **BreathProgress** | 12 segments 20×5, gap 4, radius 3, active `skyLight`, rest `deepLine`. |
| **RingHero** | Concentric: outer 1 px circle (`border` light / `deepLine` dark), middle ring stroke 10–12 `sky`, inner fill (`mist` light / `deepBlueRaised` dark), optional 12 px dot top-right (`primary` / `skyLight`). |
| **TabBar** | height 84 incl. 26 bottom inset, white, top 1 px `border`, 4 equal items: icon 22 stroke 1.9 + label `tab`; active `primary`, inactive `textMuted`. |
| **WarningBanner** | `warningBg`, radius 14, padding 12 14, icon 18 `warning`, text 13/18 `warning`. |
| **WearableIllustration** | Flat: strap rect 176×36 r 18 `#C8D7EE`; pod 84×72 r 20 `navy`; inner 66×54 r 14 `#13284A`; ring r 10 stroke 3.5 `sky`. (exact SVG in 06/13 references) |

### 9.5 Accessibility

- Every icon-only button has a semantic label ("Back", "Settings").
- Text scales with system font size up to 130% without clipping (use flexible layouts, not fixed heights for text).
- Colour is never the only signal (chips have text; Done/Checking have labels).
- Breathing screen announces phase changes to screen readers ("Breathe in, 4 seconds").

---

## 10. Screens (exact)

Each screen: open the matching `design-reference` file and match it. Copy below is final; use it verbatim.

### 10.1 — 2 Welcome (`/welcome`) · light · ref 02
- Row: BrandMark (left) · Chip info "Invite-only pilot" (right).
- RingHero light: outer 260, middle 196 (stroke 12), inner 124 `mist`, dot top-right.
- `display` "Take a moment." · `body` muted "ONDA+ helps you notice changes in your body's signals and gives you a moment to respond."
- PrimaryButton **Get started** → `/invite`. TextButton **I already have an account** → `/invite` (same flow in the demo).
- Vertical rhythm: `space-between` across 4 blocks.

### 10.2 — Invite code (`/invite`) · light · no reference (build in the same style)
- BackButton44 → `/welcome`.
- `h1` "Enter your invite code" · `bodySmall` muted "You'll find it in your ONDA+ invite email. Codes work once and expire after 24 hours."
- Text field: 56 high, radius 14, 1 px `#D5DFEC`, focus 2 px `primary`, white bg, 20/600 tracking +4, uppercase, placeholder "ABCD-1234", auto-format the dash.
- Errors (13, `worse`): "We couldn't find that code." / "That code has expired. Ask for a new invite." / "That code has already been used."
- PrimaryButton **Continue** (disabled until 8 chars) → redeem → store token → `/privacy-intro`.

### 10.3 — 4 Privacy first (`/privacy-intro`) · light · ref 04
- BackButton44 · right "Step 1 of 3" (13/600 muted).
- `h1` two lines "Your signals." / "Your choice." · `bodySmall` muted "Your privacy comes first."
- Card with 3 ListRows (62 high, chevrons → `/privacy`): "Understand what we collect" / "What's needed and why." · "Choose optional research" / "A separate, optional choice." · "Control and delete your data" / "Download or delete it any time."
- MistCard: building icon tile (white) · "Your employer can't see your data" / "Not your moments, not your physiological data."
- Checkbox (22 px, `primary`) + label 13/19 `textBody`: "I agree to my data being used to run the app, as set out in the Privacy Notice." **Required** — Continue disabled until checked. No Skip.
- PrimaryButton **Continue** → `POST /me/consents {purpose:"app", version:"2026-12-01", granted:true}` → `/pair`. TextButton **Review privacy details** → `/privacy`.

### 10.4 — 6 Meet your ONDA+ (`/pair`) · light · ref 06
- Row: BackButton44 · "Step 2 of 3" · TextButton "Skip to demo" (→ SimTransport demo, then `/ready`).
- `h1` "Meet your ONDA+." · `bodySmall` muted "Let's connect your wearable."
- Illustration: outer circle 228 (1 px `border`), inner 176 `mist`, WearableIllustration 150×104.
- Card: Bluetooth icon tile 40 · "Turn on Bluetooth" / "Keep your ONDA+ close to your phone." While scanning, replace subtitle with "Looking for your ONDA+…"; when found: "Found ONDA+ wearable (virtual) · VW-01" + success chip "Found".
- PrimaryButton **Connect ONDA+** → scan → PAIR_REQUEST → PAIR_OK → store bond → `POST /devices` → `/connect`. Loading state: spinner + "Connecting…". Failure: WarningBanner "Couldn't connect. Check the virtual wearable is running and in range." + Try again.
- TextButton **Need help?** (shows a bottom sheet with the 3 setup tips). Footer row (top divider): phone icon · "iOS 16+ and Android 9+." · link "Check your phone".

### 10.5 — 7 Almost ready (`/connect`) · light · ref 07
- BackButton44 · "Step 3 of 3". `h1` "Almost ready." · `bodySmall` "Your ONDA+ is connected."
- Label 13/700 muted "Which wrist will you wear it on?" + SegmentedControl Left wrist / Right wrist (stored locally; sent nowhere in the demo).
- Card, 4 rows (60 high):
  - Connected / "Securely paired to your account" / green check circle 26.
  - Battery / "About {n}% left" / "{n}%" (from STATUS).
  - Signal check / "Checking skin contact…" / spinner 22 → after 2 s "Good contact" + check. (Demo: simulated; real value depends on the device protocol.)
  - Wear position / "{Left|Right} wrist" / check.
- WarningBanner-style MistCard: info icon · "Wear it snug, in contact with your skin."
- PrimaryButton **Continue** → `/ready`. TextButton "Need help with my device?".

### 10.6 — 9 You're ready (`/ready`) · light · ref 09
- BrandMark. RingHero: outer 224, ring 172 stroke 12 `sky`, check icon 44 `primary` centered, dot.
- `heroReady` "You're ready." · `body` muted "Your ONDA+ is yours to use, in your own way."
- Pill (`mist`): small ring 18 (stroke 3 `sky`) + "means \"take a moment\"" 14/600 `textBody`.
- PrimaryButton **Go to Home** → `/home`. SecondaryButton **Try a demo moment** → creates one SimTransport event and opens 38. Micro muted "The demo uses sample data, not yours."

### 10.7 — 10 Home (`/home`) · light · tab · ref 10
- Row: BrandMark · device pill (40 high, white, 1 px border, radius 999, 13/600): green dot "Connected · 82%" / amber dot "Not nearby" / amber "Storage full" / amber "Battery low · 12%". Tap → `/device`.
- `h1` "Your day" · `caption` muted date "Tuesday, 1 December" (`EEEE, d MMMM`).
- Stats card (2 columns, divider between): `stat` number + caption "moments noticed" · "pauses taken".
- Moment banner (only if a moment < 5 min old is unhandled): `deepBlue` bg radius 18 padding 16: ring 40 (stroke 4 `sky`) · "A moment was noticed" 15/700 white · "{n} min ago" 13 `onDeepMuted` · white button 40 high "Open" → `/moment/:id`.
- "Today" (14/700 muted) list, rows 52: time (13/600 muted, 46 wide) · label 15 · chip. Labels/chips: "Pause, 2 min" + Better/Same/Worse/No check-in; "Not now" + neutral "Skipped"; "Noticed while away" + neutral "Saved". Newest first, max 5; empty state: "No moments yet today." caption muted.
- PrimaryButton with small white ring icon **Take a moment** → `/pause/intro`.
- TabBar (Home active).

### 10.8 — 38 Something has changed (`/moment/:eventId`) · deepBlue · ref 38
- Row: BrandMark (ring `skyLight`, white text) · "{n} min ago" 13/600 `onDeepMuted`.
- RingHero dark: outer 272 (1 px `deepLine`), ring 212 stroke 10 `sky`, inner 140 `deepBlueRaised`, dot `skyLight`.
- `heroCalm` centered "Something has changed." · `body` `onDeepBody` "Try slowing down your breathing."
- PrimaryButton (white) **Take a moment** → `/pause/intro?moment=:id`. TextButton **Not now** → records skip → `/home`. Micro `onDeepMuted` centered "An invitation to pause, not a diagnosis."

### 10.9 — 14 Take a moment (`/pause/intro`) · deepBlue · ref 14
- Row: BackButton44 (dark) · "2 minutes" 14/600 `onDeepMuted`.
- RingHero dark 264 / 208 with centered "Take a" / "moment" 22/28 800.
- `h1` white centered "Slow your breathing." · `body` `onDeepBody` "Breathe in for 4 seconds and out for 6, for a short guided pause."
- Two outline chips (1 px `deepLine`, 13/600 `onDeepBody`): "12 breaths" · "Demo pattern".
- PrimaryButton (white) **Begin** → `/pause/session`. TextButton **Not now** → `/home`.

### 10.10 — 15/16 Breathing (`/pause/session`) · deepBlue · refs 15, 16
- Row: "Guided pause" 16/700 · "{m:ss} left" 15/600 `onDeepMuted`.
- Outer circle 300 (1 px `deepLine`). Animated circle: max 256, fill `deepBlueRaised`, border 6 (`sky` inhale / `skyLight` exhale). Inside: "Breathe in" 22/700 or "Breathe out" 20/700 · countdown `breathNumber` · overline "SECONDS" `onDeepMuted`.
- Guidance `body` `onDeepBody` centered: inhale "Breathe in slowly through your nose." · exhale "Let your shoulders drop as you breathe out."
- BreathProgress (12 segments; the references show 6 bars, use 12) + caption 13/600 `onDeepMuted` "Breath {i} of 12 · in 4 s, out 6 s".
- PrimaryButton (white) **Pause** / **Resume**. TextButton **End session** → `/pause/check-in` (endedEarly).
- On completion → `/pause/complete`.

### 10.11 — Device, connected (`/device`) · light · tab · no reference (same layout as 13)
- Header row: `h1` "Device" · success chip with dot "Connected".
- Same illustration block as 13 but without the phone-off badge.
- `h2` "Your ONDA+ is connected." · `bodySmall` muted "New moments arrive as they happen."
- Card rows (56): Battery / "{n}%" (+ inline ProgressBar 60 wide) · Saved on your ONDA+ / "Waiting to sync" / "0 moments" · Last synced / "Just now".
- Warnings above the card when relevant: "Your ONDA+ storage is full. Bring your phone close to sync." / "Battery low ({n}%). Charge your ONDA+ soon."
- SecondaryButton **Sync now** (sends REQ_SINCE) · TextButton **Sync details** → `/device/sync`. TabBar (Device active).

### 10.12 — 13 Works on its own (`/device` when out of range) · light · ref 13
- Header: `h1` "Device" · warning chip with dot "Phone not nearby".
- Illustration: mist circle 136 + WearableIllustration 112×78 + white 44 badge (phone-off icon) bottom-right.
- `h2` "Works on its own." · `bodySmall` muted "Your ONDA+ keeps noticing changes and giving gentle cues while your phone is away."
- Card rows (56, no toggles — the app cannot change wearable settings while disconnected): Haptic cues / "Set on the wearable" / "On" (success) · Saved on your ONDA+ / "Waiting to sync" / "{n} moments" (last known) · Last synced / "{n} min ago".
- PrimaryButton **Reconnect** (forces a reconnect attempt) · TextButton **Sync details**. TabBar.

### 10.13 — 35 Sync your moments (`/device/sync`) · light · ref 35
- BackButton44. `h1` "Sync your moments" · `bodySmall` muted "Moments sync when your phone is nearby."
- Sync card: icon tile 40 (sync icon) · "Syncing…" / "Keep your ONDA+ and phone nearby." (idle: "Up to date" / "Last synced {time}") · ProgressBar + "{p}%" · caption "{a} of {b} moments synced · about {t} left" (idle: hide bar).
- Row card: pulse icon · "Moments" / "The only data that syncs in the pilot" · filled check.
- Settings card: "Sync automatically" / "When your phone is nearby" (Switch, default on) · "Use mobile data" / "If Wi-Fi isn't available" (Switch, default off; stored locally).
- "Recent syncs" card: up to 3 rows "Today, 09:21 — 47 moments" (from local sync history).
- Footer TextButton **Open sync log (demo view)** → `/device/log`.

### 10.14 — Sync log (`/device/log`) · light · ref 90 (restyle to v2 tokens)
- BackButton44 · `h1` (22/800) "Sync log" · info chip "Demo view".
- 2×2 status grid (cards radius 14): Wearable (Connected/Out of range) · Last saved (Event #{seq}) · Outbox ({n} waiting) · Server (Online/Offline via `/health`).
- Log panel `logBg`, radius 16, padding 16, JetBrains Mono 11.5/20, auto-scroll, last 200 lines. Format `HH:mm:ss  → TIME_SET 14:31:58` with colours: sent `#8FB0F5`, received `#DCE5FB`, ok `#7FD1A8`, warning `#F2C46B`, time `#8C9BB3`.
- SecondaryButton **Replay outbox** (§6.7). Micro muted centered "Demo view for the preview. Participants never see this screen."

### 10.15 — 17 Pause complete (`/pause/complete`) · deepBlue · ref 17
- BrandMark (dark). RingHero dark 200 / 152 stroke 10 `sky` with white check 48.
- `heroCalm` "Pause complete." · `body` `onDeepBody` "You made space for yourself."
- 3 tiles (`deepBlueRaised`, radius 16, padding 14 10): "{m:ss}" / "paused" · "{n}" / "breaths" · "Saved" / "to your day".
- PrimaryButton (white) **Continue** → `/pause/check-in`. SecondaryButton (dark) **Take another moment** → `/pause/intro`.

### 10.16 — 18 How are you now (`/pause/check-in`) · light · ref 18
- Success chip with check "Pause complete · {m} min" (or neutral "Pause ended early" when endedEarly).
- `h1` (32/38) "How are you now?" · `bodySmall` muted "A quick check-in. There's no right or wrong answer."
- 3 option cards (white, radius 18, padding 14 16, icon tile 44 radius 12, chevron):
  - **Better** / "I feel a bit calmer" — tile `successBg`, arrow-up `success`.
  - **Same** / "About the same as before" — tile `mist`, dash `primary`.
  - **Worse** / "Still stressed? We'll show you support." — tile `worseBg`, arrow-down `worse`.
- SecondaryButton (neutral text `textBody`, border `#D5DFEC`) **Skip for now**. Micro muted "Skips and shorter pauses are saved separately."
- Better/Same/Skip → save → `/home`. Worse → save → Support sheet.

### 10.17 — 33 Privacy and data (`/privacy`) · light · tab · ref 33
- `h1` "Privacy and data".
- 3 tiles (white, radius 14, padding 12): lock "Encrypted" · pin "Stored in the UK" · id card "Pseudonymised".
- Card: "Research use" (label) / "Share pseudonymised data with the research team. Optional, and separate from using the app." + Switch → `POST /me/consents {purpose:"research"}` with confirm sheet.
- "Your data" (14/700 muted) card rows 52 with chevrons: **Download my data** (GET /me/export → share sheet `onda-export-YYYY-MM-DD.json`) · **Delete my account** (confirm dialog, then DELETE /me, wipe local DB + secure storage → `/welcome`) · **Retention and consent history** (simple list screen of consents + retention text placeholder "[Retention schedule from ONDA+]").
- MistCard: building icon · "Your employer has no access to your individual data."
- TextButton "Read the Privacy Notice" (opens placeholder screen "[Privacy Notice from ONDA+]").
- TabBar (Privacy active).
- Delete dialog copy: title "Delete your account?" · body "This removes your moments, pauses and check-ins from this phone and our servers. Some records may be kept where the law requires." · buttons "Delete account" (`worse`) / "Cancel".

### 10.18 — Support sheet (after Worse) · light bottom sheet · no reference
- White, top radius 24, padding 24, drag handle.
- `h2` "You don't have to manage this alone." · `body` muted "Support options will be added here by ONDA+ before the pilot."
- PrimaryButton **Back to Home** · SecondaryButton **Try another pause** → `/pause/intro`.
- (ONDA+ decides the real content — see decision #11.)

### 10.19 — Notifications copy
- Moment: title "Your ONDA+ noticed a change" · body "Take a moment?" · silent.
- No other notifications in the demo.

---

## 11. Data on the phone (Drift tables)

`events` (event_id PK, device_id, epoch, seq, device_time_ms, corrected_time_ms, received_at_ms, handled: none|opened|skipped) · `device_state` (device_id PK, epoch, last_acked_seq, bond_participant, last_status_json, last_seen_ms) · `sessions` · `checkins` · `consents` · `outbox` · `sync_log` (id, at_ms, dir, text; keep 200) · `sync_history` (at_ms, count).

---

## 12. Out of scope for the demo (say "built in the project")

Real Bluetooth (`BleTransport`), passkeys (demo uses invite code + JWT), production cloud, UK hosting, research store, OTA firmware, background reconnection on a real device, push notifications from a server, Insights/You tabs, community counts, employer anything.

---

## 13. Build order and checks

| # | Milestone | Done when |
|---|---|---|
| M1 | Repo, docker-compose, `packages/protocol` (types + JSON Schemas + 10 example messages) | `npm test` validates examples against schemas |
| M2 | Virtual wearable server + panel | Unit tests: buffer, REQ_SINCE ordering, ACK frees slots, full buffer drop, persistence across restart, all 9 controls. Panel works in browser. |
| M3 | Backend + Prisma + seed | e2e: invite redeem (ok/expired/used/revoked), batch upload dedupe (same batch twice → 0 new), sessions/checkins idempotent, export, delete, audit verify ok + broken detection |
| M4 | Admin web | Login with TOTP, invites create/revoke, participants, sync inspector live, audit verify |
| M5 | Mobile: theme + components + all routes with static data | Every screen matches its reference at 390×844 on iPhone 16 simulator |
| M6 | Mobile: transports, DeviceCubit, sync engine, outbox | Unit tests with SimTransport: out-of-order, duplicates, gap re-request, crash-before-ACK, epoch reset, clock offset, 5-minute moment rule, outbox backoff |
| M7 | Mobile: breathing engine, check-in, privacy, notifications | Breathing timing test with fake clock (12 × 10 s = 120 s); export/delete work |
| M8 | Demo rehearsal | All 7 steps in §2 pass in one take. Record the video. |

---

## 14. Running it

```bash
docker compose up -d                      # postgres
cd apps/backend && npm i && npx prisma migrate dev && npm run seed && npm run start:dev
cd apps/virtual-wearable && npm i && npm run dev     # server :8787 + panel :5174
cd apps/admin-web && npm i && npm run dev            # :5173
cd apps/mobile && flutter pub get && dart run build_runner build -d && \
  flutter run -d "iPhone 16" --dart-define=API_BASE=http://localhost:3000/v1 --dart-define=WEARABLE_WS=ws://localhost:8787/link
```

Add a root `Makefile` or `npm run demo` script that starts the first three together.

### Recording tips
- Arrange: panel left, Simulator right (iPhone 16, 100% scale), admin Sync inspector below.
- Say once, on camera: "This is a virtual wearable on the Mac. Only the Bluetooth link is replaced; everything else is the real code."
- Keep the sync log open in the app during steps 3, 5 and 6.
