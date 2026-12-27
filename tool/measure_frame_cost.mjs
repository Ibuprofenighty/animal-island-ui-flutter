// Measures what each Gallery page costs per frame on the web.
//
//   node tool/measure_frame_cost.mjs <build-directory> [<build-directory> ...]
//
// Each directory is a release web build made with
// `--dart-define=ISLAND_GALLERY_FRAME_TIMINGS=true`, which prints the engine's
// own start, build and raster time of every frame. With several directories
// the pages are sampled in alternating batches of BATCH pages (default 8), so
// that drift of the machine falls on all builds alike. ROUTES limits the run
// to a comma-separated list of route ids; without it every route of
// docs/reference-page-inventory.json and the home page is opened. Do not run
// builds or tests on the same machine while this runs.
// CPU=4 slows the main thread four times and PHONE=375x812 samples a
// phone-sized touch viewport at device pixel ratio 2: emulation of a slower
// device, not a phone.
//
// SCENARIO chooses what happens while a page is sampled:
//
//   idle    (default) the page is left to settle for WARMUP ms (default 2500,
//           so entry animations are over) and sampled untouched for SAMPLE ms
//           (default 3000).
//   entry   the page is opened once to load its code, left for a still page,
//           and sampled from the moment it is opened again.
//   scroll  the wheel turns the page down for half of the sample and back up.
//   hover   the pointer crosses the content in rows.
//   draw    chart-candle only: a trend line is started and its free end is
//           moved across the prices.
//
// The pointer positions belong to the 1440 x 1000 window this script opens.
// Frames are counted by their own start time, so a frame of the page before
// does not fall into a sample.
//
// Reported per page and build: frames per second, then for build and raster
// time the median and the 95th percentile in ms, the number of frames whose
// build and raster time together pass 8 ms, and the dearest frame. A page
// that produces no frame shows 0 frames. This is engine timing in headless
// Chrome with GPU; it is not frame delivery on a display. Requires Node 22+
// and Chrome (CHROME for its path).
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
const SCENARIO = process.env.SCENARIO ?? 'idle';
// A page without motion, shown before an entry is sampled.
const STILL = 'divider-comp';
// CPU slows the page's main thread by that factor; PHONE=375x812 makes the
// page a touch viewport of that size at device pixel ratio 2.
const CPU = Number(process.env.CPU ?? 1);
const PHONE = process.env.PHONE ?? '';
const CHROME = process.env.CHROME ?? 'C:/Program Files/Google/Chrome/Application/chrome.exe';
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const inventory = JSON.parse(readFileSync(join(root, 'docs/reference-page-inventory.json'), 'utf8'));
let routes = ['', ...inventory.groups.flatMap((g) => g.items.map((i) => i.id)),
  ...(inventory.linked_routes ?? []).map((i) => i.id)];
if (process.env.ROUTES) routes = process.env.ROUTES.split(',');
else if (SCENARIO === 'draw') routes = ['chart-candle'];
else if (SCENARIO === 'entry') routes = routes.filter((r) => r !== STILL);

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


// What is done to a page during its sample; each returns when SAMPLE ms are over.
const scenarios = {
  idle: () => sleep(SAMPLE),
  entry: () => sleep(SAMPLE),
  async scroll(mouse) {
    await during((part) => mouse('mouseWheel', PHONE ? 180 : 820, PHONE ? 400 : 600, { deltaX: 0, deltaY: part < 0.5 ? 40 : -40 }));
  },
  async hover(mouse) {
    // Eight rows over the content, alternating direction.
    await during((part) => {
      const row = Math.min(7, Math.floor(part * 8));
      const along = part * 8 - row;
      return mouse('mouseMoved', 300 + 1060 * (row % 2 ? 1 - along : along), 220 + row * 100);
    });
  },
  async draw(mouse) {
    const click = async (x, y) => {
      await mouse('mouseMoved', x, y);
      await mouse('mousePressed', x, y, { button: 'left', clickCount: 1 });
      await mouse('mouseReleased', x, y, { button: 'left', clickCount: 1 });
    };
    await click(712, 521); // the draw button
    await sleep(300);
    await click(500, 650); // the first end
    await during((part) => mouse('mouseMoved', 500 + 700 * Math.abs(1 - 2 * ((part * 3) % 1)), 620 + 120 * part));
    await click(1200, 700);
    await sleep(300);
    await click(840, 521); // undo, so that the next sample starts alike
  },
};
if (!scenarios[SCENARIO]) {
  console.error(`unknown SCENARIO ${SCENARIO}; one of ${Object.keys(scenarios).join(', ')}`);
  process.exit(2);
}

