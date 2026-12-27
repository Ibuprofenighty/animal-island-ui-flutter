// Measures how long the Gallery web build takes to show its first frame.
//
//   node tool/measure_first_paint.mjs <build-directory | https-url> [runs]
//
// A directory is served locally with gzip and the cache lifetime GitHub Pages
// uses; a URL is loaded as it is. Each run uses a fresh Chrome profile for the
// cold load and reloads once in the same profile for the warm load. The
// network is limited to MBPS megabits per second (default 10, 0 = unlimited)
// with LATENCY ms (default 40) so that payload size shows up in the numbers.
// The limit also delays requests answered from the cache, so read warm loads
// from a run with MBPS=0.
// CPU=4 slows the main thread four times and PHONE=375x812 makes the page a
// phone-sized touch viewport: emulation of a slower device, not a phone.
//
// Reported per load: time of the first contentful paint (the HTML
// placeholder, when there is one), time of Flutter's first frame, and the
// bytes transferred before that frame grouped by kind. Requires Node 22+ and
// Chrome; set CHROME to its path when it is not in the default location.
import { spawn } from 'node:child_process';
import { createReadStream, existsSync, mkdtempSync, statSync } from 'node:fs';
import { createServer } from 'node:http';
import { tmpdir } from 'node:os';
import { extname, join, normalize } from 'node:path';
import { createGzip } from 'node:zlib';

const [target, runsArg] = process.argv.slice(2);
if (!target) {
  console.error('usage: node tool/measure_first_paint.mjs <build-directory | url> [runs]');
  process.exit(2);
}
const RUNS = Number(runsArg ?? 3);
const MBPS = Number(process.env.MBPS ?? 10);
const LATENCY = Number(process.env.LATENCY ?? 40);
// CPU slows the page's main thread by that factor; PHONE=375x812 makes the
// page a touch viewport of that size at device pixel ratio 2.
const CPU = Number(process.env.CPU ?? 1);
const PHONE = process.env.PHONE ?? '';
const CHROME = process.env.CHROME ?? 'C:/Program Files/Google/Chrome/Application/chrome.exe';
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

const TYPES = {
  '.html': 'text/html', '.js': 'text/javascript', '.mjs': 'text/javascript',
  '.json': 'application/json', '.wasm': 'application/wasm', '.svg': 'image/svg+xml',
  '.ttf': 'font/ttf', '.otf': 'font/otf', '.png': 'image/png', '.jpg': 'image/jpeg',
  '.webp': 'image/webp', '.css': 'text/css', '.bin': 'application/octet-stream',
};
const COMPRESSED = new Set(['.html', '.js', '.mjs', '.json', '.wasm', '.svg', '.ttf', '.otf', '.css', '.bin']);

