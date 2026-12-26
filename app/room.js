// The room: BUILD's boxes, turned into triangles for cob3d.
//
// BUILD (COBOL, run on the CPU) decides where every box stands, how big it is
// and which material paints each face. This file only does the geometry: five
// faces to a box, a floor, four walls and a ceiling, each face with texture
// coordinates in metres, so that a material can measure where it is on it. A
// face's tag (machine number times sixteen, plus its kind) rides in the
// tangent's fourth number, which the materials read as GRAIN-W.

import { compile } from '../vendor/cob3d/vendor/cobgl/src/cobgl.js';

export const PARTS = ['STEEL', 'TAPE', 'PANEL', 'PLATTER', 'FASCIA', 'PAPER', 'SCREEN', 'KEYS', 'FLOOR', 'SHELL'];
export const PART = Object.fromEntries(PARTS.map((p, i) => [p, i + 1]));
export const KINDS = ['TAPE-DRIVE', 'PROCESSOR', 'DISK-DRIVE', 'PRINTER', 'DESK', 'READER'];
const FOOT = 64;

/** Compile BUILD for the CPU. A mistake throws a CobolError with its line. */
export function builder(sources) {
  const made = compile(sources.programs.BUILD, { target: 'js', books: sources.books, file: 'BUILD.cob' });
  return new Function(made.code)();
}

/** Run BUILD and read its boxes. */
export function layOut(sources) {
  const { L, RUN } = builder(sources);
  RUN();
  const boxes = [];
  for (let i = 0; i < L.BOX_COUNT; i++) boxes.push({
    x: L.BOX_X[i], y: L.BOX_Y[i], z: L.BOX_Z[i], w: L.BOX_W[i], h: L.BOX_H[i], d: L.BOX_D[i],
    facing: L.BOX_FACING[i], front: L.BOX_FRONT[i], top: L.BOX_TOP[i], sides: L.BOX_SIDES[i], kind: L.BOX_KIND[i], machine: L.BOX_MACHINE[i],
  });
  return { boxes, width: L.ROOM_WIDTH, depth: L.ROOM_DEPTH, height: L.ROOM_HEIGHT, counts: [...L.MACHINES_OF] };
}

/** The floor plan as BUILD saw it: how tall the machine on each 0.9 m square is, for FLOOR's shadows. */
export function footprint(room) {
  const out = new Float32Array(FOOT * FOOT);
  for (const b of room.boxes) {
    if (b.y > 0.01) continue;
    const c = Math.floor(b.x / 0.9), r = Math.floor(b.z / 0.9);
    if (c >= 0 && c < FOOT && r >= 0 && r < FOOT) out[r * FOOT + c] = Math.max(out[r * FOOT + c], b.h);
  }
  return out;
}

/** Triangles for the room, grouped by material, as cob3d's glTF reader would give them. */
export function mesh(room) {
  const faces = new Map(PARTS.map(p => [PART[p], []]));
  // A face: its lower left corner, the way across it (u) and up it (v), in metres.
  const quad = (part, o, u, v, tag) => faces.get(part).push({ o, u, v, tag });
  for (const b of room.boxes) {
    const s = b.facing === 2 ? -1 : 1;                       // the front looks along +z (south) or -z (north)
    const tag = b.machine * 16 + b.kind;
    // across: left to right as you stand in front of the machine and face it
    const right = [s, 0, 0], fwd = [0, 0, s];
    const at = (a, up, f) => [b.x + right[0] * a + fwd[0] * f, b.y + up, b.z + right[2] * a + fwd[2] * f];
    const hw = b.w / 2, hd = b.d / 2;
    const R = k => right.map(v => v * k), F = k => fwd.map(v => v * k), U = k => [0, k, 0];
    quad(b.front, at(-hw, 0, hd), R(b.w), U(b.h), tag);                    // front
    quad(b.sides, at(hw, 0, -hd), R(-b.w), U(b.h), tag);                   // back
    quad(b.sides, at(hw, 0, hd), F(-b.d), U(b.h), tag);                    // right side
    quad(b.sides, at(-hw, 0, -hd), F(b.d), U(b.h), tag);                   // left side
    quad(b.top, at(-hw, b.h, hd), R(b.w), F(-b.d), tag);                   // top, front edge at v = 0
  }
  const { width: W, depth: D, height: H } = room;
  quad(PART.FLOOR, [0, 0, 0], [0, 0, D], [W, 0, 0], 0);                   // up is +y: u along z, v along x
  quad(PART.SHELL, [0, H, 0], [W, 0, 0], [0, 0, D], 1);                   // the ceiling, looking down
  quad(PART.SHELL, [0, 0, 0], [W, 0, 0], [0, H, 0], 2);                   // the north wall
  quad(PART.SHELL, [W, 0, D], [-W, 0, 0], [0, H, 0], 3);                  // the south wall, with the windows
  quad(PART.SHELL, [W, 0, 0], [0, 0, D], [0, H, 0], 4);                   // the east wall, with the door
  quad(PART.SHELL, [0, 0, D], [0, 0, -D], [0, H, 0], 5);                  // the west wall

  const pos = [], nrm = [], tan = [], uv = [], tri = [], materials = [];
  let first = 0;
  for (const [part, list] of faces) {
    const start = tri.length / 3;
    for (const { o, u, v, tag } of list) {
      const lu = Math.hypot(...u), lv = Math.hypot(...v);
      if (!lu || !lv) continue;
      const n = [u[1] * v[2] - u[2] * v[1], u[2] * v[0] - u[0] * v[2], u[0] * v[1] - u[1] * v[0]], ln = Math.hypot(...n);
      const base = pos.length / 4;
      for (const [a, c] of [[0, 0], [1, 0], [1, 1], [0, 1]]) {
        pos.push(o[0] + u[0] * a + v[0] * c, o[1] + u[1] * a + v[1] * c, o[2] + u[2] * a + v[2] * c, 0);
        nrm.push(n[0] / ln, n[1] / ln, n[2] / ln);
        tan.push(u[0] / lu, u[1] / lu, u[2] / lu, tag);
        uv.push(a * lu, c * lv);
      }
      tri.push(base, base + 1, base + 2, base, base + 2, base + 3);
    }
    const count = tri.length / 3 - start;
    if (count) materials.push({ part, name: PARTS[part - 1], firstTriangle: start, triangleCount: count });
    first += count;
  }
  const lo = [0, 0, 0], hi = [W, H, D];
  return {
    nodes: [{ name: 'Room', parent: -1, move: [0, 0, 0], turn: [0, 0, 0, 1], size: [1, 1, 1], local: { lo, hi } }],
    materials: [], parts: materials,
    positions: Float32Array.from(pos), normals: Float32Array.from(nrm), tangents: Float32Array.from(tan), uvs: Float32Array.from(uv),
    triangles: Int32Array.from(tri), vertexCount: pos.length / 4, triangleCount: tri.length / 3,
  };
}
