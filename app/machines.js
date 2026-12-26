// The machines, following the job. Each card NIGHTLY reads moves a tape, lights
// lamps, seeks a disk and maybe prints a line; this file keeps those motions going
// smoothly between cards and hands them to the GPU as the tables in MACHINES.cpy.

import { ebcdic } from './job.js';

const LAMP_ROWS = 8, LAMP_COLS = 512, PRINT_ROWS = 20, CONSOLE_ROWS = 16;

export function createMachines(room) {
  const tapes = room.counts[0] || 1, frames = room.counts[1] || 1, disks = room.counts[2] || 1;
  const reels = new Float32Array(64 * 4), lamps = new Float32Array(LAMP_ROWS * LAMP_COLS), want = new Float32Array(LAMP_ROWS * LAMP_COLS);
  const diskTable = new Float32Array(64 * 3);
  const spin = new Float32Array(64 * 2), loop = new Float32Array(64), loopSpeed = new Float32Array(64), arm = new Float32Array(64).fill(0.5), armTo = new Float32Array(64).fill(0.5);
  const busyUntil = new Float32Array(64);
  const state = { busy: 0, alarm: 0, alarmUntil: 0, feed: 0, lines: 0, reader: 0, readerUntil: 0 };
  const printed = Array(PRINT_ROWS).fill(''), consoleLines = Array(CONSOLE_ROWS).fill('');
  // The job reads from the first drive and writes to the second; the others are mounted, some rewinding.
  for (let d = 0; d < 64; d++) { reels[d * 4 + 2] = 0.25 + 0.6 * ((Math.sin(d * 12.9898) * 43758.5) % 1 + 1) % 1; }
  reels[2] = 0.92; reels[6] = 0.1;
  let clock = 0, read = 0, night = 0;

  function say(line) { consoleLines.shift(); consoleLines.push(line.slice(0, 40)); }
  const log = [];
  function print(line) { printed.pop(); printed.unshift(line); state.lines++; state.feed = Math.min(state.feed + 1, 3); log.push(line); if (log.length > 300) log.shift(); }

  /** What came of a card: the tape moves on, the lamps show it, the disk seeks, the printer prints. */
  function card(result, cardBytes) {
    read++;
    spin[0 * 2] += 1; spin[1 * 2 + 1] += 1;                // a burst on both drives' reels
    reels[2] = Math.max(0.05, reels[2] - 0.0045); reels[6] = Math.min(0.95, reels[6] + 0.0045);
    loopSpeed[0] = 2.5; loopSpeed[1] = -2.5;
    state.reader = 1; state.readerUntil = clock + 0.18;
    if (result.account) { const d = (result.account - 1) % disks; armTo[d] = 0.1 + (result.account % 7) / 8; busyUntil[d] = clock + 0.35; }
    for (const line of result.printed) print(line);
    if (result.told) say(result.told);
    if (result.rc >= 4 && result.told && /W |E /.test(result.told)) { state.alarmUntil = clock + 2.5; }
    if (result.ends) night++;
    // The lamps: the card in core, in EBCDIC, five rows of it across every frame.
    const across = frames * 16;
    want.fill(0);
    for (let bit = 0; bit < 5 * across; bit++) {
      const byte = Math.floor(bit / 8), on = byte < 80 ? (ebcdic(String.fromCharCode(cardBytes[byte])) >> (7 - bit % 8)) & 1 : 0;
      want[Math.floor(bit / across) * LAMP_COLS + bit % across] = on;
    }
    // Row 6: how many cards it has read, in binary. Row 7: the account, in packed decimal.
    for (let c = 0; c < Math.min(across, 24); c++) want[5 * LAMP_COLS + across - 1 - c] = (read >> c) & 1;
    const bcd = String(result.account).padStart(4, '0');
    for (let k = 0; k < 4; k++) for (let b = 0; b < 4; b++) want[6 * LAMP_COLS + k * 4 + b] = (Number(bcd[k]) >> (3 - b)) & 1;
  }

  /** Move everything on by `dt` seconds. */
  function step(dt, t) {
    clock = t;
    state.busy += ((state.readerUntil > t - 0.6 ? 1 : 0.15) - state.busy) * Math.min(1, dt * 6);
    state.reader = t < state.readerUntil ? 1 : 0;
    state.alarm = t < state.alarmUntil ? (Math.sin(t * 9) > 0 ? 1 : 0.15) : 0;
    state.feed = Math.max(0, state.feed - dt * 7 * Math.max(1, state.feed));
    // Reels: a drive's reels run while it has tape to move, and the loop in each column takes up the difference.
    for (let d = 0; d < Math.min(64, tapes); d++) {
      const own = d < 2;
      if (own) {
        const burst = Math.min(1, spin[d * 2] + spin[d * 2 + 1]);
        const w = burst * 9;
        reels[d * 4] += (d === 0 ? w : -w) * dt * 0.8;           // the supply reel turns anticlockwise as it lets tape out
        reels[d * 4 + 1] += (d === 0 ? w : -w) * dt * 0.8;
        spin[d * 2] = Math.max(0, spin[d * 2] - dt * 3); spin[d * 2 + 1] = Math.max(0, spin[d * 2 + 1] - dt * 3);
      } else if (Math.sin(d * 3.7 + t * 0.05) > 0.92) {         // now and then, another drive rewinds
        reels[d * 4] -= dt * 14; reels[d * 4 + 1] -= dt * 14;
        reels[d * 4 + 2] = Math.min(0.97, reels[d * 4 + 2] + dt * 0.01);
        loopSpeed[d] = Math.sin(t * 3 + d);
      }
      loop[d] += loopSpeed[d] * dt; loopSpeed[d] *= Math.exp(-dt * 3); loop[d] *= Math.exp(-dt * 1.5);
      loop[d] = Math.max(-1, Math.min(1, loop[d]));
      reels[d * 4 + 3] = loop[d];
    }
    for (let d = 0; d < Math.min(64, disks); d++) {
      arm[d] += (armTo[d] - arm[d]) * Math.min(1, dt * 14);
      diskTable[d * 3] = arm[d]; diskTable[d * 3 + 1] = t < busyUntil[d] ? 1 : 0; diskTable[d * 3 + 2] += dt * 40;
    }
    // A lamp is a filament: it lights in a few hundredths of a second and fades in a tenth.
    const up = 1 - Math.exp(-dt / 0.025), down = 1 - Math.exp(-dt / 0.09);
    for (let i = 0; i < lamps.length; i++) lamps[i] += (want[i] - lamps[i]) * (want[i] > lamps[i] ? up : down);
    // Row 8: the system's own lamps: RUN, WAIT, and a slow scan of the channel.
    const across = frames * 16;
    for (let c = 0; c < across; c++) lamps[7 * LAMP_COLS + c] = c === 0 ? 1 : c === 1 ? state.busy < 0.5 ? 1 : 0.1 : c === 2 + Math.floor(t * 6) % Math.max(1, across - 2) ? 1 : lamps[7 * LAMP_COLS + c] * 0.9;
  }

  return {
    card, step, say, get night() { return night; }, get read() { return read; }, printed, log, consoleLines, state,
    /** The values for the GPU, by COBOL name. */
    values() {
      return {
        REELS: reels, LAMPS: lamps, DISKS: diskTable,
        'JOB-BUSY': state.busy, ALARM: state.alarm, 'PAPER-FEED': state.feed, 'PAPER-LINES': state.lines, 'READER-BUSY': state.reader,
        'PRINT-ROW': printed.slice(), 'CONSOLE-ROW': consoleLines.slice(),
      };
    },
  };
}