let base = target;
let server;
if (!/^https?:/.test(target)) {
  server = createServer((request, response) => {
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
  await new Promise((r) => server.listen(0, '127.0.0.1', r));
  base = `http://127.0.0.1:${server.address().port}/`;
}

function group(url, mime) {
  if (/\.(ttf|otf|woff2?)(\?|$)/.test(url) || /font/.test(mime)) return 'fonts';
  if (/canvaskit|skwasm/.test(url)) return 'renderer';
  if (/\.wasm(\?|$)/.test(url)) return 'app';
  if (/main[^/]*\.dart\.js|\.part\.js|main\.dart\.mjs/.test(url)) return 'app';
  if (/\.(js|mjs)(\?|$)/.test(url)) return 'boot';
  if (/\.(png|jpe?g|webp|svg|gif)(\?|$)/.test(url)) return 'images';
  return 'other';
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

async function load({ send, listen }, state) {
  state.requests = new Map();
  state.active = true;
  await send('Page.navigate', { url: base });
  let marks;
  for (let i = 0; i < 600; i++) {
    await sleep(100);
    marks = (await send('Runtime.evaluate', {
      expression: 'JSON.stringify(window.__firstPaint || {})', returnByValue: true,
    })).result.value;
    marks = JSON.parse(marks);
    if (marks.frame != null) break;
  }
  await sleep(300);
  state.active = false;
  const origin = (await send('Runtime.evaluate', {
    expression: 'performance.timeOrigin', returnByValue: true,
  })).result.value;
  const bytes = {};
  let total = 0, count = 0, external = 0;
  for (const r of state.requests.values()) {
    if (r.finished == null || marks.frame == null) continue;
    // Wall time of the response end, relative to the page's time origin.
    if (r.wall + (r.finished - r.started) * 1000 - origin > marks.frame) continue;
    const kind = group(r.url, r.mime ?? '');
    bytes[kind] = (bytes[kind] ?? 0) + r.size;
    total += r.size;
    count++;
    if (!r.url.startsWith(new URL(base).origin)) external++;
  }
  return { paint: marks.paint, frame: marks.frame, bytes, total, count, external };
}

async function run(index) {
  const port = 9400 + index;
  const chrome = spawn(CHROME, [
    '--headless=new', '--enable-gpu', '--use-angle=d3d11', '--ignore-gpu-blocklist',
    `--remote-debugging-port=${port}`,
    `--user-data-dir=${mkdtempSync(join(tmpdir(), 'first-paint-chrome-'))}`,
    '--no-first-run', '--no-default-browser-check', '--window-size=1440,1000', 'about:blank',
  ], { stdio: 'ignore' });
  try {
    const page = await session(port);
    const state = { requests: new Map(), active: false };
    page.listen((m) => {
      if (!state.active) return;
      const p = m.params;
      if (m.method === 'Network.requestWillBeSent') {
        state.requests.set(p.requestId, { url: p.request.url, started: p.timestamp, wall: p.wallTime * 1000, size: 0 });
      } else if (m.method === 'Network.responseReceived') {
        const r = state.requests.get(p.requestId);
        if (r) r.mime = p.response.mimeType;
      } else if (m.method === 'Network.loadingFinished') {
        const r = state.requests.get(p.requestId);
        if (r) { r.finished = p.timestamp; r.size = p.encodedDataLength; }
      }
    });
    await page.send('Page.enable');
    await page.send('Runtime.enable');
    await page.send('Network.enable');
    if (CPU > 1) await page.send('Emulation.setCPUThrottlingRate', { rate: CPU });
    if (PHONE) {
      const [width, height] = PHONE.split('x').map(Number);
      await page.send('Emulation.setDeviceMetricsOverride', { width, height, deviceScaleFactor: 2, mobile: true });
      await page.send('Emulation.setTouchEmulationEnabled', { enabled: true });
    }
    if (MBPS > 0) {
      await page.send('Network.emulateNetworkConditions', {
        offline: false, latency: LATENCY,
        downloadThroughput: (MBPS * 1e6) / 8, uploadThroughput: (MBPS * 1e6) / 8,
      });
    }
    await page.send('Page.addScriptToEvaluateOnNewDocument', {
      source: `window.__firstPaint = {};
        addEventListener('flutter-first-frame', () => { window.__firstPaint.frame = performance.now(); });
        new PerformanceObserver((list) => { for (const e of list.getEntries())
          if (e.name === 'first-contentful-paint') window.__firstPaint.paint = e.startTime; })
          .observe({ type: 'paint', buffered: true });`,
    });
    const cold = await load(page, state);
    await page.send('Page.navigate', { url: 'about:blank' });
    await sleep(300);
    const warm = await load(page, state);
    await page.send('Browser.close').catch(() => {});
    return { cold, warm };
  } finally {
    chrome.kill();
  }
}

const median = (values) => {
  const sorted = values.filter((v) => v != null).sort((a, b) => a - b);
  return sorted.length ? sorted[Math.floor(sorted.length / 2)] : null;
};
const ms = (v) => (v == null ? '   n/a' : `${Math.round(v)}`.padStart(6));
const kb = (v) => `${Math.round((v ?? 0) / 1024)}`.padStart(6);

const results = [];
for (let i = 0; i < RUNS; i++) results.push(await run(i));
console.log(`target ${target}  runs ${RUNS}  network ${MBPS > 0 ? `${MBPS} Mbit/s, ${LATENCY} ms` : 'unlimited'}`);
for (const kind of ['cold', 'warm']) {
  const loads = results.map((r) => r[kind]);
  const last = loads[loads.length - 1];
  console.log(
    `${kind}  first contentful paint ${ms(median(loads.map((l) => l.paint)))} ms` +
    `  first frame ${ms(median(loads.map((l) => l.frame)))} ms` +
    `  [${loads.map((l) => Math.round(l.frame ?? -1)).join(', ')}]`,
  );
  console.log(
    `      before first frame: ${last.count} requests, ${kb(last.total)} KB transferred, ${last.external} to other origins`,
  );
  for (const [name, size] of Object.entries(last.bytes).sort((a, b) => b[1] - a[1])) {
    console.log(`        ${name.padEnd(9)} ${kb(size)} KB`);
  }
}
server?.close();
// Chrome's pipes and the debugging socket can keep the process alive.
process.exit(0);
