// Temporary: reduce a pixel program that crashes the GPU process on Direct3D 11.
import { readFile } from 'node:fs/promises';
import { createRequire } from 'node:module';
const { chromium } = createRequire(import.meta.url)('playwright-core');
const { vertex, pixel } = JSON.parse(await readFile(new URL('./probe.json', import.meta.url), 'utf8'));
let tries = 0;
async function crashes(code) {
  tries++;
  const browser = await chromium.launch({ channel: 'chrome', args: ['--use-gl=angle', '--use-angle=d3d11-warp', '--ignore-gpu-blocklist'] });
  const page = await browser.newPage();
  const r = await page.evaluate(([vs, fs]) => {
    const gl = document.createElement('canvas').getContext('webgl2');
    const sh = (t, c) => { const s = gl.createShader(t); gl.shaderSource(s, c); gl.compileShader(s); return s; };
    const v = sh(gl.VERTEX_SHADER, vs), f = sh(gl.FRAGMENT_SHADER, fs), p = gl.createProgram();
    gl.attachShader(p, v); gl.attachShader(p, f); gl.linkProgram(p);
    const x = gl.getExtension('WEBGL_debug_shaders');
    return { linked: gl.getProgramParameter(p, gl.LINK_STATUS), flog: gl.getShaderInfoLog(f), hlsl: x ? x.getTranslatedShaderSource(f).length : -1 };
  }, [vertex, code]).catch(e => ({ error: e.message }));
  await browser.close();
  return !r.linked && !r.flog && r.hlsl === 0;
}
const code = pixel.SMALL, lines = code.split('\n');
console.log('start crashes:', await crashes(code));
// Lines that can go without breaking the program: a simple assignment, or a call of a paragraph.
let cand = lines.map((l, i) => /^\s*[A-Za-z_][\w\[\]]* = [^;]*;\s*$|^\s*(?:do_\w+|call_c\d+_)\(\);\s*$/.test(l) && !/^(?:const |int |float |bool |uniform )/.test(l) ? i : -1).filter(i => i >= 0);
const gone = new Set();
const text = () => lines.map((l, k) => gone.has(k) ? '' : l).join('\n');
for (let size = 64; size >= 1; size = size >> 1) {
  for (let at = 0; at < cand.length; at += size) {
    const chunk = cand.slice(at, at + size).filter(i => !gone.has(i));
    if (!chunk.length) continue;
    chunk.forEach(i => gone.add(i));
    if (!(await crashes(text()))) chunk.forEach(i => gone.delete(i));
  }
  console.log(`size ${size}: ${gone.size} of ${cand.length} gone, ${tries} tries`);
  if (tries > 150) break;
}
console.log('----- smallest');
console.log(text().split('\n').filter(l => l.trim()).join('\n'));
console.log('-----');
