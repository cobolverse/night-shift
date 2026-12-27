// The room's sound, made on the spot with Web Audio: no recordings. The air
// conditioning and the fans hum all night; a tape drive whirs when the job reads a
// card; the printer's hammers chatter when it prints a line. Off until asked for,
// as a browser wants.

export function createSound() {
  const ac = new (globalThis.AudioContext ?? globalThis.webkitAudioContext)();
  const out = ac.createGain(); out.gain.value = 0; out.connect(ac.destination);
  const noise = ac.createBuffer(1, ac.sampleRate * 2, ac.sampleRate), d = noise.getChannelData(0);
  let b = 0; for (let i = 0; i < d.length; i++) { b = (b + 0.02 * (Math.random() * 2 - 1)) / 1.02; d[i] = b * 3.5; }
  const white = ac.createBuffer(1, ac.sampleRate, ac.sampleRate), w = white.getChannelData(0);
  for (let i = 0; i < w.length; i++) w[i] = Math.random() * 2 - 1;
  const loop = (buffer, rate = 1) => { const s = ac.createBufferSource(); s.buffer = buffer; s.loop = true; s.playbackRate.value = rate; s.start(); return s; };

  // The hum: low rumble of the air handlers, and the mains in the transformers.
  const air = ac.createBiquadFilter(); air.type = 'lowpass'; air.frequency.value = 380;
  const airGain = ac.createGain(); airGain.gain.value = 0.32;
  loop(noise).connect(air).connect(airGain).connect(out);
  for (const [f, g] of [[60, 0.035], [120, 0.02], [180, 0.008]]) {
    const o = ac.createOscillator(), og = ac.createGain(); o.frequency.value = f; og.gain.value = g; o.connect(og).connect(out); o.start();
  }
  // The tape: a whir that rises when the reels turn.
  const tape = ac.createBiquadFilter(); tape.type = 'bandpass'; tape.frequency.value = 900; tape.Q.value = 3;
  const tapeGain = ac.createGain(); tapeGain.gain.value = 0;
  loop(white).connect(tape).connect(tapeGain).connect(out);

  return {
    get on() { return out.gain.value > 0; },
    async toggle() {
      if (ac.state !== 'running') await ac.resume();
      const on = out.gain.value === 0;
      out.gain.setTargetAtTime(on ? 0.5 : 0, ac.currentTime, 0.2);
      return on;
    },
    /** A card was read: the reels spin up and stop. */
    read() {
      const t = ac.currentTime;
      tapeGain.gain.cancelScheduledValues(t); tapeGain.gain.setTargetAtTime(0.05, t, 0.02); tapeGain.gain.setTargetAtTime(0, t + 0.16, 0.06);
      tape.frequency.setValueAtTime(600, t); tape.frequency.linearRampToValueAtTime(1500, t + 0.12);
    },
    /** A line was printed: a burst of hammers across the line, and the paper moving up. */
    print(line) {
      const t = ac.currentTime, marks = line.replace(/\s+$/, '').length;
      for (let k = 0; k < Math.min(24, 4 + marks / 4); k++) {
        const s = ac.createBufferSource(), f = ac.createBiquadFilter(), g = ac.createGain(), at = t + k * 0.008 + Math.random() * 0.004;
        s.buffer = white; f.type = 'bandpass'; f.frequency.value = 2200 + Math.random() * 1800; f.Q.value = 6;
        g.gain.setValueAtTime(0.0001, at); g.gain.exponentialRampToValueAtTime(0.25, at + 0.002); g.gain.exponentialRampToValueAtTime(0.0001, at + 0.03);
        s.connect(f).connect(g).connect(out); s.start(at, Math.random() * 0.5, 0.04);
      }
      const s = ac.createBufferSource(), f = ac.createBiquadFilter(), g = ac.createGain(), at = t + 0.22;
      s.buffer = noise; f.type = 'lowpass'; f.frequency.value = 700;
      g.gain.setValueAtTime(0.0001, at); g.gain.exponentialRampToValueAtTime(0.3, at + 0.01); g.gain.exponentialRampToValueAtTime(0.0001, at + 0.09);
      s.connect(f).connect(g).connect(out); s.start(at, 0, 0.12);
    },
  };
}
