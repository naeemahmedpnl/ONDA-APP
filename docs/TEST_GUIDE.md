# ONDA+ Pilot Preview — Test guide (panel + mobile app)

Yeh guide batati hai ke virtual wearable panel app se kaise judta hai, Bluetooth jaise kaun se messages chalte hain, aur har feature ko kaise test karna hai. Acceptance tests `CLAUDE.md` §2 (demo script) mein hain; neeche wahi 7 steps hain.

---

## 1. Panel kya hai aur app se kaise judta hai

Asli ONDA+ wearable abhi bana nahi, is liye **panel ek "virtual wearable" hai** jo Mac par chalta hai. Is ke do hisse hain:

| Hissa | Address | Kaam |
|---|---|---|
| Wearable server (Node) | `ws://localhost:8787` | Asli device ki tarah events banata hai, buffer mein rakhta hai, app ko bhejta hai |
| Control panel (browser) | `http://localhost:5174` | Aap ke buttons: "Simulate", "In range", battery waghaira |

- **App aur wearable** `ws://localhost:8787/link` (WebSocket) se baat karte hain. **Yahi Bluetooth ki jagah hai.** Messages wahi hain jo baad mein asli Bluetooth (BLE) par jayenge, is liye asli device aane par sirf yeh ek connection (`DeviceTransport`) badlega, baqi app ka code wahi rahega.
- **Panel aur server** `ws://localhost:8787/control` se judte hain. Panel `{cmd, args}` bhejta hai, aur server har badlav par poori state (`{type:"STATE"}`) aur cue animation (`{type:"CUE"}`) wapas bhejta hai.

**Ahem:** phone ka asli Bluetooth use nahi hota. App mein "Turn on Bluetooth" sirf design ka text hai; phone par Bluetooth band ho tab bhi demo chalega.

---

## 2. Bluetooth jaise kaun se messages chalte hain

**Pehli dafa pairing (Connect ONDA+ dabane par):**

| # | Kaun bhejta hai | Message | Matlab |
|---|---|---|---|
| 1 | Wearable → App | `ADVERT` | "Main hoon": naam **ONDA+ wearable (virtual)**, ID **VW-01**, firmware **0.4.1**, battery, epoch |
| 2 | Wearable → App | `CHALLENGE` | Ek random number (nonce) |
| 3 | App → Wearable | `PAIR_REQUEST` | "Mujhe pair karo" (participant ka pseudo ID, jaise P-0D2DA9) |
| 4 | Wearable → App | `PAIR_OK` | Ek secret **bond key**. Dono taraf save hoti hai (phone par secure storage mein) |

**Har dobara connect par:**

| # | Message | Matlab |
|---|---|---|
| 5 | `HELLO` (App → W) | Bond key se bana proof (HMAC). Ghalat proof par `NOT_BONDED` error aur connection band |
| 6 | `HELLO_OK` (W → App) | Wearable ki ghari ka waqt aur status. Is se app ghari ka farq (clock offset) nikalti hai |
| 7 | `TIME_SET` (App → W) | Phone ka waqt. Wearable sirf log karti hai, apni ghari nahi badalti |
| 8 | `REQ_SINCE` (App → W) | "Seq N ke baad wale saare events bhejo" |
| 9 | `EVENT` (W → App) | Ek moment: eventId, seq, device time |
| 10 | `SYNC_DONE` (W → App) | "Saare purane events bhej diye" |
| 11 | `ACK` (App → W) | "Seq N tak sab **save** kar liya". Save hone ke **baad** hi bhejta hai |
| 12 | `ACK_OK` (W → App) | "Itne slots khali kar diye" |

**Hamesha chalne wale:** `STATUS` (battery, buffer kitna bhara, buffer full; har badlav par aur har 30 s), aur `PING`/`PONG` har 10 s. 30 s tak jawab na aaye to app samajhti hai link toot gaya.

**Asli Bluetooth mein yeh kahan jayenge (baad ke liye, `CLAUDE.md` §4.3):**

