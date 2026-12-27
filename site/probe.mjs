// Temporary: compile each pixel program in probe.json on its own, on Direct3D 11.
import { readFile } from 'node:fs/promises';
import { createRequire } from 'node:module';
const { chromium } = createRequire(import.meta.url)('playwright-core');
const { vertex, pixel } = JSON.parse(await readFile(new URL('./probe.json', import.meta.url), 'utf8'));
for (const [name, code] of Object.entries(pixel)) {
  const browser = await chromium.launch({ channel: 'chrome', args: ['--use-gl=angle', '--use-angle=d3d11-warp', '--ignore-gpu-blocklist', '--enable-logging=stderr', '--v=1', '--disable-gpu-shader-disk-cache'] });
  const page = await browser.newPage();
  const r = await page.evaluate(([vs, fs]) => {
    const gl = document.createElement('canvas').getContext('webgl2');
    const sh = (t, c) => { const s = gl.createShader(t); gl.shaderSource(s, c); gl.compileShader(s); return s; };
    const t0 = performance.now(), v = sh(gl.VERTEX_SHADER, vs), f = sh(gl.FRAGMENT_SHADER, fs), p = gl.createProgram();
    gl.attachShader(p, v); gl.attachShader(p, f); gl.linkProgram(p);
    const linked = gl.getProgramParameter(p, gl.LINK_STATUS);
    return { linked, vc: gl.getShaderParameter(v, gl.COMPILE_STATUS), fc: gl.getShaderParameter(f, gl.COMPILE_STATUS), lost: gl.isContextLost(), vlog: gl.getShaderInfoLog(v), flog: gl.getShaderInfoLog(f), plog: gl.getProgramInfoLog(p), hlsl: (x => x ? x.getTranslatedShaderSource(f).length : 'no ext')(gl.getExtension('WEBGL_debug_shaders')), ms: Math.round(performance.now() - t0) };
  }, [vertex, code]).catch(e => ({ error: e.message }));
  console.log(name, JSON.stringify(r).slice(0, 3000));
  await browser.close();
}
