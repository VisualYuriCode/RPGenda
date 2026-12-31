// node gen.mjs <outDir>
// Writes the sound effects of the app as small WAV files (22.05 kHz, 16-bit, mono).
// They are synthesised here, chiptune style, so there is nothing to license:
// square and triangle voices, a short envelope and a gentle low-pass.
import fs from 'node:fs';
import path from 'node:path';

const RATE = 22050;
const NOTE = { C: 0, 'C#': 1, D: 2, 'D#': 3, E: 4, F: 5, 'F#': 6, G: 7, 'G#': 8, A: 9, 'A#': 10, B: 11 };
/** 'A4' -> 440 */
const hz = name => {
  const m = /^([A-G]#?)(\d)$/.exec(name);
  return 440 * 2 ** ((NOTE[m[1]] - 9 + (Number(m[2]) - 4) * 12) / 12);
};

const WAVES = {
  square: (p, duty = 0.5) => (p % 1 < duty ? 1 : -1),
  triangle: p => 1 - 4 * Math.abs((p % 1) - 0.5),
  noise: () => Math.random() * 2 - 1,
};

/**
 * One voice: `from` Hz gliding to `to` Hz over `ms`, starting at `at` ms.
 * The envelope is a 4 ms attack and an exponential decay to `tail` of the volume.
 */
function voice(buf, { at = 0, ms, from, to = from, vol = 0.3, wave = 'square', duty = 0.5, tail = 0.05 }) {
  const start = Math.round((at / 1000) * RATE), n = Math.round((ms / 1000) * RATE);
  let phase = 0;
  for (let i = 0; i < n && start + i < buf.length; i++) {
    const t = i / n, f = from * (to / from) ** t;
    phase += f / RATE;
    const env = Math.min(1, i / (0.004 * RATE)) * tail ** t * Math.min(1, (n - i) / (0.003 * RATE));
    buf[start + i] += WAVES[wave](phase, duty) * vol * env;
  }
}

/** A run of notes, `step` ms apart, each ringing for `ms`. */
function notes(buf, names, { at = 0, step, ms = step, ...rest }) {
  names.forEach((name, i) => voice(buf, { at: at + i * step, ms, from: hz(name), ...rest }));
}

const sounds = {
  // Any button: one short blip.
  tap: [70, b => voice(b, { ms: 55, from: 620, to: 540, vol: 0.26, duty: 0.25 })],
  // The blue button, saving, accepting: two notes going up.
  confirm: [190, b => notes(b, ['E5', 'A5'], { step: 65, ms: 110, vol: 0.24, duty: 0.25 })],
  // The red x, going back: two notes going down.
  cancel: [190, b => notes(b, ['A4', 'E4'], { step: 65, ms: 110, vol: 0.24, duty: 0.25 })],
  // Changing tab, picking a chip: a soft tick.
  tab: [60, b => voice(b, { ms: 45, from: 880, to: 700, vol: 0.3, wave: 'triangle' })],
  // A set marked as done: the coin.
  set: [330, b => {
    voice(b, { ms: 70, from: hz('B5'), vol: 0.22 });
    voice(b, { at: 70, ms: 250, from: hz('E6'), vol: 0.22, tail: 0.02 });
  }],
  // A set unmarked.
  unset: [120, b => voice(b, { ms: 100, from: 520, to: 300, vol: 0.2, wave: 'triangle' })],
  // Starting a quest, signing in: a quick climb.
  start: [420, b => {
    notes(b, ['G4', 'C5', 'E5', 'G5'], { step: 60, ms: 90, vol: 0.22, duty: 0.25 });
    voice(b, { at: 240, ms: 170, from: hz('C6'), vol: 0.22, tail: 0.03 });
  }],
  // A quest completed: the fanfare, melody over a bass.
  victory: [1250, b => {
    notes(b, ['C5', 'C5', 'C5', 'E5', 'G5'], { step: 95, ms: 85, vol: 0.2, duty: 0.25 });
    notes(b, ['C6'], { at: 475, step: 1, ms: 700, vol: 0.2, duty: 0.25, tail: 0.04 });
    notes(b, ['E5', 'G5'], { at: 475, step: 0, ms: 700, vol: 0.1, duty: 0.5, tail: 0.04 });
    notes(b, ['C3', 'C3', 'C3', 'C3', 'G3'], { step: 95, ms: 85, vol: 0.22, wave: 'triangle' });
    notes(b, ['C3'], { at: 475, step: 1, ms: 700, vol: 0.24, wave: 'triangle', tail: 0.05 });
  }],
  // Something refused: a low double buzz.
  error: [260, b => {
    voice(b, { ms: 95, from: 165, vol: 0.26, tail: 0.5 });
    voice(b, { at: 130, ms: 110, from: 131, vol: 0.26, tail: 0.5 });
  }],
  // The hero hops: a jump sweep.
  hop: [170, b => voice(b, { ms: 150, from: 330, to: 880, vol: 0.2, duty: 0.25, tail: 0.2 })],
};

function wav(samples) {
  // A one-pole low-pass takes the edge off the square waves on phone speakers.
  let last = 0;
  const pcm = Buffer.alloc(samples.length * 2);
  for (let i = 0; i < samples.length; i++) {
    last += 0.55 * (samples[i] - last);
    pcm.writeInt16LE(Math.round(Math.max(-1, Math.min(1, last)) * 32767), i * 2);
  }
  const head = Buffer.alloc(44);
  head.write('RIFF', 0); head.writeUInt32LE(36 + pcm.length, 4); head.write('WAVEfmt ', 8);
  head.writeUInt32LE(16, 16); head.writeUInt16LE(1, 20); head.writeUInt16LE(1, 22);
  head.writeUInt32LE(RATE, 24); head.writeUInt32LE(RATE * 2, 28); head.writeUInt16LE(2, 32);
  head.writeUInt16LE(16, 34); head.write('data', 36); head.writeUInt32LE(pcm.length, 40);
  return Buffer.concat([head, pcm]);
}

const out = process.argv[2];
if (!out) throw new Error('usage: node gen.mjs <outDir>');
fs.mkdirSync(out, { recursive: true });
// The noise is the only random part; a fixed sequence keeps the files identical run to run.
let seed = 12345;
Math.random = () => ((seed = (Math.imul(seed, 1103515245) + 12345) >>> 0) / 4294967296);
for (const [name, [ms, build]] of Object.entries(sounds)) {
  const samples = new Float64Array(Math.round((ms / 1000) * RATE));
  build(samples);
  const peak = samples.reduce((m, v) => Math.max(m, Math.abs(v)), 0);
  const file = wav(samples);
  fs.writeFileSync(path.join(out, `${name}.wav`), file);
  console.log(`${name}.wav  ${ms} ms  ${file.length} bytes  peak ${peak.toFixed(2)}`);
}
