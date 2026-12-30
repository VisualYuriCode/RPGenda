// Textures and props shared by the scenes. Colours are "fully lit" values: the
// lighting pass in Scene.render() brings them down to the app's dark background.
import { W, H, mul, mix, ramp, bayer } from './lib.mjs';

const pick = (s, a) => a[(s.r() * a.length) | 0];
export const IRON = ['#4a4640', '#6a655c', '#2e2b27'];
export const WOOD = ['#6b4b2e', '#83603a', '#4d3520'];

// ---------- walls and floors ----------
export function bricks(s, x0, y0, x1, y1, { bw = 16, bh = 8, pal, mortar, wear = 0.1 }) {
  s.rect(x0, y0, x1 - x0 + 1, y1 - y0 + 1, mortar);
  s.withClip(x0, y0, x1, y1, () => {
    let row = 0;
    for (let y = y0; y <= y1; y += bh, row++) {
      const off = (row % 2) * (bw / 2);
      for (let x = x0 - off; x <= x1; x += bw) {
        const base = pal[(s.r() * s.r() * pal.length) | 0];
        s.rect(x, y, bw - 1, bh - 1, base);
        s.rect(x, y, bw - 1, 1, mul(base, 1.13));
        s.rect(x, y + bh - 2, bw - 1, 1, mul(base, 0.86));
        for (let k = 0; k < 3; k++) {
          if (s.r() < 0.6) s.px(x + 1 + s.r() * (bw - 3), y + 1 + s.r() * (bh - 4), mul(base, s.r() < 0.5 ? 0.84 : 1.1));
        }
        if (s.r() < wear) {
          let cx = x + 2 + ((s.r() * (bw - 5)) | 0);
          for (let cy = y; cy < y + bh - 1; cy++) {
            s.px(cx, cy, mortar);
            if (s.r() < 0.5) cx += s.r() < 0.5 ? -1 : 1;
          }
        }
        if (s.r() < wear) { s.px(x, y, mortar); s.px(x + bw - 2, y + bh - 2, mortar); }
      }
    }
  });
}

/** Large irregular stone blocks; `rivets` turns them into riveted metal plates. */
export function blocks(s, x0, y0, x1, y1, { rh = 12, wmin = 14, wmax = 26, pal, mortar, rivets = false }) {
  s.rect(x0, y0, x1 - x0 + 1, y1 - y0 + 1, mortar);
  s.withClip(x0, y0, x1, y1, () => {
    for (let y = y0; y <= y1; y += rh) {
      let x = x0 - ((s.r() * wmin) | 0);
      while (x <= x1) {
        const w = (wmin + s.r() * (wmax - wmin)) | 0, base = pal[(s.r() * s.r() * pal.length) | 0];
        s.rect(x, y, w - 1, rh - 1, base);
        s.rect(x, y, w - 1, 1, mul(base, 1.14));
        s.rect(x, y, 1, rh - 1, mul(base, 1.07));
        s.rect(x, y + rh - 2, w - 1, 1, mul(base, 0.85));
        s.rect(x + w - 2, y, 1, rh - 1, mul(base, 0.9));
        if (rivets) {
          for (const [rx, ry] of [[x + 2, y + 2], [x + w - 4, y + 2], [x + 2, y + rh - 4], [x + w - 4, y + rh - 4]]) {
            s.px(rx, ry, mul(base, 1.35)); s.px(rx, ry + 1, mul(base, 0.7));
          }
        } else {
          for (let k = 0; k < 5; k++) {
            if (s.r() < 0.6) s.px(x + 2 + s.r() * (w - 5), y + 2 + s.r() * (rh - 5), mul(base, s.r() < 0.6 ? 0.84 : 1.1));
          }
          if (s.r() < 0.1) {
            let cx = x + 3 + ((s.r() * (w - 7)) | 0);
            for (let cy = y; cy < y + rh - 1; cy++) { s.px(cx, cy, mortar); if (s.r() < 0.6) cx += s.r() < 0.5 ? -1 : 1; }
          }
        }
        x += w;
      }
    }
  });
}

