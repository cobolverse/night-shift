// Night Shift: the page. A 1974 machine room, drawn by cob3d, laid out by BUILD,
// painted by COBOL materials and running NIGHTLY, all of which you can change.
import { createEngine } from '../vendor/cob3d/src/cob3d.js';
import { createMeter, describe } from '../vendor/cob3d/src/meter.js';
import { readSources, setUp, passes, roomValues } from './scene.js';
import { createJob } from './job.js';
import { createMachines } from './machines.js';
import { stations, walk } from './camera.js';
import { createEditor } from './editor.js';
import { createSound } from './sound.js';

const q = new URLSearchParams(location.search);
const $ = id => document.getElementById(id);
const said = $('said'), canvas = $('view');
const say = (text, bad = false) => { said.textContent = text; said.classList.toggle('bad', bad); };
const still = q.has('still') ? Number(q.get('still')) || 30 : null;
const CARD_EVERY = 0.42;

const get = async path => { const r = await fetch(new URL(`../${path}`, import.meta.url)); if (!r.ok) throw new Error(`${path}: ${r.status}`); return r.text(); };

async function start() {
  const t0 = performance.now();
  const sources = await readSources(get), original = structuredClone(sources);
  const gpu = !q.has('flat') && !!document.createElement('canvas').getContext('webgl2');
  let job = createJob(sources.programs.NIGHTLY);
  if (!gpu) return flat(sources, job);

  const size = q.get('size')?.split('x').map(Number) ?? null;
  const engine = await createEngine(canvas, { sources, size, ground: false, sky: false, ...(q.get('ratio') ? { pixelRatio: Number(q.get('ratio')) } : {}) });
  let room = setUp(engine, sources), machines = createMachines(room), places = stations(room);
  engine.camera({ fov: 64, near: 0.05, far: 80, now: true });
  let tour = walk(engine, places);
  const built = engine.build(passes(sources, room));
  // Start part way through the night, so that the printer and the console have something on them.
  const warm = () => { for (let i = 0; i < 26; i++) machines.card(job.next(), job.cardBytes); };
  warm();
  const lines = Object.values(sources.programs).concat(Object.values(sources.books)).reduce((n, s) => n + s.split('\n').filter(l => l.trim() && l[6] !== '*').length, 0);
  say(`${lines.toLocaleString('en')} lines of COBOL: the room laid out by BUILD in ${room.boxes.length} boxes, painted by ${built.compiled} GPU programs, and NIGHTLY running. Ready in ${Math.round(performance.now() - t0)} ms.`);
  window.nightShift = { engine, get room() { return room; }, get job() { return job; }, get machines() { return machines; }, sources };

  // ---- each frame: the job reads a card now and then, the machines move, the camera walks, the GPU draws
  let sound = null;
  const readCard = () => { const r = job.next(); machines.card(r, job.cardBytes); if (sound?.on) { sound.read(); r.printed.forEach(l => sound.print(l)); } };
  $('sound').addEventListener('click', async e => { sound ??= createSound(); const on = await sound.toggle(); e.currentTarget.setAttribute('aria-pressed', String(on)); e.currentTarget.textContent = on ? 'Sound off' : 'Sound on'; });
  const meter = createMeter(engine.gl), box = $('meter');
  let last = null, nextCard = 0, shown = 0, slow = 0, paused = false;
  const begin = performance.now();
  function frame(now) {
    const t = still ?? (now - begin) / 1000, dt = last === null ? 0 : Math.min(0.1, t - last);
    last = t;
    if (!paused && still === null && t >= nextCard) { readCard(); nextCard = t + CARD_EVERY * (0.7 + Math.random() * 0.6); feedPrintout(); }
    machines.step(still === null ? dt : 0.016, t);
    if (still === null) tour.tick(t, dt); else tour.tick(Number(q.get('tour') ?? 0), 0);
    meter.begin();
    engine.stage.frame({ ...engine.values(t), ...roomValues(room), ...machines.values(), CLOCK: t });
    meter.end(now);
    if (now - shown > 500) {
      shown = now;
      const r = meter.read(), [ms, gpuTime, tris, which] = describe(r, engine.counts);
      box.innerHTML = `<b>${ms}</b><br>${gpuTime} · ${tris} · drawn at ${Math.round(engine.stage.scale * 100)}%<br><span class="${r.software ? 'soft' : ''}">${which}</span>`;
      // A GPU that can't keep up draws fewer pixels: down to half, a step at a time.
      if (!q.has('size') && !q.has('scale')) {
        slow = r.frame > 40 ? slow + 1 : r.frame < 22 ? slow - 1 : 0;
        if (slow > 4 && engine.stage.scale > 0.5) { engine.stage.scale = Math.max(0.5, engine.stage.scale - 0.125); slow = 0; }
        if (slow < -8 && engine.stage.scale < 1) { engine.stage.scale = Math.min(1, engine.stage.scale + 0.125); slow = 0; }
      }
    }
    requestAnimationFrame(frame);
  }
  if (q.get('scale')) engine.stage.scale = Number(q.get('scale'));
  if (still !== null) { for (let i = 0; i < Math.round(still / CARD_EVERY); i++) machines.card(job.next(), job.cardBytes); for (let i = 0; i < 90; i++) machines.step(1 / 30, still); }
  if (q.get('at')) tour.go(Number(q.get('at')), true);
  window.nightShift.go = (i, jump = true) => { tour.go(i, jump); mark(); };
  // A frame drawn now and read back at once: cob3d draws straight on the canvas, so a picture can only be read
  // in the same task as the frame that drew it.
  window.nightShift.snapshot = (name = 'SCREEN') => {
    const t = last ?? 0;
    if (still === null) tour.tick(t, 0);
    engine.stage.frame({ ...engine.values(t), ...roomValues(room), ...machines.values(), CLOCK: t });
    return engine.stage.read(name);
  };
  feedPrintout();
  // ?manual: the page draws only when told, at the time it is told, for recording a film of it.
  if (q.has('manual')) {
    let clock = 0;
    window.nightShift.drawAt = (t, dt = 1 / 30) => {
      while (t >= nextCard) { machines.card(job.next(), job.cardBytes); nextCard += CARD_EVERY; }
      machines.step(dt, t); tour.tick(t, dt); clock = t;
      engine.stage.frame({ ...engine.values(t), ...roomValues(room), ...machines.values(), CLOCK: t });
      engine.gl.readPixels(0, 0, 1, 1, engine.gl.RGBA, engine.gl.UNSIGNED_BYTE, new Uint8Array(4));
      return clock;
    };
  } else requestAnimationFrame(frame);
  if (still === null && !q.has('manual')) setTimeout(() => document.body.classList.add('quiet'), innerWidth < 860 ? 7000 : 14000);

  // ---- looking round, and the places to stand
  const drag = new Map();
  canvas.addEventListener('pointerdown', e => { canvas.setPointerCapture(e.pointerId); drag.set(e.pointerId, [e.clientX, e.clientY]); });
  canvas.addEventListener('pointermove', e => {
    if (!drag.has(e.pointerId)) return;
    const [x, y] = drag.get(e.pointerId); drag.set(e.pointerId, [e.clientX, e.clientY]);
    tour.hold(-(e.clientX - x) * 0.25, (e.clientY - y) * 0.2);
  });
  for (const n of ['pointerup', 'pointercancel']) canvas.addEventListener(n, e => drag.delete(e.pointerId));
  canvas.style.touchAction = 'none';
  const nav = $('places');
  const drawPlaces = () => {
    nav.replaceChildren(...places.map((p, i) => Object.assign(document.createElement('button'), { type: 'button', textContent: p.name, onclick: () => { tour.go(i); mark(); } })));
    mark();
  };
  const mark = () => [...nav.children].forEach((b, i) => b.setAttribute('aria-pressed', String(i === tour.at)));
  drawPlaces(); setInterval(mark, 1000);
  $('pause').addEventListener('click', e => { paused = !paused; e.currentTarget.textContent = paused ? 'Run the job' : 'Pause the job'; e.currentTarget.setAttribute('aria-pressed', String(paused)); });

  // ---- the printout, as text, for anyone who would rather read it here
  function feedPrintout() {
    const p = $('printout'), atEnd = p.scrollTop + p.clientHeight >= p.scrollHeight - 4;
    p.textContent = machines.log.map(l => l.trimEnd()).join('\n');
    if (atEnd) p.scrollTop = p.scrollHeight;
    $('console').textContent = machines.consoleLines.filter(l => l.trim()).join('\n');
    $('night').textContent = `Night ${job.night}, card ${job.total - job.left} of ${job.total}`;
  }

  // ---- the COBOL, live
  createEditor($('editor'), {
    sources, original,
    files: [['NIGHTLY.cob', 'programs', 'NIGHTLY', 'The job the machines are running. Change the interest rate, the fee, what it prints.'],
      ['ROOM.cpy', 'books', 'ROOM', 'The floor plan. Move a machine, add a row of tape drives.'],
      ['BUILD.cob', 'programs', 'BUILD', 'Lays the room out from the plan, a box at a time.'],
      ['PANEL.cob', 'programs', 'PANEL', 'The processor\'s lamps.'], ['TAPE.cob', 'programs', 'TAPE', 'The tape drives\' reels.'],
      ['PAPER.cob', 'programs', 'PAPER', 'The printer\'s paper.'], ['SCREEN.cob', 'programs', 'SCREEN', 'The console\'s green screen.'],
      ['SHELL.cob', 'programs', 'SHELL', 'The walls, the ceiling, the city outside.'], ['FLOOR.cob', 'programs', 'FLOOR', 'The raised floor.'], ['DUST.cob', 'programs', 'DUST', 'The dust in the light: three thousand motes, each worked out from its number.'],
      ['STEEL.cob', 'programs', 'STEEL', 'Painted steel.'], ['AIR.cpy', 'books', 'AIR', 'The light: how many ceiling tubes are on, the exposure.'],
      ['ROOMLIGHT.cpy', 'books', 'ROOMLIGHT', 'The lighting paragraphs every material PERFORMs.'], ['FINISH.cob', 'programs', 'FINISH', 'The film: glow, grain, the lens.']],
    run(file, kind, name, text) {
      const was = sources[kind][name];
      sources[kind][name] = text;
      try {
        if (name === 'NIGHTLY') { job = createJob(text); machines.say('NS000I NIGHTLY RECOMPILED, RESTARTING'); return 'NIGHTLY compiled. The job starts again from the first card of night 1.'; }
        if (name === 'ROOM' || name === 'BUILD') {
          const next = setUp(engine, sources);
          engine.build(passes(sources, next));
          room = next; machines = createMachines(room); places = stations(room); tour = walk(engine, places); drawPlaces(); warm();
          return `BUILD laid the room out again: ${room.boxes.length} boxes, ${room.model.triangleCount.toLocaleString('en')} triangles.`;
        }
        const r = engine.build(passes(sources, room));
        return `Compiled for your GPU: ${r.compiled} program${r.compiled === 1 ? '' : 's'} changed.`;
      } catch (e) {
        sources[kind][name] = was;
        if (name === 'ROOM' || name === 'BUILD') { setUp(engine, sources); engine.build(passes(sources, room)); }
        throw Object.assign(e, { line: e.line ?? 0, file: e.file || file });
      }
    },
  });
  dials(engine);
}

