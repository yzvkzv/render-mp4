// Render frame HTML animasi 2D via Chrome bawaan runner (CDP langsung).
// Tanpa Playwright, tanpa npm install, tanpa apt-get -> setup jauh lebih cepat.
// Syarat halaman: punya window.seekTo(detik) yang deterministik.
import fs from 'node:fs';
import path from 'node:path';
import {spawn, execFileSync} from 'node:child_process';

const htmlFile = process.env.HTML_FILE || 'animasi-oyen.html';
const duration = Math.min(60, Math.max(1, Number(process.env.DURATION || 10)));
const fps = Math.min(60, Math.max(12, Number(process.env.FPS || 24)));
const width = Number(process.env.WIDTH || 720);
const height = Number(process.env.HEIGHT || 1280);
const concurrency = Math.min(6, Math.max(1, Number(process.env.CONCURRENCY || 4)));
const outDir = process.env.OUT_DIR || 'frames';
const totalFrames = Math.round(duration * fps);

const htmlPath = path.resolve(htmlFile);
if (!fs.existsSync(htmlPath)) {
  console.error(`File HTML tidak ditemukan: ${htmlFile}`);
  process.exit(1);
}
fs.mkdirSync(outDir, {recursive: true});

function findChrome() {
  if (process.env.CHROME_PATH) return process.env.CHROME_PATH;
  for (const name of ['google-chrome', 'google-chrome-stable', 'chromium', 'chromium-browser', 'microsoft-edge']) {
    try { return execFileSync('which', [name], {encoding: 'utf8'}).trim(); } catch {}
  }
  return null;
}
const chromeBin = findChrome();
if (!chromeBin) { console.error('Chrome/Chromium tidak ditemukan di runner.'); process.exit(1); }
console.log(`Chrome: ${chromeBin} | ${totalFrames} frame | ${width}x${height} @${fps}fps | ${concurrency} tab paralel`);

const port = 9300 + (process.pid % 400);
const userDataDir = fs.mkdtempSync('/tmp/render2d-chrome-');
const chrome = spawn(chromeBin, [
  '--headless=new', '--no-sandbox', '--disable-setuid-sandbox', '--disable-dev-shm-usage',
  '--disable-gpu', '--hide-scrollbars', '--mute-audio',
  // Tab latar headless menahan requestAnimationFrame tanpa flag ini:
  '--disable-background-timer-throttling', '--disable-backgrounding-occluded-windows',
  '--disable-renderer-backgrounding', '--run-all-compositor-stages-before-draw',
  `--remote-debugging-port=${port}`, `--user-data-dir=${userDataDir}`,
  `--window-size=${width},${height}`, 'about:blank',
], {stdio: ['ignore', 'ignore', 'pipe']});
chrome.stderr.on('data', () => {});

const sleep = ms => new Promise(r => setTimeout(r, ms));
async function waitChrome() {
  for (let i = 0; i < 100; i++) {
    try { const r = await fetch(`http://127.0.0.1:${port}/json/version`); if (r.ok) return; } catch {}
    await sleep(100);
  }
  throw new Error('Chrome tidak siap (remote debugging timeout)');
}

// Klien CDP minimal per tab
class Tab {
  constructor(ws) {
    this.ws = ws; this.id = 0; this.pending = new Map();
    ws.addEventListener('message', ev => {
      const msg = JSON.parse(ev.data);
      if (msg.id && this.pending.has(msg.id)) {
        const {resolve, reject} = this.pending.get(msg.id);
        this.pending.delete(msg.id);
        msg.error ? reject(new Error(JSON.stringify(msg.error))) : resolve(msg.result);
      }
    });
  }
  send(method, params = {}) {
    const id = ++this.id;
    return new Promise((resolve, reject) => {
      // Timeout: screenshot headless kadang menggantung; lebih baik
      // gagal cepat lalu frame di-retry dengan tab baru.
      const timer = setTimeout(() => { this.pending.delete(id); reject(new Error(method + ' timeout')); }, 15000);
      this.pending.set(id, {
        resolve: v => { clearTimeout(timer); resolve(v); },
        reject: e => { clearTimeout(timer); reject(e); },
      });
      this.ws.send(JSON.stringify({id, method, params}));
    });
  }
  async evaluate(expression) {
    const r = await this.send('Runtime.evaluate', {expression, awaitPromise: true, returnByValue: true});
    if (r.exceptionDetails) throw new Error(r.exceptionDetails.text || 'evaluate gagal');
    return r.result?.value;
  }
}

async function openTab() {
  const res = await fetch(`http://127.0.0.1:${port}/json/new?about:blank`, {method: 'PUT'});
  const target = await res.json();
  const ws = new WebSocket(target.webSocketDebuggerUrl);
  await new Promise((resolve, reject) => { ws.addEventListener('open', resolve); ws.addEventListener('error', reject); });
  const tab = new Tab(ws);
  await tab.send('Page.enable');
  await tab.send('Emulation.setDeviceMetricsOverride', {width, height, deviceScaleFactor: 1, mobile: false});
  await tab.send('Page.navigate', {url: 'file://' + htmlPath});
  for (let i = 0; i < 100; i++) {
    const ready = await tab.evaluate(`document.readyState === 'complete' && typeof window.seekTo === 'function'`).catch(() => false);
    if (ready) return tab;
    await sleep(100);
  }
  throw new Error('Halaman tidak siap / window.seekTo tidak ada di ' + htmlFile);
}

const t0 = Date.now();
try {
  await waitChrome();
  const tabs = await Promise.all(Array.from({length: concurrency}, openTab));
  let next = 0, done = 0;
  async function worker(tab) {
    while (next < totalFrames) {
      const i = next++;
      const t = (i / fps).toFixed(4);
      for (let attempt = 1; ; attempt++) {
        try {
          // seekTo menggambar sinkron; rAF hanya memastikan kompositor sempat
          // menggambar, dengan timeout supaya tab latar tidak pernah macet.
          await tab.evaluate(`(async () => { await window.seekTo(${t}); await Promise.race([new Promise(r => requestAnimationFrame(r)), new Promise(r => setTimeout(r, 100))]); })()`);
          const shot = await tab.send('Page.captureScreenshot', {format: 'jpeg', quality: 88, captureBeyondViewport: false, fromSurface: true});
          fs.writeFileSync(path.join(outDir, `frame_${String(i).padStart(5, '0')}.jpg`), Buffer.from(shot.data, 'base64'));
          break;
        } catch (err) {
          if (attempt >= 3) throw err;
          console.log(`frame ${i} gagal (${err.message}), retry ${attempt} dengan tab baru`);
          try { tab.ws.close(); } catch {}
          tab = await openTab();
        }
      }
      if (++done % 60 === 0 || done === totalFrames) console.log(`frame ${done}/${totalFrames} (${((Date.now() - t0) / 1000).toFixed(1)} dtk)`);
    }
  }
  await Promise.all(tabs.map(worker));
  console.log(`Selesai render ${totalFrames} frame dalam ${((Date.now() - t0) / 1000).toFixed(1)} detik`);
} finally {
  chrome.kill('SIGKILL');
  fs.rmSync(userDataDir, {recursive: true, force: true});
}
