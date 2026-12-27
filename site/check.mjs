// node site/check.mjs _site
// Opens the built site in Chrome on its software GPU (SwiftShader), as CI has no
// graphics card, and fails on any script error, failed request or failed step. It
// visits every place in the room at desktop and phone sizes, changes the COBOL and
// checks the room follows, holds the GPU's picture to the reference renderer's, and
// times frames. SHOTS=dir keeps the screenshots; FILM=1 also records a film.
import { createServer } from 'node:http';
import { readFile, writeFile, mkdir, appendFile } from 'node:fs/promises';
import { createRequire } from 'node:module';
import { join, extname, normalize } from 'node:path';
import assert from 'node:assert/strict';

const require = createRequire(import.meta.url), dir = process.argv[2] || '_site', SHOTS = process.env.SHOTS || 'shots';
const TYPES = { '.html': 'text/html; charset=utf-8', '.js': 'text/javascript', '.mjs': 'text/javascript', '.css': 'text/css', '.cob': 'text/plain', '.cpy': 'text/plain', '.woff2': 'font/woff2', '.json': 'application/json', '.jpg': 'image/jpeg', '.png': 'image/png', '.mp4': 'video/mp4', '.gif': 'image/gif' };
let chromium, options = {};
try { ({ chromium } = require('playwright')); } catch { ({ chromium } = require('playwright-core')); options = { channel: 'chrome' }; }
await mkdir(SHOTS, { recursive: true });
await mkdir(join(SHOTS, 'film'), { recursive: true });
const server = createServer(async (req, res) => {
  let path = decodeURIComponent(new URL(req.url, 'http://x').pathname);
  if (path.endsWith('/')) path += 'index.html';
  let body;
  try { body = await readFile(join(dir, normalize(path))); } catch { res.writeHead(404).end(); return; }
  res.writeHead(200, { 'content-type': TYPES[extname(path)] || 'application/octet-stream' }).end(body);
}).listen(0);
const url = `http://localhost:${server.address().port}/`;
const browser = await chromium.launch({ ...options, args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const notes = [];
let failed = 0;

async function show(page, name) {
  await page.screenshot({ path: join(SHOTS, `${name}.png`) });
  if (!process.env.LOG_SHOTS) return;
  const jpeg = await page.screenshot({ type: 'jpeg', quality: 70, scale: 'css' });
  console.log(`::group::${name}.jpg`); console.log(`SHOT ${name} ${jpeg.toString('base64')}`); console.log('::endgroup::');
}

async function visit(name, viewport, path, steps, { allow = [] } = {}) {
  const page = await browser.newPage({ viewport }), problems = [];
  page.on('pageerror', e => problems.push(`script error: ${e.message}`));
  page.on('console', m => { if (m.type() === 'error' && !allow.some(a => a.test(m.text()))) problems.push(`console: ${m.text()}`); else if (process.env.VERBOSE) console.log(`  [${name}] ${m.text()}`); });
  page.on('response', r => r.status() >= 400 && problems.push(`${r.status()} ${r.url()}`));
  try {
    await page.goto(url + path);
    await steps(page);
    const wide = await page.evaluate(() => document.documentElement.scrollWidth > innerWidth + 1);
    assert.ok(!wide, 'the page scrolls sideways');
    assert.deepEqual(problems, []);
    console.log(`ok ${name}`);
  } catch (e) {
    failed++; console.log(`not ok ${name}: ${e.message}`); for (const p of problems) console.log(`  ${p}`);
    await page.screenshot({ path: join(SHOTS, `${name.replace(/\W+/g, '-')}-failed.png`) }).catch(() => {});
  }
  await page.close();
}

const loaded = page => page.waitForFunction(() => window.nightShift || window.nightShiftError, null, { timeout: 240_000 })
  .then(async () => { const bad = await page.evaluate(() => window.nightShiftError ?? null); if (bad) throw new Error(bad); });

/** How the picture looks: its mean, and how many pixels are lamps (bright and warm) and screen (green). */
const look = page => page.evaluate(() => {
  const px = window.nightShift.snapshot(), n = px.length / 4;
  let sum = 0, warm = 0, green = 0, black = 0;
  for (let i = 0; i < n; i++) {
    const [r, g, b] = [px[i * 4], px[i * 4 + 1], px[i * 4 + 2]], l = (r + g + b) / 3; sum += l;
    if (r > 0.8 && g > 0.55 && b < r * 0.85) warm++; if (g > 0.55 && g > r * 1.4 && g > b * 1.3) green++; if (l < 0.02) black++;
  }
  return { mean: sum / n, warm, green, black: black / n, said: document.getElementById('said').textContent, meter: document.getElementById('meter').textContent };
});

// ---- every place in the room, on a desktop
const PLACES = ['tape-drives', 'processor', 'printer', 'console', 'windows', 'library'];
await visit('the room, every place, on a desktop', { width: 1280, height: 800 }, 'index.html', async page => {
  await loaded(page);
  await page.waitForTimeout(3000);
  for (let i = 0; i < PLACES.length; i++) {
    if (i === 1) { await page.evaluate(() => document.querySelectorAll('#places button')[1].click()); await page.waitForTimeout(7000); }
    else { await page.evaluate(i => window.nightShift.go(i), i); await page.waitForTimeout(3000); }
    // look() draws a frame of its own, so the screenshot after it is of this place, however slow the GPU.
    const l = await look(page);
    await show(page, `desktop-${i}-${PLACES[i]}`);
    notes.push(`${PLACES[i]}: mean ${l.mean.toFixed(3)}, ${l.warm} lamp pixels, ${l.green} green, ${(l.black * 100).toFixed(0)}% black. ${l.meter}`);
    assert.ok(l.mean > 0.03 && l.mean < 0.75, `${PLACES[i]}: mean brightness ${l.mean}`);
  }
  const said = await page.textContent('#said');
  notes.push(`desktop: ${said}`);
});

// ---- a phone
await visit('the room on a phone', { width: 390, height: 844 }, 'index.html?at=1', async page => {
  await loaded(page);
  await page.waitForTimeout(6000);
  await show(page, 'phone-processor');
  await page.click('#toggle');
  await page.waitForTimeout(800);
  await show(page, 'phone-desk');
});

// ---- the COBOL, changed: the job, the floor plan, a material, and a mistake
await visit('changing the COBOL changes the room', { width: 1440, height: 900 }, 'index.html?at=2', async page => {
  await loaded(page);
  await page.click('#sound');
  assert.equal(await page.getAttribute('#sound', 'aria-pressed'), 'true');
  await page.click('#toggle');
  await page.click('.tab[data-tab="night"]');
  await page.waitForFunction(() => document.getElementById('printout').textContent.includes('NIGHT SHIFT SAVINGS AND LOAN'), null, { timeout: 60_000 });
  await page.click('.tab[data-tab="cobol"]');
  const edit = async (file, change) => {
    await page.getByRole('tab', { name: file, exact: true }).click();
    const text = await page.inputValue('#editor textarea');
    await page.fill('#editor textarea', change(text));
    await page.click('#editor .run');
    return page.textContent('#editor .told');
  };
  // The job: the bank gets a new name, and the next page of the printout has it.
  let told = await edit('NIGHTLY.cob', t => t.replace('"NIGHT SHIFT SAVINGS AND LOAN"', '"COBOLVERSE SAVINGS AND LOAN"'));
  assert.match(told, /NIGHTLY compiled/);
  await page.waitForFunction(() => window.nightShift.machines.log.some(l => l.startsWith('COBOLVERSE SAVINGS AND LOAN')), null, { timeout: 90_000 });
  // A mistake: the line is named, and the job keeps running.
  told = await edit('NIGHTLY.cob', t => t.replace('ADD 1 TO CARDS-READ', 'ADD 1 TO CARDS-READX'));
  assert.match(told, /line \d+/); assert.match(told, /still running/);
  await show(page, 'editor-mistake');
  await page.click('#editor .undo');
  // The floor plan: a row of tape drives taken away, and BUILD lays the room out again.
  const before = await page.evaluate(() => window.nightShift.room.boxes.length);
  told = await edit('ROOM.cpy', t => t.replace('"TTTTTTTT......DDDDDD.."', '"..............DDDDDD.."'));
  assert.match(told, /BUILD laid the room out again/);
  const after = await page.evaluate(() => window.nightShift.room.boxes.length);
  assert.equal(after, before - 8);
  // A material: the processor's lamps go blue.
  told = await edit('PANEL.cob', t => t.replace('COMPUTE GLOW-B = LIT * (1.2 + 3.2 * HALO * HALO)', 'COMPUTE GLOW-B = LIT * (40 + 60 * HALO * HALO)'));
  assert.match(told, /Compiled for your GPU/);
  await page.waitForTimeout(1500);
  await show(page, 'editor-blue-lamps');
  await page.click('.tab[data-tab="dials"]');
  assert.ok(await page.locator('#dials input').count() > 5);
});

// ---- no WebGL 2: the picture, and the job, as text
await visit('without WebGL 2, the job still runs', { width: 1280, height: 800 }, 'index.html?flat', async page => {
  await page.waitForFunction(() => window.nightShift?.flat, null, { timeout: 60_000 });
  await page.waitForTimeout(1500);
  assert.match(await page.textContent('#printout'), /NIGHT SHIFT SAVINGS AND LOAN/);
  await show(page, 'flat');
}, { allow: [] });

// ---- the GPU against the reference renderer: the same COBOL, compiled to JavaScript and run on the CPU
await visit('the GPU draws what the reference renderer draws', { width: 1240, height: 600 }, 'index.html?manual&size=160x90', async page => {
  await loaded(page);
  const got = await page.evaluate(async () => {
    const { draw } = await import('./test/render.mjs');
    const { passes, roomValues } = await import('./app/scene.js');
    const { engine, room, machines, sources } = window.nightShift, w = 160, h = 90;
    window.nightShift.go(1);
    window.nightShift.drawAt(5);
    const gpu = engine.stage.read('ROOM');
    const v = machines.values(), values = { ...engine.values(5), ...room.tables, ...roomValues(room), ...v, CLOCK: 5 };
    values['CONSOLE-TEXT'] = v['CONSOLE-ROW'].join(''); values.PRINTOUT = v['PRINT-ROW'].join('');
    const cpu = draw(passes(sources, room, { post: false }), values, sources.books, { width: w, height: h });
    const tone = x => Math.min(1, Math.max(0, x * (2.51 * x + 0.03) / (x * (2.43 * x + 0.59) + 0.14))) ** 0.4545;
    const diffs = []; for (let i = 0; i < w * h; i++) diffs.push(Math.max(...[0, 1, 2].map(c => Math.abs(tone(gpu[i * 4 + c]) - tone(cpu[i * 4 + c])))));
    // Side by side, four times the size: the GPU, the CPU, and where they differ.
    const c = Object.assign(document.createElement('canvas'), { width: w * 3, height: h }), x = c.getContext('2d'), img = x.createImageData(w * 3, h);
    for (let y = 0; y < h; y++) for (let i = 0; i < w; i++) for (let k = 0; k < 3; k++) {
      const s = ((h - 1 - y) * w + i) * 4, at = (y * w * 3 + i) * 4;
      img.data[at + k] = tone(gpu[s + k]) * 255; img.data[at + w * 4 + k] = tone(cpu[s + k]) * 255;
      img.data[at + w * 8 + k] = Math.min(255, Math.abs(tone(gpu[s + k]) - tone(cpu[s + k])) * 1020);
      img.data[at + 3] = img.data[at + w * 4 + 3] = img.data[at + w * 8 + 3] = 255;
    }
    x.putImageData(img, 0, 0);
    Object.assign(c.style, { position: 'fixed', left: 0, top: 0, width: `${w * 3 * 2.5}px`, height: `${h * 2.5}px`, imageRendering: 'pixelated', zIndex: 9 });
    document.body.append(c);
    diffs.sort((a, b) => a - b);
    return { mean: diffs.reduce((a, b) => a + b, 0) / diffs.length, p90: diffs[Math.floor(diffs.length * 0.9)], worst: diffs.at(-1) };
  });
  await show(page, 'gpu-against-cpu');
  notes.push(`GPU against the reference renderer, the processor, 160 by 90: mean difference ${got.mean.toFixed(4)}, 90% within ${got.p90.toFixed(4)}, worst ${got.worst.toFixed(3)}.`);
  assert.ok(got.mean < 0.02 && got.p90 < 0.05, JSON.stringify(got));
});

// ---- how long a frame takes, back to back, at 1280 by 720
await visit('frame time', { width: 1280, height: 720 }, 'index.html?manual&size=1280x720', async page => {
  await loaded(page);
  const r = await page.evaluate(async () => {
    const { gpuOf } = await import('./vendor/cob3d/src/meter.js');
    const n = window.nightShift, times = [];
    n.go(0);
    for (let i = 0; i < 30; i++) { const t = performance.now(); n.drawAt(10 + i / 30); if (i >= 5) times.push(performance.now() - t); await new Promise(r => setTimeout(r, 0)); }
    times.sort((a, b) => a - b);
    return { median: times[times.length >> 1], best: times[0], ...gpuOf(n.engine.gl) };
  });
  notes.push(`Frame, 1280 by 720, all passes, on ${r.name}: median ${r.median.toFixed(1)} ms, best ${r.best.toFixed(1)} ms.`);
  await writeFile(join(SHOTS, 'frame-time.json'), JSON.stringify(r, null, 2));
});

// ---- FILM=1: a short film, frame by frame, at a fixed clock
if (process.env.FILM) await visit('a film', { width: 1280, height: 720 }, `index.html?manual&size=${process.env.FILM_SIZE || '1280x720'}`, async page => {
  await loaded(page);
  await page.addStyleTag({ content: '.top,.bottom,.desk{display:none!important}' });
  const frames = Number(process.env.FILM_FRAMES || 240), canvas = page.locator('#view');
  await page.evaluate(() => { window.nightShift.go(0); for (let t = 0; t < 2; t += 1 / 30) window.nightShift.drawAt(t); });
  for (let f = 0; f < frames; f++) {
    await page.evaluate(t => { if (Math.abs(t - 4.5) < 1e-6) window.nightShift.go(1, false); window.nightShift.drawAt(t); }, 2 + f / 30);
    await canvas.screenshot({ path: join(SHOTS, 'film', `${String(f).padStart(4, '0')}.png`) });
    if (f % 50 === 25 && process.env.LOG_SHOTS) { const jpeg = await canvas.screenshot({ type: 'jpeg', quality: 70 }); console.log(`SHOT film-${f} ${jpeg.toString('base64')}`); }
  }
  notes.push(`Film: ${frames} frames.`);
});

await browser.close(); server.close();
for (const n of notes) console.log(`# ${n}`);
if (process.env.GITHUB_STEP_SUMMARY) await appendFile(process.env.GITHUB_STEP_SUMMARY, `### Night Shift in Chrome (software GPU)\n\n${notes.map(n => `- ${n}`).join('\n')}\n`);
process.exit(failed ? 1 : 0);