export function planksV(s, x0, y0, x1, y1, { pw = 9, pal, seam }) {
  s.withClip(x0, y0, x1, y1, () => {
    const h = y1 - y0 + 1;
    for (let x = x0; x <= x1;) {
      const w = pw + ((s.r() * 3) | 0) - 1, base = pick(s, pal);
      s.rect(x, y0, w, h, base);
      s.rect(x, y0, 1, h, mul(base, 1.12));
      s.rect(x + w - 1, y0, 1, h, seam);
      for (let k = 0; k < h / 16; k++) {
        s.rect(x + 2 + ((s.r() * (w - 4)) | 0), y0 + s.r() * h, 1, 4 + s.r() * 12, mul(base, 0.85));
      }
      if (s.r() < 0.5) {
        const jy = y0 + s.r() * h;
        s.rect(x, jy, w - 1, 1, seam); s.rect(x, jy + 1, w - 1, 1, mul(base, 1.12));
      }
      if (s.r() < 0.3) {
        const kx = x + 2 + ((s.r() * (w - 5)) | 0), ky = y0 + s.r() * h;
        s.rect(kx, ky, 2, 2, mul(base, 0.7)); s.px(kx, ky, mul(base, 0.6));
      }
      x += w;
    }
  });
}

export function planksH(s, x0, y0, x1, y1, { rh = 6, pal, seam }) {
  s.withClip(x0, y0, x1, y1, () => {
    const w = x1 - x0 + 1;
    for (let y = y0; y <= y1; y += rh) {
      const base = pick(s, pal);
      s.rect(x0, y, w, rh, base);
      s.rect(x0, y, w, 1, mul(base, 1.14));
      s.rect(x0, y + rh - 1, w, 1, seam);
      for (let x = x0 + s.r() * 40; x <= x1; x += 28 + s.r() * 50) {
        s.rect(x, y, 1, rh - 1, seam); s.rect(x + 1, y + 1, 1, rh - 2, mul(base, 1.1));
      }
      for (let k = 0; k < w / 10; k++) {
        s.rect(x0 + s.r() * w, y + 2 + ((s.r() * (rh - 3)) | 0), 3 + s.r() * 9, 1, mul(base, 0.86));
      }
    }
  });
}

/** Square stone slabs, for floors. */
export function slabs(s, x0, y0, x1, y1, { size = 16, rh = 8, pal, mortar }) {
  bricks(s, x0, y0, x1, y1, { bw: size, bh: rh, pal, mortar, wear: 0.06 });
  s.rect(x0, y0, x1 - x0 + 1, 1, mul(pal[0], 1.3));
}

export function beam(s, y, h, pal = WOOD) {
  const [mid, light, dark] = pal;
  s.rect(0, y, W, h, mul(mid, 0.9));
  s.rect(0, y + h - 2, W, 1, light);
  s.rect(0, y + h - 1, W, 1, mul(dark, 0.7));
  for (let k = 0; k < 16; k++) s.rect(s.r() * W, y + 1 + ((s.r() * (h - 4)) | 0), 5 + s.r() * 14, 1, mul(mid, 0.76));
  for (const x of [22, 70, 118]) {
    s.rect(x, y, 4, h, IRON[0]); s.rect(x, y, 1, h, IRON[1]); s.px(x + 2, y + 2, IRON[1]); s.px(x + 2, y + h - 3, IRON[1]);
  }
  s.shade(0, y + h, W, 2, 0.62); s.shade(0, y + h + 2, W, 2, 0.82);
}

export function post(s, x, w, y0, y1, { pal = WOOD, every = 52, first = 22 } = {}) {
  const [mid, light, dark] = pal, h = y1 - y0 + 1;
  s.rect(x, y0, w, h, mid);
  s.rect(x, y0, 1, h, light);
  s.rect(x + w - 2, y0, 1, h, mul(mid, 0.88));
  s.rect(x + w - 1, y0, 1, h, dark);
  for (let k = 0; k < h / 7; k++) s.rect(x + 1 + ((s.r() * (w - 3)) | 0), y0 + s.r() * h, 1, 3 + s.r() * 8, mul(mid, 0.82));
  for (let y = y0 + first; y < y1 - 4; y += every) {
    s.rect(x, y, w, 3, IRON[0]); s.rect(x, y, w, 1, IRON[1]); s.px(x + 1, y + 1, IRON[1]); s.px(x + w - 2, y + 1, IRON[1]);
  }
}

