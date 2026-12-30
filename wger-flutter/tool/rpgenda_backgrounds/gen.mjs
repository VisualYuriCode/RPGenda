// node gen.mjs <outDir> [screenshotsDir]
// Writes <name>.png (144x320, for the app), preview/<name>.png (4x) and, when the
// screenshots are given, mock/<name>.png: the real screen with the background behind it.
import fs from 'node:fs';
import path from 'node:path';
import { W, H, encodePNG, decodePNG, upscale } from './lib.mjs';
import { scenes } from './scenes.mjs';

const [out, shots] = process.argv.slice(2);
const FILES = { splash: 'splash', home: 'home', quests: 'quests', workout: 'workout', questEditor: 'quest_editor',
  exerciseEditor: 'exercise_editor', catalogue: 'catalogue', history: 'history', settings: 'settings' };
const SHOTS = { splash: '01-splash', home: '02-home-empty', quests: '03-quests', workout: '05-active',
  questEditor: '06-create-quest', exerciseEditor: '07-create-exercise', catalogue: '08-catalogue' };
const SOLID = { exerciseEditor: [[24, 477, 133, 522], [146, 477, 255, 522], [268, 477, 377, 522]] };
for (const d of ['', 'preview', 'mock']) fs.mkdirSync(path.join(out, d), { recursive: true });

/** Puts `bg` behind a screenshot: the app's flat #171717 becomes see-through where it is
 * the page itself (reached from the border, or a small island such as the hole of a letter). */
function mock(shot, bg, solid = []) {
  const { w, h, rgb } = shot, isBg = new Uint8Array(w * h), label = new Int32Array(w * h);
  for (let i = 0; i < w * h; i++) {
    isBg[i] = Math.abs(rgb[i * 3] - 23) <= 3 && Math.abs(rgb[i * 3 + 1] - 23) <= 3 && Math.abs(rgb[i * 3 + 2] - 23) <= 3 ? 1 : 0;
  }
  const keyed = new Uint8Array(w * h);
  let next = 0;
  for (let start = 0; start < w * h; start++) {
    if (!isBg[start] || label[start]) continue;
    const id = ++next, stack = [start], cells = [];
    let border = false;
    label[start] = id;
    while (stack.length) {
      const i = stack.pop(), x = i % w, y = (i / w) | 0;
      cells.push(i);
      if (x === 0 || y === 0 || x === w - 1 || y === h - 1) border = true;
      for (const j of [x > 0 ? i - 1 : -1, x < w - 1 ? i + 1 : -1, y > 0 ? i - w : -1, y < h - 1 ? i + w : -1]) {
        if (j >= 0 && isBg[j] && !label[j]) { label[j] = id; stack.push(j); }
      }
    }
    if (border || cells.length < 150) for (const i of cells) keyed[i] = 1;
  }
  // filled fields whose outline has a gap for the label stay opaque, as in the app
  for (const [x0, y0, x1, y1] of solid) for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) keyed[y * w + x] = 0;
  const k = Math.max(w / W, h / H), ox = (W * k - w) / 2, oy = (H * k - h) / 2, res = Buffer.from(rgb);
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
    const i = y * w + x;
    if (!keyed[i]) continue;
    const s = (Math.min(H - 1, Math.floor((y + oy) / k)) * W + Math.min(W - 1, Math.floor((x + ox) / k))) * 3;
    res[i * 3] = bg[s]; res[i * 3 + 1] = bg[s + 1]; res[i * 3 + 2] = bg[s + 2];
  }
  return encodePNG(w, h, res);
}

const only = process.env.ONLY?.split(',');
for (const [name, build] of Object.entries(scenes)) {
  if (only && !only.includes(name)) continue;
  const rgb = build().render();
  fs.writeFileSync(path.join(out, `${FILES[name]}.png`), encodePNG(W, H, rgb));
  fs.writeFileSync(path.join(out, 'preview', `${FILES[name]}.png`), encodePNG(W * 4, H * 4, upscale(W, H, rgb, 4)));
  if (shots && SHOTS[name]) {
    const shot = decodePNG(fs.readFileSync(path.join(shots, `${SHOTS[name]}.png`)));
    fs.writeFileSync(path.join(out, 'mock', `${FILES[name]}.png`), mock(shot, rgb, SOLID[name]));
  }
  console.log(name, 'ok');
}