| GATT item | Kya le jayega |
|---|---|
| Event characteristic (notify) | `EVENT`, `SYNC_DONE` |
| Control characteristic (write) | `REQ_SINCE`, `ACK`, `TIME_SET`, `PAIR_REQUEST`, `HELLO` |
| Status characteristic (read, notify) | `STATUS`, `ADVERT` ki fields |
| Bonding | HMAC wali pairing ki jagah BLE LE Secure Connections |

**Yeh messages kahan dekhein:**
- **Panel → "Messages" box:** `→` matlab wearable ne bheja, `←` matlab phone se aaya. Hara `●` = sab theek, peela `○` = warning.
- **App → Device tab → Sync details → "Open sync log (demo view)":** yahan `→` matlab phone ne bheja. Upar 4 boxes hain: Wearable connected ya nahi, aakhri saved event, outbox mein kitne waiting, aur server online ya offline.

---

## 3. Panel ke controls

| Control | Kya karta hai |
|---|---|
| **Simulate a detected change** | Ek naya event banata hai aur ring pulse karti hai. Phone juda ho to foran bhejta hai, warna buffer mein "Waiting for phone" |
| **In range** (switch) | OFF = phone door chala gaya. Connection band (code 4000) aur naya connection mana hai |
| **Battery** (slider) | Battery badalta hai. App mein % aur 20% ya kam par "Battery low" |
| **Clock offset** | Wearable ki ghari 2 h peeche ya aage. App ko phir bhi sahi waqt dikhana chahiye |
| **Fill buffer** | 20 ke 20 slots bhar deta hai, phir "Storage full" |
| **Send duplicate** | Aakhri event dobara bhejta hai; app ko ignore karna chahiye |
| **Send out of order** | 2 events ulti tarteeb mein bhejta hai; app ko sahi tarteeb mein save karna chahiye |
| **Drop link mid-sync** | Agli sync mein aadhe events bhej kar connection tod deta hai |
| **Reset wearable** | Buffer aur bond saaf, naya epoch, seq phir 1 se |

---

## 4. Sab kuch chalana

Zaroorat: Docker, Node 20+, Flutter, Xcode (iOS Simulator).

### A. Ek hi repo (`onda-pilot-preview`, sab apps `apps/` mein)

Pehli dafa: `npm run setup`. Phir teen terminal:

```bash
npm run backend
```

```bash
npm run demo:services
```

```bash
make mobile DEVICE="iPhone 18 Pro"
```

Naya invite code: `npm run invite`. Admin login ka 6-digit code: `npm run totp`.

### B. Alag repos (ONDA-Backend + ONDA-APP)

**ONDA-Backend** (backend root par, admin web `admin-web/` mein):

```bash
cp .env.example .env && docker compose up -d --wait
```

```bash
npm i && npx prisma migrate deploy && npm run seed && npm run start:dev
```

```bash
cd admin-web && npm i && npm run dev
```

Invite code: `curl -s -X POST http://localhost:3000/v1/dev/invite`. Admin code: `npm run --silent totp`.

**ONDA-APP** (mobile app + virtual wearable):

```bash
cd apps/virtual-wearable && npm i && npm run dev
```

```bash
cd apps/mobile && flutter pub get && dart run build_runner build -d && flutter run -d "iPhone 18 Pro" --dart-define=API_BASE=http://localhost:3000/v1 --dart-define=WEARABLE_WS=ws://localhost:8787/link
```

Android emulator par `localhost` ki jagah `10.0.2.2` likhein.

### Phir browser mein kholein

- Panel: `http://localhost:5174`
- Admin web: `http://localhost:5173` → **Sync inspector**

**⚠️ Shuru karne se pehle panel par Clock offset "On time" aur In range ON ho, aur battery 82% ke qareeb.** Pichla test kuch aur chhod gaya ho to **Reset wearable** dabayein (phir app ko dobara pair karna hoga).

---

## 5. Test kaise karein (features ke hisaab se)

