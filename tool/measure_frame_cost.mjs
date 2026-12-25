// Measures what each Gallery page costs per frame on the web.
//
//   node tool/measure_frame_cost.mjs <build-directory> [<build-directory> ...]
//
// Each directory is a release web build made with
// `--dart-define=ISLAND_GALLERY_FRAME_TIMINGS=true`, which prints the engine's
// own build and raster time for every batch of frames. Every route of
// docs/reference-page-inventory.json (and the home page) is opened, left to
// settle for WARMUP ms (default 2500, so entry animations are over) and then
// sampled idle for SAMPLE ms (default 3000). With several directories the
// pages are sampled in alternating batches of BATCH pages (default 8), so
// that drift of the machine falls on all builds alike. ROUTES limits the run
// to a comma-separated list of route ids. Do not run builds or tests on the
// same machine while this runs.
//
// Reported per page and build: frames per second, mean build and raster time
// per frame in ms. A page that produces no frame while idle shows 0 frames.
// This is engine timing in headless Chrome with GPU; it is not frame delivery
// on a display. Requires Node 22+ and Chrome (CHROME for its path).
import { spawn } from 'node:child_process';
import { createReadStream, existsSync, mkdtempSync, readFileSync, statSync } from 'node:fs';
import { createServer } from 'node:http';
import { tmpdir } from 'node:os';
import { dirname, extname, join, normalize } from 'node:path';
import { fileURLToPath } from 'node:url';
import { createGzip } from 'node:zlib';

const targets = process.argv.slice(2);
if (!targets.length) {
  console.error('usage: node tool/measure_frame_cost.mjs <build-directory> [<build-directory> ...]');
  process.exit(2);
}
const WARMUP = Number(process.env.WARMUP ?? 2500);
const SAMPLE = Number(process.env.SAMPLE ?? 3000);
const BATCH = Number(process.env.BATCH ?? 8);
const CHROME = process.env.CHROME ?? 'C:/Program Files/Google/Chrome/Application/chrome.exe';
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const inventory = JSON.parse(readFileSync(join(root, 'docs/reference-page-inventory.json'), 'utf8'));
let routes = ['', ...inventory.groups.flatMap((g) => g.items.map((i) => i.id)),
  ...(inventory.linked_routes ?? []).map((i) => i.id)];
if (process.env.ROUTES) routes = process.env.ROUTES.split(',');

const TYPES = {
  '.html': 'text/html', '.js': 'text/javascript', '.mjs': 'text/javascript',
  '.json': 'application/json', '.wasm': 'application/wasm', '.svg': 'image/svg+xml',
  '.ttf': 'font/ttf', '.otf': 'font/otf', '.png': 'image/png', '.jpg': 'image/jpeg',
  '.webp': 'image/webp', '.css': 'text/css', '.bin': 'application/octet-stream',
};
const COMPRESSED = new Set(['.html', '.js', '.mjs', '.json', '.wasm', '.svg', '.ttf', '.otf', '.css', '.bin']);

function serve(target) {
  const server = createServer((request, response) => {
    let path = decodeURIComponent(new URL(request.url, 'http://x').pathname);
    if (path.endsWith('/')) path += 'index.html';
    const file = join(target, normalize(path));
    if (!file.startsWith(normalize(target)) || !existsSync(file) || !statSync(file).isFile()) {
      response.writeHead(404).end();
      return;
    }
    const kind = extname(file);
    const headers = {
      'Content-Type': TYPES[kind] ?? 'application/octet-stream',
      'Cache-Control': 'max-age=600',
    };
    if (COMPRESSED.has(kind) && /\bgzip\b/.test(request.headers['accept-encoding'] ?? '')) {
      response.writeHead(200, { ...headers, 'Content-Encoding': 'gzip' });
      createReadStream(file).pipe(createGzip({ level: 6 })).pipe(response);
    } else {
      response.writeHead(200, headers);
      createReadStream(file).pipe(response);
    }
  });
  return new Promise((r) => server.listen(0, '127.0.0.1', () => r(`http://127.0.0.1:${server.address().port}/`)));
}

