import { test } from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import { compile } from '../vendor/cob3d/vendor/cobgl/src/cobgl.js';
import { createCore } from '../vendor/cob3d/src/cob3d.js';
import { meshBook, rangeBook } from '../vendor/cob3d/src/books.js';
import { readSources, setUp, passes, roomValues, OWN, wayBook } from '../app/scene.js';
import { layOut, mesh } from '../app/room.js';
import { createJob, tape } from '../app/job.js';
import { createMachines } from '../app/machines.js';
import { stations } from '../app/camera.js';
import { draw } from './render.mjs';

const root = new URL('../', import.meta.url);
const sources = await readSources(async p => fs.readFileSync(new URL(p, root), 'utf8'));

test('every line of Night Shift\'s COBOL fits in columns 8 to 72', () => {
  for (const kind of ['programs', 'books']) for (const name of OWN[kind]) sources[kind][name].split('\n').forEach((l, i) => {
    assert.ok(l.length <= 72, `${name} line ${i + 1} is ${l.length} columns`);
    if (l.trim()) assert.ok(/^ {6}[ *]/.test(l), `${name} line ${i + 1} starts in the wrong column`);
  });
});

test('BUILD lays the room out from the floor plan', () => {
  const room = layOut(sources);
  assert.deepEqual(room.counts, [24, 8, 12, 2, 2, 1]);
  assert.equal(room.width, 22 * 0.9); assert.equal(room.depth, 12 * 0.9);
  const tapes = room.boxes.filter(b => b.kind === 1);
  assert.equal(tapes.length, 24);
  assert.ok(tapes.every(b => b.front === 2 && b.h > 1.8), 'every tape drive has a TAPE front');
  assert.equal(new Set(tapes.map(b => b.facing)).size, 2, 'tape drives face both ways');
  const m = mesh(room);
  assert.equal(m.triangleCount, room.boxes.length * 10 + 12);
  assert.ok(Math.max(...m.triangles) < m.vertexCount);
});

test('a machine faces the way its letter says', () => {
  const plan = sources.books.ROOM.replace('"TTTTTTTT......DDDDDD.."', '"tttttttt......DDDDDD.."');
  const room = layOut({ ...sources, books: { ...sources.books, ROOM: plan } });
  assert.ok(room.boxes.filter(b => b.kind === 1).every(b => b.facing === 2));
});

test('NIGHTLY posts to the cent, prints, and tells the console', () => {
  const job = createJob(sources.programs.NIGHTLY);
  const first = job.next();
  assert.equal(first.kind, 'H');
  assert.match(first.printed[0], /^NIGHT SHIFT SAVINGS AND LOAN +NIGHTLY POSTING RUN +NIGHT 0001 +PAGE 0001/);
  assert.match(first.told, /^NS001I NIGHTLY STARTED, NIGHT 0001/);
  // Replay the night in JavaScript, in cents, and hold the job's balances to it.
  const cards = tape(1), cents = Array.from({ length: 25 }, (_, a) => a * 73117 + 25000);
  let deposits = 0, last;
  for (const card of cards.slice(1)) {
    const r = job.next(), a = Number(card.slice(0, 4)), amount = Number(card.slice(5, 12));
    if (card[4] === 'D' && a >= 1 && a <= 24) { cents[a] += amount; deposits += amount; }
    if (card[4] === 'W' && a >= 1 && a <= 24) { cents[a] -= amount; if (cents[a] < 0) cents[a] -= 1500; }
    if ((card[4] === 'D' || card[4] === 'W') && a >= 1 && a <= 24) {
      const shown = r.printed[0].slice(57, 70).trim(), neg = shown.endsWith('-');
      const got = Math.round(Number(shown.replace(/[,-]/g, '')) * 100) * (neg ? -1 : 1);
      const before = card[4] === 'W' && cents[a] < 0 ? cents[a] + 1500 : cents[a];
      assert.equal(got, before, `account ${a} after ${card.trim()}`);
    }
    last = r;
  }
  assert.ok(last.ends);
  const total = Math.round(Number(last.printed[0].slice(42, 55).trim().replace(/,/g, '')) * 100);
  assert.equal(total, deposits, 'the night\'s deposits');
  assert.match(last.told, /^NS999I NIGHTLY ENDED {2}RC=00(00|04|08)/);
});

test('every material compiles for the GPU and the CPU', () => {
  const room = layOut(sources), m = mesh(room);
  const books = { ...sources.books, MESH: meshBook(m.vertexCount, m.triangleCount), RANGE: rangeBook(0), WAY: wayBook('GLOW-A', 1, 0) };
  for (const p of passes(sources, { ...room, model: m })) {
    const vertex = p.vertex && compile(p.vertex, { books: { ...books, ...p.books }, file: p.vertexFile, memory: true, dials: true });
    const made = compile(p.pixel, { books: { ...books, ...p.books }, file: p.file, memory: true, dials: true, ...(vertex ? { from: vertex } : {}) });
    assert.match(made.code, /void main/, p.name);
    compile(p.pixel, { books: { ...books, ...p.books }, file: p.file, target: 'js' });
  }
});

test('the reference renderer draws the room: lamps, tubes and the dark between', async () => {
  const w = 96, h = 54, core = createCore(sources, { ground: false, sky: false, aspect: () => w / h });
  const room = setUp(core, sources), machines = createMachines(room), job = createJob(sources.programs.NIGHTLY);
  for (let i = 0; i < 20; i++) machines.card(job.next(), job.cardBytes);
  for (let i = 0; i < 30; i++) machines.step(1 / 30, i / 30);
  const s = stations(room)[1];
  core.camera({ lookAt: s.at, yaw: s.yaw, pitch: s.pitch, distance: s.distance, fov: 64, near: 0.05, far: 80, drift: 0, now: true });
  const v = machines.values(), values = { ...core.values(1), ...core.tables, ...roomValues(room), ...v, CLOCK: 1 };
  values['CONSOLE-TEXT'] = v['CONSOLE-ROW'].join(''); values.PRINTOUT = v['PRINT-ROW'].join('');
  const px = draw(passes(sources, room, { post: false }), values, sources.books, { width: w, height: h });
  let bright = 0, dark = 0, sum = 0;
  for (let i = 0; i < w * h; i++) { const l = Math.max(px[i * 4], px[i * 4 + 1], px[i * 4 + 2]); sum += l; if (l > 2) bright++; if (l < 0.02) dark++; }
  assert.ok(bright > 3, `${bright} pixels brighter than paint`);
  assert.ok(dark < w * h * 0.5, `${dark} of ${w * h} pixels black`);
  assert.ok(sum / (w * h) > 0.02 && sum / (w * h) < 2, `mean ${sum / (w * h)}`);
});