/// Calls [step] with the elapsed part of the sample, about once per frame.
async function during(step) {
  const start = performance.now();
  for (let part = 0; part < 1; part = (performance.now() - start) / SAMPLE) {
    await step(part);
    await sleep(7);
  }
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
  // [start, build, raster] of every frame, in microseconds of the page clock.
  let frames = [];
  page.listen((m) => {
    if (m.method !== 'Runtime.consoleAPICalled') return;
    const text = String(m.params.args[0]?.value ?? '');
    if (!text.startsWith('FT ')) return;
    for (const frame of text.split(' ').slice(1)) frames.push(frame.split(':').map(Number));
  });
  await page.send('Runtime.enable');
  await page.send('Page.enable');
  if (CPU > 1) await page.send('Emulation.setCPUThrottlingRate', { rate: CPU });
  if (PHONE) {
    const [width, height] = PHONE.split('x').map(Number);
    await page.send('Emulation.setDeviceMetricsOverride', { width, height, deviceScaleFactor: 2, mobile: true });
    await page.send('Emulation.setTouchEmulationEnabled', { enabled: true });
  }
  await page.send('Page.bringToFront');
  await page.send('Page.navigate', { url: base });
  await sleep(6000);
  const go = (route) => page.send('Runtime.evaluate', { expression: `location.hash = '#/${route}'` });
  const now = async () => (await page.send('Runtime.evaluate', { expression: 'performance.now()' })).result.value * 1000;
  const mouse = (type, x, y, more = {}) => page.send('Input.dispatchMouseEvent', { type, x, y, ...more });
  return {
    chrome,
    async sample(route) {
      await go(route);
      await sleep(WARMUP);
      if (SCENARIO === 'entry') {
        await go(STILL);
        await sleep(1500);
      }
      frames = [];
      const from = await now();
      if (SCENARIO === 'entry') await go(route);
      await scenarios[SCENARIO](mouse);
      const to = await now();
      // Timings arrive in batches up to a second late.
      await sleep(1100);
      const mine = frames.filter(([start]) => start >= from && start < to);
      const rank = (list, part) => (list.length ? list[Math.min(list.length - 1, Math.floor(list.length * part))] / 1000 : 0);
      const build = mine.map((f) => f[1]).sort((a, b) => a - b);
      const raster = mine.map((f) => f[2]).sort((a, b) => a - b);
      const whole = mine.map((f) => f[1] + f[2]).sort((a, b) => a - b);
      return {
        rate: mine.length / ((to - from) / 1e6),
        build: [rank(build, 0.5), rank(build, 0.95)],
        raster: [rank(raster, 0.5), rank(raster, 0.95)],
        over: whole.filter((v) => v > 8000).length,
        median: rank(whole, 0.5),
        worst: rank(whole, 1),
        frames: mine.length,
      };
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
const fixed = (v) => v.toFixed(2).padStart(6);
console.log(`builds ${targets.join(' | ')}  scenario ${SCENARIO}  warm-up ${WARMUP} ms  sample ${SAMPLE} ms`);
console.log(`${''.padEnd(16)}${targets.map(() => '       |  build ms    | raster ms    | over  dearest').join(' |')}`);
console.log(`${'route'.padEnd(16)}${targets.map(() => ' fps   |  half   95% |  half   95% | 8 ms  ms     ').join(' |')}`);
const costs = targets.map(() => []);
const over = targets.map(() => 0);
for (const [route, samples] of rows) {
  console.log((route || '(home)').padEnd(16) + samples.map((s, i) => {
    if (s.frames) costs[i].push(s.median);
    over[i] += s.over;
    return ` ${s.rate.toFixed(0).padStart(4)}  | ${fixed(s.build[0])}${fixed(s.build[1])} | ${fixed(s.raster[0])}${fixed(s.raster[1])} | ${String(s.over).padStart(4)}  ${fixed(s.worst)} `;
  }).join(' |'));
}
for (const [i, list] of costs.entries()) {
  list.sort((a, b) => a - b);
  console.log(`${targets[i]}: median frame (build + raster) ${list.length ? list[Math.floor(list.length / 2)].toFixed(2) : 'n/a'} ms over ${list.length} pages with frames, worst page ${list.length ? list[list.length - 1].toFixed(2) : 'n/a'} ms, ${over[i]} frames over 8 ms`);
}
process.exit(0);