export function pillar(s, x, w, y0, y1, { pal = ['#5d6373', '#7a8194', '#414653'], joint = '#272a33', seg = 18 } = {}) {
  const [mid, light, dark] = pal, h = y1 - y0 + 1;
  s.rect(x, y0, w, h, mid);
  s.rect(x, y0, 1, h, light);
  s.rect(x + w - 2, y0, 2, h, dark);
  for (let y = y0 + seg; y < y1 - 3; y += seg) { s.rect(x, y, w, 1, joint); s.rect(x, y + 1, w - 2, 1, light); }
  for (let k = 0; k < h / 5; k++) s.px(x + 1 + ((s.r() * (w - 3)) | 0), y0 + s.r() * h, mul(mid, s.r() < 0.6 ? 0.82 : 1.15));
  s.rect(x, y0, w, 3, light); s.rect(x, y0 + 3, w, 1, joint);
  s.rect(x, y1 - 3, w, 4, light); s.rect(x, y1 - 4, w, 1, joint);
}

export function vpipe(s, x, y0, y1, w = 5, pal = ['#5a5f6e', '#8a91a8', '#363a46']) {
  const h = y1 - y0 + 1;
  s.rect(x, y0, w, h, pal[0]); s.rect(x + 1, y0, 1, h, pal[1]); s.rect(x + w - 1, y0, 1, h, pal[2]);
  for (let y = y0 + 14; y < y1; y += 44) { s.rect(x - 1, y, w + 2, 3, pal[2]); s.rect(x - 1, y, w + 2, 1, pal[1]); }
}
export function hpipe(s, x0, x1, y, w = 5, pal = ['#5a5f6e', '#8a91a8', '#363a46']) {
  const l = x1 - x0 + 1;
  s.rect(x0, y, l, w, pal[0]); s.rect(x0, y + 1, l, 1, pal[1]); s.rect(x0, y + w - 1, l, 1, pal[2]);
  for (let x = x0 + 10; x < x1; x += 40) { s.rect(x, y - 1, 3, w + 2, pal[2]); s.rect(x, y - 1, 1, w + 2, pal[1]); }
}

// ---------- lights ----------
const FLAME = ['...y...', '..yy...', '..yoy..', '.yooy..', '.yoroy.', '.orrro.', '..rrr..'];
const SCONCE = ['iiiiiii', '.iIIIi.', '..www..', '..www..', '..wdw..', '...w...'];
const WARM = { y: '#ffe07a', o: '#ff9a2e', r: '#f54400' };
const COLD = { y: '#e4f0ff', o: '#7fa9ff', r: '#3a63e1' };
const VIOLET = { y: '#f1e9ff', o: '#b292ff', r: '#7b3df0' };
export const FIRE = { warm: ['#ffb060', WARM], cold: ['#6f96ff', COLD], violet: ['#9a6bff', VIOLET] };

/** A wall torch, 7 px wide, centred on `cx`: the flame is emissive and lights the scene. */
export function torch(s, cx, y, { kind = 'warm', radius = 46, intensity = 0.75 } = {}) {
  const [glow, pal] = FIRE[kind];
  s.sprite(cx - 3, y, FLAME, pal, { emis: 'yor' });
  s.sprite(cx - 3, y + 7, SCONCE, { i: IRON[0], I: IRON[1], w: '#7a5533', d: '#5a3d22' });
  s.light(cx, y + 4, radius, intensity, glow);
}

export function lantern(s, x, y, { kind = 'warm', radius = 34, intensity = 0.6 } = {}) {
  const [glow, pal] = FIRE[kind];
  s.sprite(x, y, ['..i..', '.iii.', 'iyoyi', 'iyyoi', 'ioyoi', 'iiiii'], { i: IRON[0], ...pal }, { emis: 'yor' });
  s.light(x + 2, y + 3, radius, intensity, glow);
}

