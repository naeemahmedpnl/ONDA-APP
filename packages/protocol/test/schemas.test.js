// Validates every example frame against the JSON Schemas, and checks that obviously
// broken frames are rejected. Run with `npm test`.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync, readdirSync } from 'node:fs';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
import Ajv from 'ajv';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const load = (p) => JSON.parse(readFileSync(join(root, p), 'utf8'));

function buildAjv() {
  const ajv = new Ajv({ allErrors: true, strict: false });
  ajv.addSchema(load('schemas/status.schema.json'));
  ajv.addSchema(load('schemas/envelope.schema.json'));
  for (const f of readdirSync(join(root, 'schemas/payloads'))) ajv.addSchema(load(`schemas/payloads/${f}`));
  ajv.addSchema(load('schemas/message.schema.json'));
  return ajv;
}

const ajv = buildAjv();
const validate = ajv.getSchema('https://onda.example/protocol/v1/message.schema.json');
const examples = readdirSync(join(root, 'examples')).filter((f) => f.endsWith('.json'));

test('there are at least 10 example messages', () => {
  assert.ok(examples.length >= 10, `only ${examples.length} examples`);
});

for (const f of examples) {
  test(`example ${f} is valid`, () => {
    const ok = validate(load(`examples/${f}`));
    assert.ok(ok, JSON.stringify(validate.errors, null, 2));
  });
}

test('rejects wrong protocol version', () => {
  const m = load('examples/08-event.json');
  m.v = 2;
  assert.equal(validate(m), false);
});

test('rejects unknown type', () => {
  const m = load('examples/08-event.json');
  m.type = 'FIRMWARE_UPDATE';
  assert.equal(validate(m), false);
});

test('rejects EVENT with seq 0 and extra fields', () => {
  const m = load('examples/08-event.json');
  m.payload.seq = 0;
  assert.equal(validate(m), false);
  const m2 = load('examples/08-event.json');
  m2.payload.heartRate = 80; // physiological data never travels in the pilot protocol
  assert.equal(validate(m2), false);
});

test('rejects payload that does not match its type', () => {
  const m = load('examples/09-ack.json');
  m.payload = { afterSeq: 0, epoch: 1 };
  assert.equal(validate(m), false);
});
