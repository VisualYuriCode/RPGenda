// node preview.mjs <out.png>
// Reads lib/features/rpgenda/hero/hero_art.dart and writes a picture of every hero: one
// row as each one starts, then one row per skin, per colour of hair and per colour of
// outfit the user can pick. It lets the drawing be checked without building the app, and
// fails when a part has rows of different widths or leaves the canvas. SCALE=8 enlarges
// it; LINES=1 keeps the first row.
//
// FRAMES=1 writes the film of every hero instead, one row each: at rest, blinking,
// breathing in, both at once, and then every frame of what it does now and then. It
// paints them the way lib/features/rpgenda/hero/hero_sprite.dart does. ONLY=mago,bardo
// keeps those heroes, and WRAP=8 breaks each film into rows of eight frames.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { encodePNG, upscale } from '../rpgenda_backgrounds/lib.mjs';

const here = path.dirname(fileURLToPath(import.meta.url));
const src = fs.readFileSync(path.join(here, '../../lib/features/rpgenda/hero/hero_art.dart'), 'utf8');
const N = Number(src.match(/const rpgSpriteSize = (\d+);/)[1]);

const parts = {};
for (const m of src.matchAll(/const (_\w+) = RpgSpritePart\((\d+), (\d+), \[([\s\S]*?)\]\);/g)) {
  const rows = [...m[4].matchAll(/'([^']*)'/g)].map(r => r[1]);
  const x = Number(m[2]), y = Number(m[3]);
  if (rows.some(r => r.length !== rows[0].length)) throw new Error(`${m[1]}: rows of different widths`);
  if (x + rows[0].length > N || y + rows.length > N) throw new Error(`${m[1]}: leaves the canvas`);
  parts[m[1]] = { x, y, rows };
}