// ---- dials: every VALUE with an 88 range, turned on the GPU without compiling anything
function dials(engine) {
  const box = $('dials'), seen = new Set();
  for (const d of engine.dials) {
    if (seen.has(d.name) || d.min === undefined || d.max === undefined) continue;
    seen.add(d.name);
    const label = document.createElement('label'), step = (d.max - d.min) / 200;
    label.innerHTML = `<span title="${d.name} in ${d.file}">${d.name}</span><input type="range" min="${d.min}" max="${d.max}" step="${step}" value="${d.value}"><output>${(+d.value).toFixed(2)}</output>`;
    const [input, out] = [label.querySelector('input'), label.querySelector('output')];
    input.addEventListener('input', () => { engine.stage.turn(d.name, +input.value); out.textContent = (+input.value).toFixed(2); });
    box.append(label);
  }
}

// ---- no WebGL 2: a picture of the room, and the job still running, on the CPU, as text
function flat(sources, job) {
  document.body.classList.add('flat');
  say('This browser has no WebGL 2, so there is no GPU here for the materials to run on. Here is the room as CI saw it, and the job is still running: it is COBOL on your CPU.', true);
  const printed = [], told = [];
  const tick = () => {
    const r = job.next();
    printed.push(...r.printed.map(l => l.trimEnd())); if (r.told) told.push(r.told);
    $('printout').textContent = printed.slice(-40).join('\n'); $('console').textContent = told.slice(-12).join('\n');
    $('night').textContent = `Night ${job.night}, card ${job.total - job.left} of ${job.total}`;
  };
  for (let i = 0; i < 20; i++) tick();
  setInterval(tick, 500);
  $('desk').hidden = false;
  window.nightShift = { flat: true, job };
}

start().catch(e => {
  console.error(e);
  // A program the GPU refused has no line to point at: say which file, and the GPU's own reason.
  const text = e.message.replace(/^(\S+\.(?:cob|cpy)):0: /, '$1: ');
  say(text, true); window.nightShiftError = text;
});
