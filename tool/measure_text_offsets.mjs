// Measures how far each line of text in the Gallery sits above or below the
// same line in the reference demo.
//
//   node tool/measure_text_offsets.mjs <reference-demo-directory> <build-directory> [<build-directory> ...]
//
// The first directory is a build of the reference demo (its `demo-dist`), the
// others are release web builds of this Gallery. Every route is opened in
// both at the same window size, device pixel ratio 1, light theme. The lines
// of text are found in the reference's DOM; for each one the rows of pixels
// under it in the reference screenshot are compared with the rows of every
// Gallery screenshot moved up and down by up to 7px, and the move that fits
// best is the shift: positive when the Gallery text is lower. Both sides are
// read from pixels, so the result does not depend on how either side lays
// its text out. A line that was matched with a correlation under 0.6 is
// printed with `?`: the text differs, moves, or is somewhere else.
//
// WIDTH and HEIGHT set the window (default 1440 x 3000, tall so that most
// pages fit without scrolling; text below it is not measured). ROUTES limits
// the run to a comma-separated list of route ids; without it every route of
// docs/reference-page-inventory.json and the home page is opened. SETTLE is
// the wait after a route is opened (default 4000 ms). ALL=1 prints every
// line, not only those with a shift. OUT names a directory that receives the
// screenshots and `offsets.json`. The sidebar is measured on the first route
// that shows it. Requires Node 22+ and Chrome (CHROME for its path).
import { spawn } from 'node:child_process';
import { createReadStream, existsSync, mkdirSync, mkdtempSync, readFileSync, statSync, writeFileSync } from 'node:fs';
import { createServer } from 'node:http';
import { tmpdir } from 'node:os';
import { dirname, extname, join, normalize } from 'node:path';
import { fileURLToPath } from 'node:url';
import { inflateSync } from 'node:zlib';

const [reference, ...targets] = process.argv.slice(2);
if (!reference || !targets.length) {
  console.error('usage: node tool/measure_text_offsets.mjs <reference-demo-directory> <build-directory> [<build-directory> ...]');
  process.exit(2);
}
const WIDTH = Number(process.env.WIDTH ?? 1440);
const HEIGHT = Number(process.env.HEIGHT ?? 3000);
const SETTLE = Number(process.env.SETTLE ?? 4000);
const ALL = process.env.ALL === '1';
const OUT = process.env.OUT ?? '';
const REACH = 7;
const SIDEBAR = 250;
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
  '.ttf': 'font/ttf', '.otf': 'font/otf', '.woff2': 'font/woff2', '.png': 'image/png',
  '.jpg': 'image/jpeg', '.webp': 'image/webp', '.css': 'text/css', '.ico': 'image/x-icon',
  '.bin': 'application/octet-stream',
};

/// Serves [target]; a first path segment that is not a file there (the base
/// path a demo was built for) is dropped.
function serve(target) {
  const server = createServer((request, response) => {
    let path = decodeURIComponent(new URL(request.url, 'http://x').pathname);
    if (path.endsWith('/')) path += 'index.html';
    const file = [path, path.replace(/^\/[^/]+/, '')]
      .map((p) => join(target, normalize(p)))
      .find((f) => f.startsWith(normalize(target)) && existsSync(f) && statSync(f).isFile());
    if (!file) {
      response.writeHead(404).end();
      return;
    }
    response.writeHead(200, { 'Content-Type': TYPES[extname(file)] ?? 'application/octet-stream' });
    createReadStream(file).pipe(response);
  });
  return new Promise((r) => server.listen(0, '127.0.0.1', () => r(`http://127.0.0.1:${server.address().port}/`)));
}

