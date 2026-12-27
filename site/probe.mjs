// Temporary: find the smallest version of a pixel program that still crashes the GPU process on Direct3D 11.
import { readFile } from 'node:fs/promises';
import { createRequire } from 'node:module';
const { chromium } = createRequire(import.meta.url)('playwright-core');
const { vertex, pixel } = JSON.parse(await readFile(new URL('./probe.json', import.meta.url), 'utf8'));
async function crashes(code) {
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
  return { bad: !r.linked && !r.flog && r.hlsl === 0, r };
}
for (const [name, code0] of Object.entries(pixel)) {
  let code = code0;
  console.log(name, 'start', JSON.stringify((await crashes(code)).r));
  // Calls of paragraphs, one statement to a line: take out each one that the crash doesn't need.
  const lines = code.split('\n');
  const calls = lines.map((l, i) => /^\s*(?:do_\w+|call_c\d+_)\(\);\s*$/.test(l) ? i : -1).filter(i => i >= 0);
  const gone = new Set();
  for (const i of calls) {
    gone.add(i);
    const tryCode = lines.map((l, k) => gone.has(k) ? '' : l).join('\n');
    const { bad } = await crashes(tryCode);
    if (!bad) gone.delete(i);
    console.log(`  line ${i + 1} ${lines[i].trim()}: ${bad ? 'not needed' : 'NEEDED'}`);
  }
  code = lines.map((l, k) => gone.has(k) ? '' : l).join('\n');
  console.log('----- smallest by calls');
  console.log(code.split('\n').filter(l => l.trim()).join('\n'));
  console.log('-----');
}
