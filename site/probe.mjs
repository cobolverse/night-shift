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
function opens() {
  const out = [];
  lines.forEach((l, i) => { if (/^\s*(?:if \(.*\)|bool \w+ = true; for \(.*\)) \{\s*$/.test(l) || /^\s*\} else(?: if \(.*\))? \{\s*$/.test(l)) out.push(i); if (/^(?:int|float|bool) \w+ = [^;]*;\s*$/.test(l) || /^const int m_\w+/.test(l) || /^uniform /.test(l) || /^in float/.test(l)) out.push(-i - 1); });
  return out;
}
let progress = true; const needed = new Set();
while (progress && tries < 2500) {
  progress = false;
  for (const o of opens()) {
    const next = lines.slice();
    if (o < 0) next[-o - 1] = ''; else next[o] = next[o].replace(/^(\s*)(?:\} else(?: if \(.*\))? \{|if \(.*\) \{|bool \w+ = true; for \(.*\) \{)\s*$/, (m, w) => m.trim().startsWith('}') ? `${w}} {` : `${w}{`);
    if (next[o < 0 ? -o - 1 : o] === lines[o < 0 ? -o - 1 : o]) continue;
    const key = 'o' + (o < 0 ? lines[-o - 1] : lines[o]);
    if (needed.has(key)) continue;
    if (await crashes(next.join('\n'))) { lines = next; progress = true; console.log(`  opened, ${tries} tries`); } else needed.add(key);
  }
  for (const [a, b] of spans()) {
    const key = lines.slice(a, b + 1).join('\n');
    if (needed.has(key)) continue;
    const next = lines.slice(0, a).concat(lines.slice(b + 1));
    if (!(await crashes(next.join('\n')))) { needed.add(key); continue; }
    if (true) { lines = next; progress = true; console.log(`  ${lines.length} lines, ${tries} tries`); break; }
    if (tries > 2500) break;
  }
}
if (browser) await browser.close();
console.log('----- smallest');
console.log(lines.filter(l => l.trim()).join('\n'));
console.log('----- end');
