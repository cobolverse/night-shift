// The walk through the room: a few places to stand, chosen from where BUILD put
// the machines, and a slow walk between them. Dragging looks round; the walk
// carries on a few seconds after you let go.

const ease = t => t * t * (3 - 2 * t);

/** Places to stand: what to look at, from which way, and how far back. Yaw 0 looks north, 90 west. */
export function stations(room) {
  const of = kind => room.boxes.filter(b => b.kind === kind && b.y < 0.01);
  const mid = list => list.length ? list.reduce((a, b) => a + b.x, 0) / list.length : room.width / 2;
  const tapes = of(1), cpu = of(2), printers = of(4), desks = of(5);
  const first = tapes.filter(b => b.facing === 1), north = tapes.filter(b => b.facing === 2);
  const aisle = first.length && north.length ? (Math.max(...first.map(b => b.z)) + Math.min(...north.map(b => b.z))) / 2 : room.depth * 0.2;
  const cpuZ = cpu.length ? cpu[0].z + (cpu[0].facing === 2 ? -1 : 1) * 0.95 : room.depth / 2;
  const desk = desks[0], printer = printers[0];
  return [
    { name: 'Tape drives', at: [Math.min(...(first.length ? first : [{ x: 1 }]).map(b => b.x)) + 0.6, 1.25, aisle], yaw: -100, pitch: 3, distance: 0.6, walk: [mid(first) + 1.2, 1.25, aisle] },
    { name: 'The processor', at: [mid(cpu), 1.25, cpuZ], yaw: cpu[0]?.facing === 2 ? 185 : -8, pitch: 7, distance: 2.3 },
    { name: 'The printer', at: printer ? [printer.x - 0.4, 1.25, printer.z + (printer.facing === 2 ? -0.5 : 0.5)] : [room.width - 3, 1.2, room.depth / 2], yaw: printer?.facing === 2 ? 160 : 20, pitch: 10, distance: 1.6 },
    { name: 'The console', at: desk ? [desk.x + 0.45, 1.0, desk.z + (desk.facing === 2 ? -0.2 : 0.2)] : [room.width / 3, 1, room.depth - 2], yaw: desk?.facing === 2 ? 168 : 12, pitch: 14, distance: 1.3 },
    { name: 'The windows', at: [room.width * 0.55, 1.5, room.depth - 1.0], yaw: 165, pitch: -2, distance: 1.6 },
    { name: 'The tape library', at: [1.0, 1.25, room.depth * 0.45], yaw: 80, pitch: 2, distance: 1.4 },
  ];
}

/** Walk `engine`'s camera through `list`: `seconds` at each, `move` between. Returns { tick, go, hold }. */
export function walk(engine, list, { seconds = 16, move = 6 } = {}) {
  let now = 0, from = 0, to = 0, started = null, held = -Infinity, look = [...list[0].at], offset = { yaw: 0, pitch: 0 }, snap = true;
  const L = engine.L, place = (s, t) => s.walk ? s.at.map((v, i) => v + (s.walk[i] - v) * t) : s.at;
  /** Walk to place i; `jump` goes there at once. */
  function go(i, at = now, jump = false) {
    from = jump ? (i + list.length) % list.length : to; to = (i + list.length) % list.length; started = jump ? at - move : at; offset = { yaw: 0, pitch: 0 }; snap = snap || jump;
  }
  function tick(t, dt) {
    now = t;
    // The tour starts at the first frame drawn, however long the page took to get there.
    if (started === null) started = t - move;
    const s = list[to], prev = list[from], k = ease(Math.min(1, (t - started) / move)), jump = snap; snap = false;
    const stay = Math.max(0, (t - started - move) / seconds);
    const target = place(s, Math.min(1, stay)), source = place(prev, 1);
    look = source.map((v, i) => v + (target[i] - v) * k);
    // Between places the camera turns as it goes, the short way round, and rises over the machines
    // looking down, so that it never passes through a cabinet.
    const turn = ((s.yaw - prev.yaw) % 360 + 540) % 360 - 180, over = Math.sin(Math.PI * k) * (from === to ? 0 : 1);
    const yaw = prev.yaw + turn * k, pitch = prev.pitch + (s.pitch - prev.pitch) * k + over * 10;
    const distance = prev.distance + (s.distance - prev.distance) * k + over * 0.5;
    look[1] += over * 0.9;
    engine.camera({ lookAt: look, yaw: yaw + offset.yaw + Math.sin(t * 0.13) * 5, pitch: pitch + offset.pitch + Math.sin(t * 0.21) * 0.8, distance, now: jump });
    if (t - held > 8 && t - started > move + seconds) go(to + 1, t);
  }
  /** The person is looking round: drag offsets, and the walk waits. */
  function hold(dYaw = 0, dPitch = 0) { held = now; offset.yaw += dYaw; offset.pitch = Math.max(-25, Math.min(40, offset.pitch + dPitch)); }
  L.CAMERA_EASE = 2.2; L.CAMERA_DRIFT = 0;
  return { tick, go: (i, jump = false) => go(i, now, jump), hold, get at() { return to; } };
}