/// The pixels of a PNG as Chrome writes it (8-bit RGB or RGBA).
function decode(bytes) {
  let offset = 8, width, height, kind;
  const data = [];
  while (offset < bytes.length) {
    const length = bytes.readUInt32BE(offset);
    const type = bytes.toString('latin1', offset + 4, offset + 8);
    const chunk = bytes.subarray(offset + 8, offset + 8 + length);
    if (type === 'IHDR') {
      width = chunk.readUInt32BE(0);
      height = chunk.readUInt32BE(4);
      kind = chunk[9];
    }
    if (type === 'IDAT') data.push(chunk);
    offset += 12 + length;
  }
  const raw = inflateSync(Buffer.concat(data));
  const n = kind === 6 ? 4 : 3, stride = width * n, out = Buffer.alloc(height * stride);
  for (let y = 0; y < height; y++) {
    const filter = raw[y * (stride + 1)];
    for (let i = 0; i < stride; i++) {
      const value = raw[y * (stride + 1) + 1 + i];
      const a = i >= n ? out[y * stride + i - n] : 0;
      const b = y ? out[(y - 1) * stride + i] : 0;
      const c = i >= n && y ? out[(y - 1) * stride + i - n] : 0;
      let predicted = 0;
      if (filter === 1) predicted = a;
      else if (filter === 2) predicted = b;
      else if (filter === 3) predicted = (a + b) >> 1;
      else if (filter === 4) {
        const p = a + b - c, pa = Math.abs(p - a), pb = Math.abs(p - b), pc = Math.abs(p - c);
        predicted = pa <= pb && pa <= pc ? a : pb <= pc ? b : c;
      }
      out[y * stride + i] = (value + predicted) & 255;
    }
  }
  return { width, height, at: (x, y) => out.subarray(y * stride + x * n, y * stride + x * n + 3) };
}

async function open(index, base) {
  const port = 9600 + index;
  const chrome = spawn(CHROME, [
    '--headless=new', '--enable-gpu', '--use-angle=d3d11', '--ignore-gpu-blocklist',
    `--remote-debugging-port=${port}`,
    `--user-data-dir=${mkdtempSync(join(tmpdir(), 'text-offsets-chrome-'))}`,
    '--no-first-run', '--no-default-browser-check', `--window-size=${WIDTH},${HEIGHT}`,
    '--hide-scrollbars', 'about:blank',
  ], { stdio: 'ignore' });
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
  socket.addEventListener('message', (event) => {
    const message = JSON.parse(event.data);
    if (message.id && pending.has(message.id)) {
      pending.get(message.id)(message);
      pending.delete(message.id);
    }
  });
  const send = (method, params = {}) => new Promise((resolve, reject) => {
    const id = ++seq;
    pending.set(id, (m) => (m.error ? reject(new Error(`${method}: ${m.error.message}`)) : resolve(m.result)));
    socket.send(JSON.stringify({ id, method, params }));
  });
  await send('Page.enable');
  await send('Runtime.enable');
  await send('Emulation.setDeviceMetricsOverride', { width: WIDTH, height: HEIGHT, deviceScaleFactor: 1, mobile: false });
  await send('Emulation.setEmulatedMedia', { features: [{ name: 'prefers-color-scheme', value: 'light' }] });
  await send('Page.navigate', { url: base });
  const evaluate = async (expression) => {
    const result = await send('Runtime.evaluate', { expression, returnByValue: true });
    if (result.exceptionDetails) throw new Error(JSON.stringify(result.exceptionDetails));
    return result.result.value;
  };
  return {
    chrome,
    evaluate,
    go: (route) => evaluate(`location.hash = '#/${route}'`),
    async shot(name) {
      const bytes = Buffer.from((await send('Page.captureScreenshot', { format: 'png' })).data, 'base64');
      if (OUT) writeFileSync(join(OUT, name), bytes);
      return decode(bytes);
    },
  };
}

// The lines of visible text in the reference page: one entry per client
// rectangle of a text node that is on top at its own centre.
const LINES = `(() => {
  const lines = [];
  const walker = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT);
  for (let node; (node = walker.nextNode());) {
    const text = node.textContent.trim();
    if (!text) continue;
    const element = node.parentElement, style = getComputedStyle(element);
    if (style.visibility === 'hidden' || style.opacity === '0') continue;
    const range = document.createRange();
    range.selectNodeContents(node);
    [...range.getClientRects()].forEach((box, index) => {
      if (box.width < 4 || box.top < 0 || box.bottom > ${HEIGHT} || box.left < 0 || box.right > ${WIDTH}) return;
      const top = document.elementFromPoint(box.x + box.width / 2, box.y + box.height / 2);
      if (!top || !(top === element || element.contains(top) || top.contains(element))) return;
      lines.push({
        text: text.slice(0, 18), line: index, x: box.x, y: box.y, width: box.width, height: box.height,
        size: style.fontSize, lineHeight: style.lineHeight, weight: style.fontWeight,
        cjk: /[\\u3400-\\u9fff]/.test(text),
        owner: (element.className || element.tagName).toString().replace(/animal-|-[A-Za-z0-9_]{5}(?= |$)/g, '').slice(0, 28),
      });
    });
  }
  return lines;
})()`;

