// A reference renderer: the same COBOL, compiled to JavaScript, drawing a frame
// with no GPU. It is cob3d's (test/reference.mjs there), taking a list of passes:
// a triangle at a time, clipped at the near plane, with a depth buffer, and the
// pixel program CALLed once for each pixel. Slow, and the answer the GPU is held to.
import { compile } from '../vendor/cob3d/vendor/cobgl/src/cobgl.js';

const under = s => s.replace(/-/g, '_');

function cpu(source, books, file) {
  const made = compile(source, { target: 'js', books, file }), { L, RUN } = new Function(made.code)();
  const tables = new Map(made.linkage.filter(r => r.fields.some(f => f.dims?.length)).map(r => [r.name, r.fields]));
  const text = new Map(made.linkage.filter(r => L[under(r.name)] instanceof Uint8Array).map(r => [r.name, L[under(r.name)]]));
  function put(values) {
    for (const [name, v] of Object.entries(values)) {
      if (text.has(name) && typeof v === 'string') { const b = text.get(name); for (let i = 0; i < b.length; i++) b[i] = i < v.length ? v.charCodeAt(i) : 32; continue; }
      if (tables.has(name)) {
        const fields = tables.get(name), k = fields.length;
        fields.forEach((f, j) => { const key = under(f.name), n = L[key].length, a = new Float64Array(n); for (let i = 0; i < n && i * k + j < v.length; i++) a[i] = v[i * k + j]; L[key] = a; });
      } else if (under(name) in L && typeof L[under(name)] === 'number') L[under(name)] = v;
    }
  }
  return { L, RUN, put, made };
}

/** Draw `list` (stage passes, to the screen) at w by h, with `values` by COBOL name. RGBA floats, bottom row first. */
export function draw(list, values, books, { width = 160, height = 90 } = {}) {
  values = { ...values, 'SCREEN-W': width, 'SCREEN-H': height };
  const color = new Float32Array(width * height * 4), depth = new Float32Array(width * height).fill(Infinity);
  for (let i = 3; i < color.length; i += 4) color[i] = 1;
  for (const pass of list) {
    const all = { ...books, ...pass.books };
    const pixel = cpu(pass.pixel, all, pass.file);
    pixel.put(values);
    const vertex = cpu(pass.vertex, all, pass.vertexFile);
    vertex.put(values);
    const outs = vertex.made.linkage.filter(r => r.name !== 'VERTEX' && r.fields.every(f => !f.dims?.length) && pixel.made.linkage.some(p => p.name === r.name)).flatMap(r => r.fields.map(f => under(f.name)));
    const clip = ['CLIP_X', 'CLIP_Y', 'CLIP_Z', 'CLIP_W'];
    const corner = n => { vertex.L.VERTEX_NO = n; vertex.RUN(); return { c: clip.map(k => vertex.L[k]), v: outs.map(k => vertex.L[k]) }; };
    for (let t = 0; t < pass.count; t += 3) {
      let poly = nearClip([corner(t), corner(t + 1), corner(t + 2)]);
      if (poly.length < 3) continue;
      const scr = poly.map(p => ({ x: (p.c[0] / p.c[3] * 0.5 + 0.5) * width, y: (p.c[1] / p.c[3] * 0.5 + 0.5) * height, z: p.c[2] / p.c[3], iw: 1 / p.c[3], v: p.v }));
      for (let k = 1; k + 1 < scr.length; k++) raster(scr[0], scr[k], scr[k + 1]);
    }
    function raster(a, b, c) {
      const area = (b.x - a.x) * (c.y - a.y) - (c.x - a.x) * (b.y - a.y);
      if (area === 0 || (pass.cull === 'back' && area < 0) || (pass.cull === 'front' && area > 0)) return;
      const x0 = Math.max(0, Math.floor(Math.min(a.x, b.x, c.x))), x1 = Math.min(width - 1, Math.ceil(Math.max(a.x, b.x, c.x)));
      const y0 = Math.max(0, Math.floor(Math.min(a.y, b.y, c.y))), y1 = Math.min(height - 1, Math.ceil(Math.max(a.y, b.y, c.y)));
      for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) {
        const px = x + 0.5, py = y + 0.5;
        const wa = ((b.x - px) * (c.y - py) - (c.x - px) * (b.y - py)) / area, wb = ((c.x - px) * (a.y - py) - (a.x - px) * (c.y - py)) / area, wc = 1 - wa - wb;
        if (wa < 0 || wb < 0 || wc < 0) continue;
        const z = wa * a.z + wb * b.z + wc * c.z, i = y * width + x;
        if (pass.depth && z > depth[i]) continue;
        const iw = wa * a.iw + wb * b.iw + wc * c.iw;
        outs.forEach((k, j) => { pixel.L[k] = (wa * a.v[j] * a.iw + wb * b.v[j] * b.iw + wc * c.v[j] * c.iw) / iw; });
        pixel.L.PIXEL_X = px; pixel.L.PIXEL_Y = py; pixel.RUN();
        if (pass.depth && pass.depth !== 'test') depth[i] = z;
        color[i * 4] = pixel.L.OUT_R; color[i * 4 + 1] = pixel.L.OUT_G; color[i * 4 + 2] = pixel.L.OUT_B;
      }
    }
  }
  return color;
}

function nearClip(poly) {
  const d = p => p.c[2] + p.c[3], out = [];
  for (let i = 0; i < poly.length; i++) {
    const a = poly[i], b = poly[(i + 1) % poly.length], da = d(a), db = d(b);
    if (da >= 0) out.push(a);
    if ((da >= 0) !== (db >= 0)) { const t = da / (da - db), mix = (p, q) => p.map((v, k) => v + (q[k] - v) * t); out.push({ c: mix(a.c, b.c), v: mix(a.v, b.v) }); }
  }
  return out;
}