export function candle(s, x, y, { radius = 26, intensity = 0.5 } = {}) {
  s.sprite(x, y, ['.y.', '.o.', 'www', 'wWw', 'wWw', 'wWw', 'iii'], { ...WARM, w: '#cfc6a2', W: '#efe8c8', i: IRON[0] }, { emis: 'yo' });
  s.light(x + 1, y + 1, radius, intensity, '#ffb060');
}

// ---------- props ----------
export function barrel(s, x, y, w = 13, h = 17) {
  for (let j = 0; j < h; j++) {
    const inset = j < 1 || j > h - 2 ? 2 : j < 3 || j > h - 4 ? 1 : 0;
    for (let i = inset; i < w - inset; i++) {
      let c = i < inset + 2 ? WOOD[1] : i >= w - inset - 2 ? WOOD[2] : WOOD[0];
      if ((i - 1) % 3 === 0 && i > inset + 1 && i < w - inset - 2) c = mul(WOOD[0], 0.82);
      s.px(x + i, y + j, c);
    }
  }
  for (const j of [3, h - 5]) {
    for (let i = 0; i < w; i++) s.px(x + i, y + j, i < 3 ? IRON[1] : IRON[0]);
    for (let i = 0; i < w; i++) s.px(x + i, y + j + 1, IRON[2]);
  }
  s.rect(x + 2, y, w - 4, 1, mul(WOOD[1], 1.15));
  s.shade(x - 1, y + h, w + 3, 1, 0.6);
}

export function crate(s, x, y, w = 13, h = 12) {
  s.rect(x, y, w, h, WOOD[0]);
  for (let i = 3; i < w - 2; i += 3) s.rect(x + i, y + 2, 1, h - 4, mul(WOOD[0], 0.8));
  for (let k = 0; k < Math.min(w, h) - 2; k++) {
    const dx = Math.round((k / (h - 3)) * (w - 3));
    s.px(x + 1 + dx, y + 1 + k, WOOD[1]); s.px(x + 2 + dx, y + 1 + k, WOOD[2]);
  }
  s.rect(x, y, w, 2, WOOD[1]); s.rect(x, y + h - 2, w, 2, WOOD[2]);
  s.rect(x, y, 2, h, WOOD[1]); s.rect(x + w - 2, y, 2, h, WOOD[2]);
  s.rect(x, y, w, 1, mul(WOOD[1], 1.15));
  s.shade(x - 1, y + h, w + 3, 1, 0.6);
}

export function rug(s, x, y, w, h, { cloth = '#7a2a2a', trim = '#b8873a' } = {}) {
  s.rect(x, y, w, h, cloth);
  s.rect(x, y, w, 1, trim); s.rect(x, y + h - 1, w, 1, trim);
  s.rect(x + 2, y + 2, w - 4, 1, mul(cloth, 1.35)); s.rect(x + 2, y + h - 3, w - 4, 1, mul(cloth, 1.35));
  for (let i = 6; i < w - 6; i += 8) {
    const cy = y + (h >> 1);
    s.px(x + i, cy, trim); s.px(x + i - 1, cy, mul(trim, 0.75)); s.px(x + i + 1, cy, mul(trim, 0.75));
    s.px(x + i, cy - 1, mul(trim, 0.75)); s.px(x + i, cy + 1, mul(trim, 0.75));
  }
  for (let j = 0; j < h; j += 2) { s.px(x - 1, y + j, trim); s.px(x + w, y + j, trim); }
}

