// node site/d3d.mjs _site
// Opens the built site in Chrome on Windows, drawing through ANGLE's Direct3D 11
// backend (WARP, Windows' own software D3D11, on a runner with no graphics card).
// That backend turns GLSL into HLSL and compiles it with Microsoft's compiler,
// which refuses things SwiftShader takes; most people on Windows see the page this
// way. Fails if the page reports an error, or if Chrome did not use Direct3D 11.
import { createServer } from 'node:http';
import { readFile } from 'node:fs/promises';
import { createRequire } from 'node:module';
import { join, extname, normalize } from 'node:path';

const require = createRequire(import.meta.url), dir = process.argv[2] || '_site';
const { chromium } = require('playwright-core');
const TYPES = { '.html': 'text/html; charset=utf-8', '.js': 'text/javascript', '.mjs': 'text/javascript', '.css': 'text/css', '.cob': 'text/plain', '.cpy': 'text/plain', '.woff2': 'font/woff2', '.json': 'application/json', '.jpg': 'image/jpeg', '.png': 'image/png' };
const server = createServer(async (req, res) => {
  let path = decodeURIComponent(new URL(req.url, 'http://x').pathname);
  if (path.endsWith('/')) path += 'index.html';
  let body;
  try { body = await readFile(join(dir, normalize(path))); } catch { res.writeHead(404).end(); return; }
  res.writeHead(200, { 'content-type': TYPES[extname(path)] || 'application/octet-stream' }).end(body);
}).listen(0);
const url = `http://localhost:${server.address().port}/`;
const angle = process.env.ANGLE || 'd3d11-warp';
const browser = await chromium.launch({ channel: process.env.CHANNEL || 'chrome', args: ['--use-gl=angle', `--use-angle=${angle}`, '--ignore-gpu-blocklist', '--enable-unsafe-swiftshader'] });
let failed = 0;
for (const [name, path] of [['the room', 'index.html'], ['the room, no glow', 'index.html?still=40']]) {
  const page = await browser.newPage({ viewport: { width: 1280, height: 720 } }), problems = [];
  page.on('pageerror', e => problems.push(`script error: ${e.message}`));
  page.on('console', m => { if (m.type() === 'error') problems.push(`console: ${m.text()}`); });
  await page.goto(url + path);
  const renderer = await page.evaluate(() => {
    const gl = document.createElement('canvas').getContext('webgl2'), x = gl?.getExtension('WEBGL_debug_renderer_info');
    return gl ? (x ? gl.getParameter(x.UNMASKED_RENDERER_WEBGL) : gl.getParameter(gl.RENDERER)) : 'no WebGL 2';
  });
  console.log(`${name}: ${renderer}`);
  if (!/Direct3D11|D3D11/i.test(renderer)) { console.log(`not ok ${name}: Chrome did not draw with Direct3D 11`); failed++; await page.close(); continue; }
  const bad = await page.waitForFunction(() => window.nightShift || window.nightShiftError, null, { timeout: 300_000 })
    .then(() => page.evaluate(() => window.nightShiftError ?? null)).catch(e => `never loaded: ${e.message}`);
  if (!bad) {
    // A few frames, and the picture read back: a program that links but draws nothing shows here.
    await page.waitForTimeout(4000);
    const mean = await page.evaluate(() => { const px = window.nightShift.snapshot(); let s = 0; for (let i = 0; i < px.length; i += 4) s += px[i] + px[i + 1] + px[i + 2]; return s / (px.length / 4) / 3; });
    console.log(`  mean brightness ${mean.toFixed(3)}`);
    if (!(mean > 0.03)) problems.push(`the picture is black (mean ${mean})`);
    const said = await page.evaluate(() => document.getElementById('meter')?.textContent);
    console.log(`  ${said}`);
    if (process.env.LOG_SHOTS) console.log(`SHOT d3d-${name.replace(/\W+/g, '-')} ${(await page.screenshot({ type: 'jpeg', quality: 70 })).toString('base64')}`);
  }
  if (bad) problems.push(bad);
  if (problems.length) { failed++; console.log(`not ok ${name}`); for (const p of problems) console.log(`  ${p}`); }
  else console.log(`ok ${name}`);
  await page.close();
}
await browser.close(); server.close();
process.exit(failed ? 1 : 0);
