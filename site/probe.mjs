// Temporary: compile each pixel program in probe.json on its own, on Direct3D 11, three times.
import { readFile } from 'node:fs/promises';
import { createRequire } from 'node:module';
const { chromium } = createRequire(import.meta.url)('playwright-core');
const { vertex, pixel } = JSON.parse(await readFile(new URL('./probe.json', import.meta.url), 'utf8'));
for (const [name, code] of Object.entries(pixel)) for (let n = 0; n < 1; n++) {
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
  console.log(name, JSON.stringify(r).slice(0, 600));
  await browser.close();
}