export function banner(s, x, y, w, h, { cloth = '#2f47b0', trim = '#c23b2a', emblem = '#e2d3a3' } = {}) {
  s.rect(x - 2, y, w + 4, 2, IRON[0]); s.rect(x - 2, y, w + 4, 1, IRON[1]);
  s.px(x - 3, y, IRON[1]); s.px(x + w + 2, y, IRON[1]);
  for (let j = 2; j < h; j++) {
    const tail = j - (h - 6);                       // swallowtail over the last rows
    for (let i = 0; i < w; i++) {
      if (tail > 0 && Math.abs(i - (w - 1) / 2) < tail * 0.9) continue;
      let c = cloth;
      if (i === 0) c = mul(cloth, 1.3);
      else if (i === w - 1) c = mul(cloth, 0.7);
      else if (i === 1 || i === w - 2) c = trim;
      else if (i === ((w * 0.38) | 0)) c = mul(cloth, 0.84);
      if (j === 3 || j === 4) c = i > 1 && i < w - 2 ? trim : c;
      s.px(x + i, y + j, c);
    }
  }
  const cx = x + (w >> 1), cy = y + Math.round(h * 0.45);   // a small dumbbell emblem
  s.rect(cx - 2, cy, 5, 1, emblem);
  s.rect(cx - 3, cy - 1, 1, 3, emblem); s.rect(cx + 3, cy - 1, 1, 3, emblem);
}

const BOOKS = ['#8a3030', '#30508a', '#3d7048', '#8a6530', '#62408a', '#948464', '#2f7070', '#a04a22'];
export function bookshelf(s, x, y, w, h, { sh = 13 } = {}) {
  const wood = '#5a3d22', hi = '#7a5533', back = '#2a1d13';
  s.rect(x, y, w, h, back);
  for (let sy = y + 2; sy + sh <= y + h + 1; sy += sh) {
    const floor = sy + sh - 2;
    s.rect(x + 2, floor, w - 4, 2, wood); s.rect(x + 2, floor, w - 4, 1, hi);
    s.shade(x + 2, sy, w - 4, 2, 0.75);
    for (let bx = x + 3; bx < x + w - 5;) {
      if (s.r() < 0.07) { bx += 2 + ((s.r() * 4) | 0); continue; }
      const bw = 2 + ((s.r() * 2) | 0), bh = 6 + ((s.r() * (sh - 9)) | 0), c = pick(s, BOOKS);
      if (bx + bw > x + w - 2) break;
      s.rect(bx, floor - bh, bw, bh, c);
      s.rect(bx, floor - bh, 1, bh, mul(c, 1.25));
      s.rect(bx, floor - bh + 2, bw, 1, mul(c, 1.55));
      if (bh > 7) s.rect(bx, floor - 3, bw, 1, mul(c, 0.72));
      bx += bw;
    }
  }
  s.rect(x, y, w, 2, hi); s.rect(x, y, 2, h, wood); s.rect(x + w - 2, y, 2, h, mul(wood, 0.78));
  s.rect(x, y, w, 1, mul(hi, 1.15));
}

/** The cork quest board with pinned notes. */
export function board(s, x, y, w, h) {
  s.rect(x, y, w, h, WOOD[0]);
  s.rect(x, y, w, 1, WOOD[1]); s.rect(x, y, 1, h, WOOD[1]); s.rect(x, y + h - 1, w, 1, WOOD[2]); s.rect(x + w - 1, y, 1, h, WOOD[2]);
  const cork = '#8a6f4a';
  s.rect(x + 3, y + 3, w - 6, h - 6, cork);
  s.rect(x + 3, y + 3, w - 6, 1, mul(cork, 0.7)); s.rect(x + 3, y + 3, 1, h - 6, mul(cork, 0.7));
  for (let k = 0; k < (w * h) / 18; k++) s.px(x + 4 + s.r() * (w - 8), y + 4 + s.r() * (h - 8), mul(cork, s.r() < 0.5 ? 0.82 : 1.14));
  const paper = '#d9c896', ink = '#9c8a60';
  const notes = [[6, 7, 15, 20, '#c0392b'], [25, 5, 13, 15, '#3a63e1'], [42, 9, 16, 22, '#c0392b'], [62, 6, 12, 14, '#f54400'],
    [8, 32, 13, 16, '#3a63e1'], [26, 26, 12, 13, '#f54400'], [61, 26, 14, 18, '#c0392b']];
  for (const [nx, ny, nw, nh, pin] of notes) {
    if (nx + nw > w - 4 || ny + nh > h - 4) continue;
    const X = x + nx, Y = y + ny;
    s.shade(X + 1, Y + 1, nw, nh, 0.7);
    s.rect(X, Y, nw, nh, paper);
    s.rect(X, Y, nw, 1, mul(paper, 1.1)); s.rect(X + nw - 1, Y, 1, nh, mul(paper, 0.86));
    s.px(X + nw - 1, Y + nh - 1, cork);
    for (let ly = Y + 4; ly < Y + nh - 2; ly += 2) s.rect(X + 2, ly, nw - 4 - ((s.r() * 4) | 0), 1, ink);
    s.rect(X + (nw >> 1) - 1, Y + 1, 2, 2, pin); s.px(X + (nw >> 1) - 1, Y + 1, mul(pin, 1.4));
  }
}

