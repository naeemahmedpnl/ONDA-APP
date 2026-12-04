/**
 * Validates frames arriving from the phone against the shared JSON Schemas in
 * `packages/protocol/schemas`, so the wearable and the protocol tests agree on one definition.
 *
 * The checks run in a fixed order so each kind of mistake gets the error code §4.1/§4.2 names:
 *   1. not JSON / not an object        → BAD_PAYLOAD
 *   2. `v` present but not 1           → BAD_VERSION   (checked before anything else about the
 *                                                       frame: a v2 phone may use types we don't know)
 *   3. `type` not a protocol type, or a
 *      type the phone never sends      → UNKNOWN_TYPE
 *   4. envelope or payload schema fails → BAD_PAYLOAD
 */
import { readFileSync, readdirSync } from 'node:fs';
import { createRequire } from 'node:module';
import { dirname, join } from 'node:path';
import { Ajv, type ErrorObject, type ValidateFunction } from 'ajv';
import { isMessageType, type ErrorCode, type PhoneMessageType, type Envelope } from '@onda/protocol';

const SCHEMA_BASE = 'https://onda.example/protocol/v1/';

/** Types the wearable accepts from the phone (§4.2 rows marked P→W or "both"). */
export const PHONE_TYPES: readonly PhoneMessageType[] = [
  'PAIR_REQUEST', 'HELLO', 'TIME_SET', 'REQ_SINCE', 'ACK', 'STATUS_REQ', 'PING', 'PONG',
];

function schemasDir(): string {
  // Resolve through the package's `./schemas/*` export instead of a hard-coded relative path.
  const require = createRequire(import.meta.url);
  return dirname(require.resolve('@onda/protocol/schemas/envelope.schema.json'));
}

function buildValidators() {
  const dir = schemasDir();
  const load = (p: string) => JSON.parse(readFileSync(join(dir, p), 'utf8'));
  const ajv = new Ajv({ allErrors: false, strict: false });
  ajv.addSchema(load('status.schema.json'));
  ajv.addSchema(load('envelope.schema.json'));
  for (const f of readdirSync(join(dir, 'payloads'))) ajv.addSchema(load(join('payloads', f)));
  ajv.addSchema(load('message.schema.json'));
  const get = (id: string): ValidateFunction => {
    const fn = ajv.getSchema(SCHEMA_BASE + id);
    if (!fn) throw new Error(`schema ${id} missing from packages/protocol`);
    return fn;
  };
  const payload = new Map<string, ValidateFunction>();
  for (const t of PHONE_TYPES) payload.set(t, get(`payloads/${t}.schema.json`));
  return { envelope: get('envelope.schema.json'), payload };
}

let validators: ReturnType<typeof buildValidators> | null = null;

export type ParseResult =
  | { ok: true; msg: Envelope<PhoneMessageType> }
  | { ok: false; code: ErrorCode; message: string };

function describe(errors: ErrorObject[] | null | undefined): string {
  const e = errors?.[0];
  if (!e) return 'invalid';
  return `${e.instancePath || '(root)'} ${e.message ?? 'invalid'}`.trim();
}

export function parsePhoneFrame(raw: string): ParseResult {
  validators ??= buildValidators();
  let data: unknown;
  try {
    data = JSON.parse(raw);
  } catch {
    return { ok: false, code: 'BAD_PAYLOAD', message: 'Frame is not valid JSON' };
  }
  if (typeof data !== 'object' || data === null || Array.isArray(data)) {
    return { ok: false, code: 'BAD_PAYLOAD', message: 'Frame must be a JSON object' };
  }
  const obj = data as Record<string, unknown>;
  if ('v' in obj && obj.v !== 1) {
    return { ok: false, code: 'BAD_VERSION', message: `Unsupported protocol version ${JSON.stringify(obj.v)}; this wearable speaks v1` };
  }
  if (!isMessageType(obj.type)) {
    return { ok: false, code: 'UNKNOWN_TYPE', message: `Unknown message type ${JSON.stringify(obj.type)}` };
  }
  if (!(PHONE_TYPES as readonly string[]).includes(obj.type)) {
    // A real protocol type, but one only the wearable sends (e.g. EVENT). From the wearable's
    // point of view it is not a message it understands, so it gets the same code.
    return { ok: false, code: 'UNKNOWN_TYPE', message: `${obj.type} is not accepted from the phone` };
  }
  if (!validators.envelope(obj)) {
    return { ok: false, code: 'BAD_PAYLOAD', message: `Bad envelope: ${describe(validators.envelope.errors)}` };
  }
  const vp = validators.payload.get(obj.type)!;
  if (!vp(obj.payload)) {
    return { ok: false, code: 'BAD_PAYLOAD', message: `Bad ${obj.type} payload: ${describe(vp.errors)}` };
  }
  return { ok: true, msg: obj as unknown as Envelope<PhoneMessageType> };
}