async function session(port) {
  let socketUrl;
  for (let i = 0; i < 50 && !socketUrl; i++) {
    try {
      const pages = await (await fetch(`http://127.0.0.1:${port}/json`)).json();
      socketUrl = pages.find((t) => t.type === 'page')?.webSocketDebuggerUrl;
    } catch {}
    if (!socketUrl) await sleep(200);
  }
  if (!socketUrl) throw new Error('Chrome did not start');
  const socket = new WebSocket(socketUrl);
  await new Promise((r) => socket.addEventListener('open', r));
  let seq = 0;
  const pending = new Map();
  const listeners = [];
  socket.addEventListener('message', (event) => {
    const message = JSON.parse(event.data);
    if (message.id && pending.has(message.id)) {
      pending.get(message.id)(message);
      pending.delete(message.id);
    } else if (message.method) {
      for (const listener of listeners) listener(message);
    }
  });
  const send = (method, params = {}) => new Promise((resolve, reject) => {
    const id = ++seq;
    pending.set(id, (m) => (m.error ? reject(new Error(`${method}: ${m.error.message}`)) : resolve(m.result)));
    socket.send(JSON.stringify({ id, method, params }));
  });
  return { send, listen: (listener) => listeners.push(listener) };
}


async function open(index, base) {
  const port = 9500 + index;
  const chrome = spawn(CHROME, [
    '--headless=new', '--enable-gpu', '--use-angle=d3d11', '--ignore-gpu-blocklist',
    `--remote-debugging-port=${port}`,
    `--user-data-dir=${mkdtempSync(join(tmpdir(), 'frame-cost-chrome-'))}`,
    '--no-first-run', '--no-default-browser-check', '--window-size=1440,1000', 'about:blank',
  ], { stdio: 'ignore' });
  const page = await session(port);
  const total = [0, 0, 0];
  page.listen((m) => {
    if (m.method !== 'Runtime.consoleAPICalled') return;
    const text = String(m.params.args[0]?.value ?? '');
    if (!text.startsWith('FT ')) return;
    const [, frames, build, raster] = text.split(' ').map(Number);
    total[0] += frames; total[1] += build; total[2] += raster;
  });
  await page.send('Runtime.enable');
  await page.send('Page.enable');
  await page.send('Page.bringToFront');
  await page.send('Page.navigate', { url: base });
  await sleep(6000);
  return {
    chrome,
    async sample(route) {
      await page.send('Runtime.evaluate', { expression: `location.hash = '#/${route}'` });
      await sleep(WARMUP);
      total.fill(0);
      await sleep(SAMPLE);
      // Timings arrive in batches up to a second late.
      await sleep(1100);
      const [frames, build, raster] = total;
      return { frames, build: build / Math.max(1, frames) / 1000, raster: raster / Math.max(1, frames) / 1000 };
    },
  };
}

const builds = [];
for (let i = 0; i < targets.length; i++) builds.push(await open(i, await serve(targets[i])));
const rows = new Map(routes.map((r) => [r, []]));
try {
  for (let start = 0; start < routes.length; start += BATCH) {
    for (const build of builds) {
      for (const route of routes.slice(start, start + BATCH)) rows.get(route).push(await build.sample(route));
    }
  }
} finally {
  for (const build of builds) build.chrome.kill();
}
const fixed = (v) => v.toFixed(2).padStart(7);
console.log(`builds ${targets.join(' | ')}  warm-up ${WARMUP} ms  sample ${SAMPLE} ms`);
console.log(`${'route'.padEnd(22)}${targets.map(() => '  frames/s  build ms raster ms').join(' |')}`);
const costs = targets.map(() => []);
for (const [route, samples] of rows) {
  console.log((route || '(home)').padEnd(22) + samples.map((s, i) => {
    // The sample window plus the late batch is what the count covers.
    const rate = s.frames / ((SAMPLE + 1100) / 1000);
    if (s.frames) costs[i].push(s.build + s.raster);
    return `  ${rate.toFixed(0).padStart(8)} ${fixed(s.build)} ${fixed(s.raster)}`;
  }).join(' |'));
}
for (const [i, list] of costs.entries()) {
  list.sort((a, b) => a - b);
  console.log(`${targets[i]}: median build + raster ${list.length ? list[Math.floor(list.length / 2)].toFixed(2) : 'n/a'} ms over ${list.length} pages with frames, worst ${list.length ? list[list.length - 1].toFixed(2) : 'n/a'} ms`);
}
process.exit(0);