const IRONS = [
  { p: '#33363d', P: '#5c616b', h: '#8f95a1', b: '#565b65' },
  { p: '#3a2470', P: '#6d44c8', h: '#8f95a1', b: '#565b65' },
  { p: '#1f3580', P: '#3a63e1', h: '#8f95a1', b: '#565b65' },
  { p: '#7a2400', P: '#d84a12', h: '#8f95a1', b: '#565b65' },
];
const DUMBBELL = ['.ppp.......ppp.', 'pHHHp.....pHHHp', 'pPPPp.....pPPPp', 'pPPPphhhhhpPPPp', 'pPPPpbbbbbpPPPp', 'pPPPp.....pPPPp', 'pPPPp.....pPPPp', '.ppp.......ppp.'];
for (const c of IRONS) c.H = mul(c.P, 1.35);
const KETTLE = ['..hhhh..', '.h....h.', '.h....h.', '..bbbb..', '.bBbbbb.', 'bBBbbbbd', 'bBbbbbbd', '.bbbbbd.', '..bddd..'];
const POTION = ['.ccc.', '..g..', '.ggg.', 'gLLLg', 'gLlLg', 'gLLLg', 'gLLLg', '.ggg.'];
const SCROLL = ['.pppppppp.', 'pPPPrPPPPp', 'pPPPrPPPPp', '.pppppppp.'];
const SHIELD = ['.sssssss.', 'sSSSmSSSs', 'sSSSmSSSs', 'smmmmmmms', 'sSSSmSSSs', 'sSSSmSSSs', '.sSSmSSs.', '..sSmSs..', '...sss...'];
const LIQUIDS = [['#b3261e', '#e8574c'], ['#2f55d0', '#6f96ff'], ['#3d8a4a', '#74c480'], ['#7b3df0', '#b292ff']];

export const dumbbell = (s, x, y, k = 0) => s.sprite(x, y, DUMBBELL, IRONS[k % IRONS.length]);
export const kettle = (s, x, y) => s.sprite(x, y, KETTLE, { h: '#a2a8b5', b: '#6c717c', B: '#9aa0ad', d: '#41454d' });
export function plates(s, x, y, n = 4) {
  for (let k = 0; k < n; k++) {
    const w = 12 - (k > 0 ? 2 : 0) - (k > 2 ? 2 : 0), px = x + ((12 - w) >> 1), py = y - (k + 1) * 3 + 1;
    const c = IRONS[k === 1 ? 3 : 0];
    s.rect(px, py, w, 2, c.P); s.rect(px, py, w, 1, mul(c.P, 1.3)); s.rect(px, py + 2, w, 1, c.p);
    s.px(px, py, c.p); s.px(px + w - 1, py, c.p);
  }
}
/** A shelf plank with gym gear and adventuring items standing on it. */
export function shelf(s, x0, x1, y) {
  for (let x = x0;;) {
    const t = s.r();
    const [w, draw] = t < 0.36 ? [15, () => dumbbell(s, x, y - 8, (s.r() * 4) | 0)]
      : t < 0.52 ? [8, () => kettle(s, x, y - 9)]
        : t < 0.66 ? [12, () => plates(s, x, y - 1, 2 + ((s.r() * 3) | 0))]
          : t < 0.8 ? [5, () => { const l = pick(s, LIQUIDS); s.sprite(x, y - 8, POTION, { c: '#8a6f4a', g: '#9fb6c9', L: l[0], l: l[1] }); }]
            : t < 0.9 ? [10, () => s.sprite(x, y - 4, SCROLL, { p: '#a8956a', P: '#d9c896', r: '#c0392b' })]
              : [9, () => { const c = s.r() < 0.5 ? '#2f47b0' : '#a8322a'; s.sprite(x, y - 9, SHIELD, { s: '#3a3d44', S: c, m: '#8f95a1' }); }];
    if (x + w > x1) break;
    draw();
    x += w + 3 + ((s.r() * 6) | 0);
  }
  s.rect(x0 - 2, y, x1 - x0 + 4, 3, WOOD[0]); s.rect(x0 - 2, y, x1 - x0 + 4, 1, WOOD[1]); s.rect(x0 - 2, y + 2, x1 - x0 + 4, 1, WOOD[2]);
  s.shade(x0 - 2, y + 3, x1 - x0 + 4, 2, 0.7);
  for (const bx of [x0 + 6, x1 - 8]) { s.rect(bx, y + 3, 2, 4, IRON[0]); s.px(bx, y + 3, IRON[1]); s.px(bx + 1, y + 6, IRON[2]); }
}