/// Per row of [x0, x1) x [y0, y1): the sum of colour steps between
/// neighbours along the row, which is the same on any flat background.
function profile(image, x0, x1, y0, y1) {
  const rows = [];
  for (let y = y0; y < y1; y++) {
    let sum = 0;
    if (y >= 0 && y < image.height) {
      for (let x = Math.max(1, x0); x < Math.min(x1, image.width); x++) {
        const here = image.at(x, y), before = image.at(x - 1, y);
        sum += Math.abs(here[0] - before[0]) + Math.abs(here[1] - before[1]) + Math.abs(here[2] - before[2]);
      }
    }
    rows.push(sum);
  }
  const mean = rows.reduce((a, b) => a + b, 0) / rows.length;
  const spread = Math.sqrt(rows.reduce((a, b) => a + (b - mean) ** 2, 0)) || 1;
  return rows.map((v) => (v - mean) / spread);
}

if (OUT) mkdirSync(OUT, { recursive: true });
const pages = [await open(0, await serve(reference))];
for (let i = 0; i < targets.length; i++) pages.push(await open(i + 1, await serve(targets[i])));
const report = [];
let sidebarMeasured = false;
try {
  await sleep(9000);
  for (const route of routes) {
    for (const page of pages) await page.go(route);
    await sleep(SETTLE);
    const name = route || 'home';
    const lines = await pages[0].evaluate(LINES);
    const shots = [];
    for (const [i, page] of pages.entries()) shots.push(await page.shot(`${i ? `build${i}` : 'reference'}-${name}.png`));
    console.log(`== ${name}`);
    const counts = targets.map(() => new Map());
    let asideSeen = false;
    for (const line of lines) {
      const aside = line.x + line.width <= SIDEBAR;
      if (aside && sidebarMeasured) continue;
      asideSeen ||= aside;
      const x0 = Math.floor(line.x), x1 = Math.ceil(line.x + line.width);
      const y0 = Math.floor(line.y), y1 = Math.ceil(line.y + line.height);
      if (y0 < REACH + 1 || y1 > HEIGHT - REACH - 1) continue;
      const wanted = profile(shots[0], x0, x1, y0, y1);
      const found = shots.slice(1).map((shot, i) => {
        let best = { fit: -2, shift: 0 };
        for (let shift = -REACH; shift <= REACH; shift++) {
          const got = profile(shot, x0, x1, y0 + shift, y1 + shift);
          const fit = wanted.reduce((sum, v, k) => sum + v * got[k], 0);
          if (fit > best.fit) best = { fit, shift };
        }
        const key = best.fit < 0.6 ? '?' : best.shift;
        counts[i].set(key, (counts[i].get(key) ?? 0) + 1);
        return best;
      });
      report.push({ route: name, ...line, found });
      if (ALL || found.some((f) => f.shift !== 0 || f.fit < 0.6)) {
        const shown = found.map((f) => `${f.fit < 0.6 ? '?' : ' '}${f.shift > 0 ? '+' : ''}${f.shift}`.padStart(4) + ` ${f.fit.toFixed(2)}`).join(' |');
        console.log(`${shown} | ${line.text} #${line.line} | y ${line.y.toFixed(2)} h ${line.height} ${line.size}/${line.lineHeight} w${line.weight}${line.cjk ? ' cjk' : ''} ${line.owner}`);
      }
    }
    sidebarMeasured ||= asideSeen;
    for (const [i, count] of counts.entries()) {
      const parts = [...count.entries()].sort((a, b) => String(a[0]).localeCompare(String(b[0]), 'en', { numeric: true }));
      console.log(`   ${targets[i]}: ${parts.map(([shift, n]) => `${shift}: ${n}`).join(', ') || 'no text measured'}`);
    }
  }
} finally {
  for (const page of pages) page.chrome.kill();
}
if (OUT) writeFileSync(join(OUT, 'offsets.json'), JSON.stringify({ reference, targets, width: WIDTH, height: HEIGHT, lines: report }));
process.exit(0);
