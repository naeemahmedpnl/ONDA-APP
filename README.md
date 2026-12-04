# ONDA-APP

ONDA+ Pilot Preview: the participant **mobile app** (Flutter) and the **virtual wearable** (Node server + React control panel) that stands in for the Bluetooth device. Built by DevellumTech for ONDA+ (Quantum Canary Limited). Demo only: no real wearable and no real participant data.

The backend (NestJS + PostgreSQL) and admin web live in a separate repository.

| Part | Folder | Runs on |
|---|---|---|
| Mobile app (Flutter, iOS Simulator / Android emulator) | `apps/mobile` | simulator |
| Virtual wearable server + control panel | `apps/virtual-wearable` | `ws://localhost:8787`, panel `http://localhost:5174` |
| Link protocol (types, JSON Schemas, examples) | `packages/protocol` | used by the wearable and its tests |

`CLAUDE.md` is the build spec. `docs/OPEN_QUESTIONS.md` lists every decision the spec left open.

`docs/TEST_GUIDE.md` explains how the panel connects to the app, which messages stand in for Bluetooth, and how to test each demo step.

## Run

Node 20+, Flutter 3.x with Xcode.

```bash
cd packages/protocol && npm i && cd ../../apps/virtual-wearable && npm i && npm run dev
```

```bash
cd apps/mobile && flutter pub get && dart run build_runner build -d
```

```bash
cd apps/mobile && flutter run -d "iPhone 16" --dart-define=API_BASE=http://localhost:3000/v1 --dart-define=WEARABLE_WS=ws://localhost:8787/link
```

The app also needs the backend running on `http://localhost:3000/v1` (separate repo). On the Android emulator use `10.0.2.2` instead of `localhost`.

## Tests

```bash
cd packages/protocol && npm test
```

```bash
cd apps/virtual-wearable && npm test
```

```bash
cd apps/mobile && flutter test
```