| # | Feature | Kya karein | Kya hona chahiye ✅ |
|---|---|---|---|
| 1 | **Onboarding + pairing** | App: Get started → invite code → Privacy (checkbox) → Connect ONDA+ | "Found ONDA+ wearable (virtual) · VW-01", phir Almost ready: Connected ✓, battery %, wrist. Phir You're ready → Home. Panel par **"Phone linked"** |
| 2 | **Wearable akela kaam karti hai** | Panel: In range OFF, phir Simulate 3 baar | Har baar ring pulse, buffer 1 → 2 → 3 "Waiting for phone". App ka Device tab: **"Works on its own"**, chip "Phone not nearby" |
| 3 | **Catch-up, bina gap ya duplicate** | Panel: In range ON | 5 second ke andar app dobara judti hai. Log mein TIME_SET → REQ_SINCE → 3 EVENT (tarteeb se) → SYNC_DONE → **ek** ACK. Panel buffer: "Acknowledged" phir ghaib |
| 4 | **Live moment aur breathing** | Panel: Simulate 1 baar (in range) | Home par "A moment was noticed" (app background mein ho to notification). Open → Something has changed → Take a moment → Begin → 2 minute saans (andar 4 s, bahar 6 s, 12 dafa) → Pause complete → How are you now? → Home list mein naya row |
| 5 | **Outbox aur retry** | Backend band karein (Ctrl+C), Simulate 2, backend dobara chalayein | Sync log: "Outbox 2 waiting", Server Offline. Restart ke baad khud upload, aur Sync inspector mein har event **ek hi dafa**. Phir app mein **Replay outbox**: server "duplicates ignored" kehta hai aur inspector ka count nahi barhta |
| 6 | **Crash ya link tootne par kuch nahi khota** | In range OFF → Simulate 5 → **Drop link mid-sync** → In range ON. Ya sync ke dauran Xcode se app band karke dobara kholein | Wearable bina ACK wale events dobara bhejti hai, app eventId se duplicate pehchaan kar ignore karti hai. Na koi event gum, na do dafa |
| 7 | **Ghari, buffer, battery** | Clock "2 h behind" → Simulate. Phir Fill buffer. Phir battery 12% | App mein waqt sahi (2 h ghalat nahi), log mein "clock offset −2:00:00 corrected". Device tab aur Home chip par **Storage full** aur **Battery low** |

### Extra checks

- **Send duplicate:** sync log mein "duplicate ignored seq=…", aur Home ki ginti nahi barhti.
- **Send out of order:** dono events save hote hain, aur ACK tab jata hai jab beech mein koi gap na ho.
- **Reset wearable:** app log mein "wearable reset". Naya epoch shuru, purane events phone par mehfooz rehte hain.
- **Check-in "Worse":** support sheet khulti hai.
- **Privacy tab:**
  - Download my data: JSON file share hoti hai.
  - Delete my account: sab mit jata hai aur app Welcome par wapas aati hai.
  - Research use: switch on/off karne se consent save hota hai.
- **Admin web:** Invites banana aur revoke karna, Participants mein sirf pseudo ID (email nahi), Audit log → "Verify chain" → "Chain intact".

---

## 6. Automatic tests (bina haath lagaye)

| Kya | Command | Tests |
|---|---|---|
| Protocol schemas | `cd packages/protocol && npm test` | examples schema ke mutabiq hain |
| Virtual wearable | `cd apps/virtual-wearable && npm test` | 41 |
| Mobile app (sync engine, outbox, breathing, screens) | `cd apps/mobile && flutter test` | 193 |
| Backend (invite, dedupe, export, delete, audit) | `npm run test:e2e` (backend folder mein; database `onda_test`) | e2e suite |

Mobile tests mein demo ki zyada tar cheezein bina panel ke check hoti hain: out-of-order, duplicates, gap par dobara request, ACK se pehle crash, epoch reset, clock offset, 5 minute wala moment rule, outbox backoff, aur saans ka timing (12 × 10 s = 120 s).
