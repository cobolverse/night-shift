// Temporary: reduce a crashing pixel program further: blocks, lines and declarations.
import { readFile } from 'node:fs/promises';
import { createRequire } from 'node:module';
const { chromium } = createRequire(import.meta.url)('playwright-core');
const { vertex, pixel } = JSON.parse(await readFile(new URL('./probe.json', import.meta.url), 'utf8'));
let tries = 0, browser = null;
async function crashes(code) {
  tries++;
  browser ??= await chromium.launch({ channel: 'chrome', args: ['--use-gl=angle', '--use-angle=d3d11-warp', '--ignore-gpu-blocklist'] });
  const page = await browser.newPage();
  const r = await page.evaluate(([vs, fs]) => {
    const gl = document.createElement('canvas').getContext('webgl2');
    const sh = (t, c) => { const s = gl.createShader(t); gl.shaderSource(s, c); gl.compileShader(s); return s; };
    const v = sh(gl.VERTEX_SHADER, vs), f = sh(gl.FRAGMENT_SHADER, fs), p = gl.createProgram();
    gl.attachShader(p, v); gl.attachShader(p, f); gl.linkProgram(p);
    const x = gl.getExtension('WEBGL_debug_shaders');
    return { linked: gl.getProgramParameter(p, gl.LINK_STATUS), flog: gl.getShaderInfoLog(f), hlsl: x ? x.getTranslatedShaderSource(f).length : -1 };
  }, [vertex, code]).catch(e => ({ error: e.message }));
  const bad = !r.linked && !r.flog && r.hlsl === 0;
  // A crash takes the GPU process down; Chrome stops giving WebGL after a few, so start again after each.
  if (bad || r.error) { await browser.close(); browser = null; } else await page.close();
  return bad;
}
let lines = pixel.SMALL.split('\n');
console.log('start crashes:', await crashes(lines.join('\n')));
// Spans that can go: a block from a line ending in "{" to its "}", with any "else" after; or one line.
function spans() {
  const out = [];
  for (let i = 0; i < lines.length; i++) {
    const l = lines[i];
    if (/^\s*(?:if|for|while|\} else)\b.*\{\s*$/.test(l) || /^\s*if \(/.test(l)) {
      let d = 0, j = i;
      for (; j < lines.length; j++) { d += (lines[j].match(/\{/g) || []).length - (lines[j].match(/\}/g) || []).length; if (d <= 0 && j > i) break; if (d === 0 && j === i) break; }
      while (j + 1 < lines.length && /^\s*\} else/.test(lines[j]) === false && /^\s*else/.test(lines[j + 1])) j++;
      out.push([i, j]);
    }
    if (/;\s*$/.test(l) && !/^\s*(?:void|int|float) \w+\(/.test(l)) out.push([i, i]);
    if (/^(?:void|int|float) \w+\([^)]*\) \{.*\}\s*$/.test(l)) out.push([i, i]);
  }
  return out.sort((a, b) => (b[1] - b[0]) - (a[1] - a[0]));
}
let progress = true; const needed = new Set();
while (progress && tries < 400) {
  progress = false;
  for (const [a, b] of spans()) {
    const key = lines.slice(a, b + 1).join('\n') + '@' + a;
    if (needed.has(key)) continue;
    const next = lines.slice(0, a).concat(lines.slice(b + 1));
    if (!(await crashes(next.join('\n')))) { needed.add(key); continue; }
    if (true) { lines = next; progress = true; console.log(`  ${lines.length} lines, ${tries} tries`); break; }
    if (tries > 400) break;
  }
}
if (browser) await browser.close();
console.log('----- smallest');
console.log(lines.filter(l => l.trim()).join('\n'));
console.log('----- end');
