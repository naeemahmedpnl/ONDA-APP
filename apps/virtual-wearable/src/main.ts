/** Entry point: `npm start` / `npm run dev:server`. */
import { fileURLToPath } from 'node:url';
import { startServer } from './server.js';

const port = Number(process.env.WEARABLE_PORT ?? 8787);
const statePath = fileURLToPath(new URL('../data/wearable-state.json', import.meta.url));

const server = await startServer({ port, statePath });
console.log(`[wearable] ONDA+ wearable (virtual) VW-01 — demo device, not real hardware`);
console.log(`[wearable] phone link   ws://localhost:${server.port}/link`);
console.log(`[wearable] panel control ws://localhost:${server.port}/control`);
console.log(`[wearable] state file   ${statePath}`);

let stopping = false;
const stop = async () => {
  if (stopping) return;
  stopping = true;
  await server.close();
  process.exit(0);
};
process.on('SIGINT', stop);
process.on('SIGTERM', stop);
