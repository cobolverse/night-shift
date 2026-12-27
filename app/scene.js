// Night Shift's scene, on cob3d: the room BUILD lays out, the COBOL material for
// each part of it, the lamps, and the passes that put it on the stage. It runs in
// a browser, on cob3d's engine, and in Node, on cob3d's core, for the tests.

import { meshBook, rangeBook } from '../vendor/cob3d/src/books.js';
import { layOut, mesh, footprint, PARTS } from './room.js';

// cob3d's own COBOL that Night Shift uses, and Night Shift's.
export const ENGINE = { programs: ['SCENE', 'MESH'], books: ['SCENE', 'GPU', 'LIGHTS', 'SURFACE', 'SHADING'] };
export const OWN = {
  programs: ['BUILD', 'NIGHTLY', 'FLOOR', 'STEEL', 'TAPE', 'PANEL', 'PLATTER', 'FASCIA', 'PAPER', 'SCREEN', 'KEYS', 'SHELL', 'DUST', 'MOTE', 'BRIGHT', 'BLUR', 'FINISH'],
  books: ['ROOM', 'AIR', 'HALL', 'GLOWWORK', 'ROOMLIGHT', 'MACHINES'],
};
// Which program paints which part. Two parts may share one.
export const PAINTS = { STEEL: 'STEEL', TAPE: 'TAPE', PANEL: 'PANEL', PLATTER: 'PLATTER', FASCIA: 'FASCIA', PAPER: 'PAPER', SCREEN: 'SCREEN', KEYS: 'KEYS', FLOOR: 'FLOOR', SHELL: 'SHELL' };

/** Read every source with `get(path)`, which gives text: cob3d's from vendor/cob3d/cobol/, Night Shift's from cobol/. */
export async function readSources(get) {
  const all = await Promise.all([
    ...ENGINE.programs.map(n => get(`vendor/cob3d/cobol/${n}.cob`)), ...ENGINE.books.map(n => get(`vendor/cob3d/cobol/${n}.cpy`)),
    ...OWN.programs.map(n => get(`cobol/${n}.cob`)), ...OWN.books.map(n => get(`cobol/${n}.cpy`)),
  ]);
  const names = [...ENGINE.programs, ...ENGINE.books, ...OWN.programs, ...OWN.books];
  const kinds = [...ENGINE.programs.map(() => 'programs'), ...ENGINE.books.map(() => 'books'), ...OWN.programs.map(() => 'programs'), ...OWN.books.map(() => 'books')];
  const out = { programs: {}, books: {} };
  names.forEach((n, i) => { out[kinds[i]][n] = all[i]; });
  return out;
}

// The lamps SCENE keeps (cob3d has room for four). The ceiling's tubes are lit in
// ROOMLIGHT, by the materials themselves, and aren't among them.
export function lamps(room) {
  const desk = room.boxes.find(b => b.kind === 5 && b.y > 0.5) ?? { x: room.width / 2, y: 0.74, z: room.depth / 2, facing: 1 };
  const s = desk.facing === 2 ? -1 : 1, cpu = room.boxes.find(b => b.kind === 2) ?? { x: 2, z: 6, facing: 1 };
  return [
    // The green of the console screens, on the operator's chair.
    { kind: 'point', at: [desk.x, desk.y + 0.32, desk.z + s * 0.45], tint: [0.25, 1, 0.45], power: 0.9, reach: 3.5, flicker: 0.04 },
    // The red lamp on top of the processor, that comes on when the job has something to say.
    { kind: 'point', at: [cpu.x - 0.3, 1.98, cpu.z], tint: [1, 0.08, 0.04], power: 0, reach: 9 },
    // The moon, through the windows on the south wall.
    { kind: 'sun', at: [0.25, 0.55, 1], tint: [0.32, 0.42, 0.75], power: 0.05 },
    // The operator's lamp, a warm pool on the desk.
    { kind: 'point', at: [desk.x + 0.5, 1.75, desk.z + s * 0.1], tint: [1, 0.72, 0.42], power: 1.1, reach: 4.5, flicker: 0.02 },
  ];
}

/** Lay the room out and put it on an engine (or a core). Returns the room, with its model and parts. */
export function setUp(engine, sources) {
  const room = layOut(sources), model = mesh(room);
  engine.show(model, { lights: lamps(room) });
  room.model = model; room.footprint = footprint(room);
  // The tables the GPU has, as cob3d's core makes them: the one node, the room, is node 1.
  const positions = Float32Array.from(model.positions);
  for (let v = 3; v < positions.length; v += 4) positions[v] = 1;
  room.tables = { TRIANGLES: model.triangles, POSITIONS: positions, 'NORMALS-IN': model.normals, TANGENTS: model.tangents, UVS: model.uvs };
  return room;
}

/** The passes: every part of the room to the picture ROOM, then the glow and the film to the screen. `post` false
 *  draws the room straight to the screen, for the reference renderer. */
export function passes(sources, room, { post = true } = {}) {
  const m = room.model, MESH = meshBook(m.vertexCount, m.triangleCount);
  // On the GPU, each part draws its own run of the list of corners (cob3d's FROM-LIST); the reference renderer
  // draws three CALLs a triangle, which looks the same triangles up.
  const list = m.parts.map(p => ({
    name: p.name, vertex: sources.programs.MESH, vertexFile: 'MESH.cob', pixel: sources.programs[PAINTS[p.name]], file: `${PAINTS[p.name]}.cob`,
    books: { MESH, RANGE: rangeBook(p.firstTriangle, post) }, count: p.triangleCount * 3, depth: true, cull: 'back',
    ...(post ? { to: 'ROOM', indices: m.triangles, first: p.firstTriangle * 3 } : {}),
  }));
  if (!post) return list;
  return [...list,
    { name: 'DUST', vertex: sources.programs.DUST, vertexFile: 'DUST.cob', pixel: sources.programs.MOTE, file: 'MOTE.cob', to: 'ROOM', mode: 'points', count: 3000, blend: 'add', depth: 'test' },
    { name: 'BRIGHT', pixel: sources.programs.BRIGHT, file: 'BRIGHT.cob', to: 'GLOW-A', scale: 0.25 },
    { name: 'ACROSS', pixel: sources.programs.BLUR, file: 'BLUR.cob', to: 'GLOW-B', scale: 0.25, books: { WAY: wayBook('GLOW-A', 1, 0) } },
    { name: 'DOWN', pixel: sources.programs.BLUR, file: 'BLUR.cob', to: 'GLOW-C', scale: 0.25, books: { WAY: wayBook('GLOW-B', 0, 1) } },
    { name: 'FINISH', pixel: sources.programs.FINISH, file: 'FINISH.cob' },
  ];
}

// BLUR is one program run twice, across and then down: its copybook says which picture it reads and which way.
export const wayBook = (from, x, y) => [
  '      * WAY: written by the page for each run of BLUR.',
  `       01 ${from}.`, '          05 FROM-ROW OCCURS 4096 TIMES.', '             10 FROM-DOT OCCURS 4096 TIMES.',
  '                15 FROM-R           COMP-1.', '                15 FROM-G           COMP-1.', '                15 FROM-B           COMP-1.',
  `       78 WAY-X                    VALUE ${x}.`, `       78 WAY-Y                    VALUE ${y}.`,
].join('\n') + '\n';

/** What the room hands the GPU each frame besides what SCENE does. */
export function roomValues(room) {
  return { 'HALL-W': room.width, 'HALL-D': room.depth, 'HALL-H': room.height, FOOTPRINT: room.footprint };
}

export { PARTS };