export function chain(s, x, y0, len, pal = ['#6c7080', '#a2a8bc']) {
  for (let y = y0; y < y0 + len; y++) {
    const k = (y - y0) % 5;
    if (k === 0 || k === 3) s.px(x, y, pal[0]);
    else if (k < 3) { s.px(x - 1, y, pal[1]); s.px(x + 1, y, pal[0]); }
    else s.px(x, y, pal[1]);
  }
}

export function dummy(s, x, y) {
  s.sprite(x, y, [
    '.....sssss.....', '....sssssss....', '....ssSsSss....', '....sssssss....', '....ssSSSss....', '.....sssss.....',
    '.......w.......', 'WWWWWWWWWWWWWWW', 'wwwwwwwwwwwwwww',
    '...bbbbbbbbb...', '..bBBBBBBBBBb..', '..bBBBBBBBBBb..', '..bBBxBBBxBBb..', '..bBBBxBxBBBb..', '..bBBBBxBBBBb..',
    '..bBBBxBxBBBb..', '..bBBxBBBxBBb..', '..bBBBBBBBBBb..', '..bBBBBBBBBBb..', '...bbbbbbbbb...',
    '......Www......', '......Www......', '......Www......', '......Www......', '......Www......', '......Www......',
    '....WWWWWWW....', '...wwwwwwwww...',
  ], { s: '#b89a52', S: '#6e5a2c', w: WOOD[0], W: WOOD[1], b: '#7a6a4c', B: '#a08c66', x: '#a8322a' });
  s.shade(x + 2, y + 28, 12, 1, 0.6);
}

export function gear(s, cx, cy, R, teeth, pal, phase = 0) {
  const [body, light, dark, hole] = pal;
  for (let y = Math.floor(cy - R - 3); y <= cy + R + 3; y++) for (let x = Math.floor(cx - R - 3); x <= cx + R + 3; x++) {
    const dx = x - cx, dy = y - cy, r = Math.hypot(dx, dy);
    const a = Math.atan2(dy, dx) / (2 * Math.PI) + 1 + phase;
    if (r > (((a * teeth) % 1) < 0.5 ? R + 2.3 : R)) continue;
    let c = body;
    if (r < R * 0.15) c = hole;
    else if (r < R * 0.34) c = light;
    else if (r < R * 0.72 && R >= 9) {
      if (Math.abs(((a * 4) % 1) - 0.5) < 0.3) { s.shade(x, y, 1, 1, 0.55); continue; }
    } else if (r > R - 1.3 && r <= R) c = dx + dy < 0 ? light : dark;
    else if (r > R) c = dx + dy < 0 ? body : dark;
    if (c === body && dx + dy > R * 0.55) c = dark;
    s.px(x, y, c);
  }
}