// The shapes the flourishes are made of, and the frames that place them.
const shapes = {};
for (const m of src.matchAll(/const (_\w+) = \[\s*((?:'[^']*',?\s*)+)\];/g)) {
  shapes[m[1]] = [...m[2].matchAll(/'([^']*)'/g)].map(r => r[1]);
}
const acts = {};
for (const m of src.matchAll(/const (_\w+Act) = \[([\s\S]*?)\n\];/g)) {
  acts[m[1]] = m[2].split('RpgHeroFrame(').slice(1).map((text, k) => ({
    dx: Number((text.match(/dx: (-?\d+)/) ?? [0, 0])[1]),
    parts: [...text.matchAll(/RpgSpritePart\((\d+),\s*(\d+),\s*(_\w+)\)/g)].map(p => {
      const rows = shapes[p[3]], x = Number(p[1]), y = Number(p[2]);
      if (!rows) throw new Error(`${m[1]} frame ${k}: unknown shape ${p[3]}`);
      if (rows.some(r => r.length !== rows[0].length)) throw new Error(`${p[3]}: rows of different widths`);
      if (x + rows[0].length > N || y + rows.length > N) throw new Error(`${m[1]} frame ${k}: ${p[3]} leaves the canvas`);
      return { x, y, rows };
    }),
  }));
}

const rgb24 = v => Number(v) & 0xffffff;
const ramps = [...src.match(/const rpgHeroColors = \[([\s\S]*?)\n\];/)[1].matchAll(/tones: \[([^\]]*)\]/g)]
  .map(m => m[1].split(',').map(v => rgb24(v.trim())));
const pairs = name => [...src.match(new RegExp('const ' + name + ' = \\[([\\s\\S]*?)\\n\\];'))[1]
  .matchAll(/main: (0x[0-9A-F]+), shade: (0x[0-9A-F]+)/g)].map(m => [rgb24(m[1]), rgb24(m[2])]);
const skins = pairs('rpgHeroSkins'), hairs = pairs('rpgHeroHairs');
const fixed = Object.fromEntries([...src.match(/rpgHeroFixedColors = <String, int>\{([\s\S]*?)\};/)[1]
  .matchAll(/'(\w)': (0x[0-9A-F]+)/g)].map(m => [m[1], rgb24(m[2])]));

const heroes = [...src.matchAll(/RpgHeroKind\(\s*id: '(\w+)',([\s\S]*?)\n  \),/g)].map(m => ({
  id: m[1],
  parts: m[2].match(/parts: \[([^\]]*)\]/)[1].split(',').map(s => s.trim()).filter(Boolean),
  color: Number(m[2].match(/\bcolor: (\d+)/)[1]),
  skin: Number(m[2].match(/\bskin: (\d+)/)[1]),
  hair: Number(m[2].match(/\bhair: (\d+)/)[1]),
  eye: rgb24((m[2].match(/eye: (0x[0-9A-F]+)/) ?? [0, '0xFF2A1A12'])[1]),
  glow: rgb24((m[2].match(/glow: \[(0x[0-9A-F]+)/) ?? [0, '0xFFBFF6FF'])[1]),
  act: acts[(m[2].match(/act: (_\w+)/) ?? [])[1]] ?? [],
}));
if (!heroes.length) throw new Error('no heroes found');
if (process.env.ONLY) {
  const only = process.env.ONLY.split(',');
  heroes.splice(0, heroes.length, ...heroes.filter(h => only.includes(h.id)));
}

function compose(hero, frame) {
  const grid = Array.from({ length: N }, () => Array(N).fill('.'));
  const named = hero.parts.map(name => parts[name] ?? (() => { throw new Error(`${hero.id}: unknown part ${name}`); })());
  for (const p of [...named, ...(frame?.parts ?? [])]) {
    p.rows.forEach((row, j) => [...row].forEach((ch, i) => { if (ch !== '.') grid[p.y + j][p.x + i] = ch; }));
  }
  return grid;
}

const BG = [0x28, 0x25, 0x1c], PAD = 3, CELL = N + PAD, CHIN = 20;
const K = Number(process.env.SCALE ?? 4), out = process.argv[2];
if (!out) throw new Error('usage: node preview.mjs <out.png>');
const colour = v => [v >> 16, (v >> 8) & 255, v & 255];
function palette(hero, line = {}) {
  const tones = ramps[line.color ?? hero.color];
  const skin = skins[line.skin ?? hero.skin], hair = hairs[line.hair ?? hero.hair];
  return {
    ...fixed, 1: tones[0], 2: tones[1], 3: tones[2], 4: tones[3],
    s: skin[0], d: skin[1], H: hair[0], h: hair[1], E: hero.eye, G: hero.glow,
  };
}

if (process.env.FRAMES) {
  const film = hero => [
    {}, { blink: true }, { breath: true }, { breath: true, blink: true },
    ...hero.act.map((frame, k) => ({ frame, breath: k % 4 > 1 })),
  ];
  const longest = Math.max(...heroes.map(h => film(h).length)), wrap = Number(process.env.WRAP ?? longest);
  const first = [];   // the row each film starts on
  const total = heroes.reduce((n, h) => (first.push(n), n + Math.ceil(film(h).length / wrap)), 0);
  const W = Math.min(longest, wrap) * CELL + PAD, H = total * CELL + PAD;
  const rgb = Buffer.alloc(W * H * 3);
  for (let i = 0; i < W * H; i++) rgb.set([12, 10, 16], i * 3);
  heroes.forEach((hero, h) => film(hero).forEach((pose, k) => {
    const c = k % wrap, r = first[h] + Math.floor(k / wrap);
    const grid = compose(hero, pose.frame), dx = pose.frame?.dx ?? 0;
    const pal = palette(hero);
    if (pose.blink) pal.e = pal.E = pal.d;
    const ox = PAD + c * CELL, oy = PAD + r * CELL;
    for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) rgb.set(BG, ((oy + y) * W + ox + x) * 3);
    for (let y = 0; y < N; y++) {
      // As the painter does: the head comes down a pixel with the breath, and only it shakes.
      const source = !pose.breath || y > CHIN ? y : y - 1, shift = y <= CHIN ? dx : 0;
      if (source < 0) continue;
      for (let x = 0; x < N; x++) {
        const ch = grid[source][x];
        if (ch === '.' || x + shift < 0 || x + shift >= N) continue;
        if (pal[ch] === undefined) throw new Error(`${hero.id}: no colour for '${ch}'`);
        rgb.set(colour(pal[ch]), ((oy + y) * W + ox + x + shift) * 3);
      }
    }
  }));
  fs.writeFileSync(out, encodePNG(W * K, H * K, upscale(W, H, rgb, K)));
  console.log(`${heroes.map(h => `${h.id} ${h.act.length}`).join(', ')} frames -> ${out} (${W * K}x${H * K})`);
  process.exit(0);
}

const lines = [
  {},
  ...skins.map((_, skin) => ({ skin })),
  ...hairs.map((_, hair) => ({ hair })),
  ...ramps.map((_, color) => ({ color })),
].slice(0, Number(process.env.LINES ?? 99));
const W = heroes.length * CELL + PAD, H = lines.length * CELL + PAD;
const rgb = Buffer.alloc(W * H * 3);
for (let i = 0; i < W * H; i++) rgb.set([12, 10, 16], i * 3);
heroes.forEach((hero, c) => {
  const grid = compose(hero);
  lines.forEach((line, r) => {
    const pal = palette(hero, line);
    const ox = PAD + c * CELL, oy = PAD + r * CELL;
    for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) {
      const ch = grid[y][x], v = ch === '.' ? null : pal[ch];
      if (ch !== '.' && v === undefined) throw new Error(`${hero.id}: no colour for '${ch}'`);
      rgb.set(v == null ? BG : colour(v), ((oy + y) * W + ox + x) * 3);
    }
  });
});
fs.writeFileSync(out, encodePNG(W * K, H * K, upscale(W, H, rgb, K)));
console.log(`${heroes.map(h => h.id).join(', ')} -> ${out} (${W * K}x${H * K})`);
