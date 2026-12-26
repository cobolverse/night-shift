// The nightly job: NIGHTLY.cob, compiled by cobgl for the CPU, fed tonight's tape
// a card at a time, as a READ would. This file makes the tape and reads what the
// program hands back; the posting, the money and the words are all the COBOL's.

import { compile } from '../vendor/cob3d/vendor/cobgl/src/cobgl.js';

// Twenty-four account holders, all made up.
const NAMES = ['ABERNATHY, ROSE', 'BLOOMQUIST, EDGAR', 'CASTELLANO, MARIA', 'DUNWOODY, PAUL', 'ESTERHAZY, IDA', 'FAIRWEATHER, JON',
  'GALLOWAY, NELL', 'HOLLOWAY, OTIS', 'IVERSON, KAY', 'JUNIPER, AMOS', 'KETTLEWELL, BEA', 'LINDQVIST, OLAF',
  'MARCHETTI, LUCIA', 'NAKASHIMA, KEN', 'OYELARAN, FUNMI', 'PENROSE, HAZEL', 'QUILLFEATHER, M', 'RADCLIFFE, SAUL',
  'SZYMANSKI, ANNA', 'THORNBURY, WALT', 'UMBERFIELD, LEO', 'VANTERPOOL, JOY', 'WINTERBOTTOM, I', 'YARBOROUGH, DOT'];

const pad = (s, n) => String(s).padEnd(n).slice(0, n);
const digits = (v, n) => String(Math.max(0, Math.round(v))).padStart(n, '0').slice(-n);

/** A little random-number generator, so that every night is the same night everywhere. */
function luck(seed) { let s = seed >>> 0 || 1; return () => ((s = Math.imul(s ^ (s >>> 15), 2246822519) ^ Math.imul(s ^ (s >>> 13), 3266489917), s ^= s >>> 16) >>> 0) / 4294967296; }

/** Tonight's tape: a header card, the day's transactions, interest on the last night of the month, and a trailer. */
export function tape(night) {
  const r = luck(night * 7919 + 17), cards = [pad('    H', 80)];
  const n = 46 + Math.floor(r() * 20);
  for (let i = 0; i < n; i++) {
    const acct = 1 + Math.floor(r() * 24), kind = r() < 0.55 ? 'D' : 'W';
    const big = r() < 0.08, cents = Math.round((big ? 1500 + r() * 9000 : 5 + r() * 480) * 100);
    cards.push(pad(digits(acct, 4) + kind + digits(cents, 7) + pad(NAMES[acct - 1], 20), 80));
  }
  if (night % 3 === 0) for (let a = 1; a <= 24; a++) cards.push(pad(digits(a, 4) + 'I' + '0000000' + pad(NAMES[a - 1], 20), 80));
  if (r() < 0.5) cards.splice(5 + Math.floor(r() * 20), 0, pad('0031D0004200' + pad('NOBODY, NOBODY', 20), 80));
  cards.push(pad('    T', 80));
  return cards;
}

const text = (b, at, n) => String.fromCharCode(...b.subarray(at, at + n));

/** Compile NIGHTLY for the CPU. A mistake throws a CobolError with its line, and the old job keeps running. */
export function compileJob(source) {
  const made = compile(source, { target: 'js', file: 'NIGHTLY.cob' });
  const { L, RUN } = new Function(made.code)();
  if (!(L.CARD instanceof Uint8Array) || !(L.OUTPUT_AREA instanceof Uint8Array)) throw Object.assign(new Error('NIGHTLY needs 01 CARD and 01 OUTPUT-AREA in its LINKAGE SECTION, as the page hands them over.'), { line: 1 });
  return { L, RUN };
}

/** A run of the job: `next()` reads the next card and says what came of it. */
export function createJob(source) {
  const { L, RUN } = compileJob(source);
  let night = 0, cards = [], at = 0;
  return {
    get night() { return night; },
    get card() { return text(L.CARD, 0, 80); },
    get cardBytes() { return L.CARD; },
    get left() { return cards.length - at; },
    get total() { return cards.length; },
    next() {
      if (at >= cards.length) { night++; cards = tape(night); at = 0; }
      const card = cards[at++];
      for (let i = 0; i < L.CARD.length; i++) L.CARD[i] = i < card.length ? card.charCodeAt(i) : 32;
      RUN();
      const o = L.OUTPUT_AREA, printed = [];
      if (o[0] === 49) { printed.push(text(o, 1, 80)); const second = text(o, 81, 80); if (second.trim()) printed.push(second); }
      return { card, kind: card[4], account: Number(card.slice(0, 4)) || 0, printed, told: o[161] === 49 ? text(o, 162, 40).trimEnd() : null, rc: Number(text(o, 202, 4)) || 0, ends: card[4] === 'T' };
    },
  };
}

// EBCDIC, as a 1974 machine holds a card: the codes for what a card can carry.
const EBCDIC = { ' ': 0x40, '.': 0x4b, '<': 0x4c, '(': 0x4d, '+': 0x4e, '&': 0x50, '!': 0x5a, '$': 0x5b, '*': 0x5c, ')': 0x5d, ';': 0x5e,
  '-': 0x60, '/': 0x61, ',': 0x6b, '%': 0x6c, '_': 0x6d, '>': 0x6e, '?': 0x6f, ':': 0x7a, '#': 0x7b, '@': 0x7c, "'": 0x7d, '=': 0x7e, '"': 0x7f };
'ABCDEFGHI'.split('').forEach((c, i) => { EBCDIC[c] = 0xc1 + i; });
'JKLMNOPQR'.split('').forEach((c, i) => { EBCDIC[c] = 0xd1 + i; });
'STUVWXYZ'.split('').forEach((c, i) => { EBCDIC[c] = 0xe2 + i; });
'0123456789'.split('').forEach((c, i) => { EBCDIC[c] = 0xf0 + i; });
export const ebcdic = ch => EBCDIC[ch] ?? 0x40;