// ---------- outdoors ----------
export function sky(s, y1, cols, e = 1) {
  for (let y = 0; y <= y1; y++) for (let x = 0; x < W; x++) s.px(x, y, ramp(cols, y / y1, x, y), e);
}
export function stars(s, y1, n, cols = ['#565a85', '#8f93b8', '#d5d7ee']) {
  for (let k = 0; k < n; k++) {
    const x = (s.r() * W) | 0, y = (s.r() * s.r() * y1) | 0, t = s.r();
    s.px(x, y, t < 0.6 ? cols[0] : t < 0.9 ? cols[1] : cols[2], 1);
    if (t > 0.965) for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) s.px(x + dx, y + dy, cols[0], 1);
  }
}
export function moon(s, cx, cy, R, { halo = '#3a3566' } = {}) {
  for (let y = cy - R - 8; y <= cy + R + 8; y++) for (let x = cx - R - 8; x <= cx + R + 8; x++) {
    const dx = x - cx, dy = y - cy, r = Math.hypot(dx, dy);
    if (r <= R) s.px(x, y, ramp(['#f3eed8', '#ddd6ba', '#b3ad98'], (dx * 0.55 + dy * 0.45) / R * 0.5 + 0.42, x, y), 1);
    else if (r < R + 8 && (1 - (r - R) / 8) * 0.55 > bayer(x, y)) s.px(x, y, mix(s.get(x, y), halo, 0.6), 1);
  }
  for (const [dx, dy] of [[-3, -2], [2, 3], [-1, 4], [4, -3], [-5, 2]]) if (Math.hypot(dx, dy) < R - 1) {
    s.px(cx + dx, cy + dy, '#a39d8a', 1); s.px(cx + dx + 1, cy + dy, '#bdb7a2', 1);
  }
}
function noise1(seed) {
  const g = [];
  let a = seed;
  for (let i = 0; i < 64; i++) { a = (a * 1103515245 + 12345) & 0x7fffffff; g.push(a / 0x7fffffff); }
  return x => {
    const i = Math.floor(x), f = x - i, u = (1 - Math.cos(f * Math.PI)) / 2;
    return g[i & 63] * (1 - u) + g[(i + 1) & 63] * u;
  };
}
/** A mountain or hill silhouette filled to `yFloor`; a lighter line follows its left-facing slopes. */
export function ridge(s, yBase, amp, seed, color, { scale = 30, yFloor = H - 1, e = 1, rim = null } = {}) {
  const n = noise1(seed);
  const top = x => Math.round(yBase - amp * (n(x / scale) * 0.65 + n(x / (scale / 3.1) + 9) * 0.25 + n(x / (scale / 7.3) + 31) * 0.1));
  for (let x = 0; x < W; x++) {
    const t = top(x);
    for (let y = t; y <= yFloor; y++) s.px(x, y, color, e);
    if (rim && top(x + 1) < t) { s.px(x, t, rim, e); s.px(x, t + 1, rim, e); }
    else if (rim) s.px(x, t, mix(color, rim, 0.4), e);
  }
}
export function pine(s, x, base, h, pal, e = 0) {
  const [body, light, dark] = pal;
  for (let k = 0; k < h; k++) {
    const half = Math.round(Math.floor(k / 5) * 1.25 + (k % 5) * 0.8 + 0.4), y = base - h + k;
    for (let i = -half; i <= half; i++) s.px(x + i, y, i === -half ? light : i > half * 0.35 ? dark : body, e);
  }
  s.rect(x - 1, base, 2, 3, '#3a2a1c', e);
}
export function cloud(s, cx, cy, w, color, e = 1) {
  for (let y = -4; y <= 0; y++) for (let x = -w; x <= w; x++) {
    const d = (x / w) ** 2 + ((y * 1.1) / 4.5) ** 2;
    if (d < 1 && (1.25 - d) > bayer(cx + x, cy + y)) s.px(cx + x, cy + y, color, e);
  }
}
export const FLAME_BIG = ['...y...', '..yy...', '..yoy..', '.yooy..', '.yoooy.', 'yoorooy', 'yorrroy', '.orrro.', '..rrr..'];
export const WARM_PAL = WARM;
