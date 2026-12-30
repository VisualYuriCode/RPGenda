// Pixel-art toolkit: a tiny raster canvas with palette helpers, ordered dithering,
// stepped lighting and PNG encode/decode. No dependencies.
import zlib from 'node:zlib';

export const W = 144, H = 320;

const BAYER = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5].map(v => (v + 0.5) / 16);
export const bayer = (x, y) => BAYER[(y & 3) * 4 + (x & 3)];

const cache = new Map();
export const C = c => {
  if (typeof c !== 'string') return c;
  let v = cache.get(c);
  if (!v) {
    const n = parseInt(c.slice(1), 16);
    v = [n >> 16, (n >> 8) & 255, n & 255];
    cache.set(c, v);
  }
  return v;
};
export const mul = (c, f) => C(c).map(v => Math.max(0, Math.min(255, Math.round(v * f))));
export const mix = (a, b, t) => {
  a = C(a); b = C(b);
  return a.map((v, i) => Math.round(v + (b[i] - v) * t));
};
export const ramp = (cols, t, x, y) => {
  const f = Math.max(0, Math.min(0.9999, t)) * (cols.length - 1), i = Math.floor(f);
  return cols[f - i > bayer(x, y) ? i + 1 : i];
};

export function rng(seed) {
  let a = seed >>> 0;
  return () => {
    a = (a + 0x6D2B79F5) | 0;
    let t = Math.imul(a ^ (a >>> 15), 1 | a);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

export class Scene {
  constructor(seed, { ambient = 0.4, tint = '#ffffff', levels = 10 } = {}) {
    this.col = new Uint8Array(W * H * 3);
    this.emis = new Uint8Array(W * H);
    this.lights = [];
    this.r = rng(seed);
    this.ambient = ambient;
    this.tint = C(tint).map(v => v / 255);
    this.levels = levels;
    this.clip = [0, 0, W - 1, H - 1];
  }
  px(x, y, c, e = 0) {
    x = Math.floor(x); y = Math.floor(y);
    const k = this.clip;
    if (x < k[0] || y < k[1] || x > k[2] || y > k[3]) return;
    const i = y * W + x, v = C(c);
    this.col[i * 3] = v[0]; this.col[i * 3 + 1] = v[1]; this.col[i * 3 + 2] = v[2];
    this.emis[i] = e;
  }
  get(x, y) {
    const i = (Math.floor(y) * W + Math.floor(x)) * 3;
    return [this.col[i], this.col[i + 1], this.col[i + 2]];
  }
  rect(x, y, w, h, c, e = 0) {
    x = Math.floor(x); y = Math.floor(y); w = Math.round(w); h = Math.round(h);
    for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) this.px(x + i, y + j, c, e);
  }
  /** Multiplies what is already drawn: contact shadows, soot, depth. */
  shade(x, y, w, h, f) {
    x = Math.floor(x); y = Math.floor(y);
    for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) {
      const X = x + i, Y = y + j;
      if (X < 0 || Y < 0 || X >= W || Y >= H) continue;
      const e = this.emis[Y * W + X];
      this.px(X, Y, mul(this.get(X, Y), f), e);
    }
  }
  withClip(x0, y0, x1, y1, fn) {
    const old = this.clip;
    this.clip = [Math.max(old[0], x0), Math.max(old[1], y0), Math.min(old[2], x1), Math.min(old[3], y1)];
    fn();
    this.clip = old;
  }
  sprite(x, y, rows, pal, { flip = false, emis = '' } = {}) {
    for (let j = 0; j < rows.length; j++) {
      const row = rows[j];
      for (let i = 0; i < row.length; i++) {
        const ch = row[flip ? row.length - 1 - i : i];
        if (ch === '.' || ch === ' ') continue;
        this.px(x + i, y + j, pal[ch], emis.includes(ch) ? 1 : 0);
      }
    }
  }
  light(x, y, radius, intensity, color = '#ffb060') {
    this.lights.push({ x, y, radius, intensity, color: C(color).map(v => v / 255) });
  }
  /** Stepped, dithered lighting: every non-emissive pixel is its base colour times the light level. */
  render() {
    const out = Buffer.alloc(W * H * 3), N = this.levels;
    for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
      const i = y * W + x;
      if (this.emis[i]) {
        out[i * 3] = this.col[i * 3]; out[i * 3 + 1] = this.col[i * 3 + 1]; out[i * 3 + 2] = this.col[i * 3 + 2];
        continue;
      }
      let f = 0, lr = 0, lg = 0, lb = 0;
      for (const l of this.lights) {
        const d = Math.hypot(x - l.x, y - l.y);
        if (d >= l.radius) continue;
        const k = l.intensity * (1 - d / l.radius) ** 2;
        f += k; lr += k * l.color[0]; lg += k * l.color[1]; lb += k * l.color[2];
      }
      const q = Math.floor(f * N + bayer(x, y)) / N, s = f > 0 ? q / f : 0;
      const m = [this.ambient * this.tint[0] + lr * s, this.ambient * this.tint[1] + lg * s, this.ambient * this.tint[2] + lb * s];
      for (let c = 0; c < 3; c++) out[i * 3 + c] = Math.min(255, Math.round(this.col[i * 3 + c] * m[c]));
    }
    return out;
  }
}

// ---------- PNG ----------
function chunk(type, data) {
  const len = Buffer.alloc(4);
  len.writeUInt32BE(data.length);
  const td = Buffer.concat([Buffer.from(type, 'latin1'), data]);
  const crc = Buffer.alloc(4);
  crc.writeUInt32BE(zlib.crc32(td) >>> 0);
  return Buffer.concat([len, td, crc]);
}
export function encodePNG(w, h, rgb) {
  const raw = Buffer.alloc((w * 3 + 1) * h);
  for (let y = 0; y < h; y++) rgb.copy(raw, y * (w * 3 + 1) + 1, y * w * 3, (y + 1) * w * 3);
  const ihdr = Buffer.alloc(13);
  ihdr.writeUInt32BE(w, 0); ihdr.writeUInt32BE(h, 4); ihdr[8] = 8; ihdr[9] = 2;
  return Buffer.concat([
    Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]),
    chunk('IHDR', ihdr), chunk('IDAT', zlib.deflateSync(raw, { level: 9 })), chunk('IEND', Buffer.alloc(0)),
  ]);
}
/** Decodes an 8-bit non-interlaced PNG to RGB (alpha is dropped). */
export function decodePNG(buf) {
  let p = 8, w = 0, h = 0, bd = 0, ct = 0, il = 0, plte = null;
  const idat = [];
  while (p < buf.length) {
    const len = buf.readUInt32BE(p), type = buf.toString('latin1', p + 4, p + 8), data = buf.subarray(p + 8, p + 8 + len);
    p += 12 + len;
    if (type === 'IHDR') { w = data.readUInt32BE(0); h = data.readUInt32BE(4); bd = data[8]; ct = data[9]; il = data[12]; }
    else if (type === 'PLTE') plte = data;
    else if (type === 'IDAT') idat.push(data);
    else if (type === 'IEND') break;
  }
  if (bd !== 8 || il) throw new Error(`unsupported PNG (depth ${bd}, interlace ${il})`);
  const ch = { 0: 1, 2: 3, 3: 1, 4: 2, 6: 4 }[ct], stride = w * ch;
  const raw = zlib.inflateSync(Buffer.concat(idat)), px = Buffer.alloc(stride * h);
  for (let y = 0; y < h; y++) {
    const f = raw[y * (stride + 1)], o = y * stride, line = y * (stride + 1) + 1;
    for (let i = 0; i < stride; i++) {
      const a = i >= ch ? px[o + i - ch] : 0, b = y ? px[o - stride + i] : 0, c = y && i >= ch ? px[o - stride + i - ch] : 0;
      let v = raw[line + i];
      if (f === 1) v += a;
      else if (f === 2) v += b;
      else if (f === 3) v += (a + b) >> 1;
      else if (f === 4) {
        const pp = a + b - c, pa = Math.abs(pp - a), pb = Math.abs(pp - b), pc = Math.abs(pp - c);
        v += pa <= pb && pa <= pc ? a : pb <= pc ? b : c;
      }
      px[o + i] = v & 255;
    }
  }
  const rgb = Buffer.alloc(w * h * 3);
  for (let i = 0; i < w * h; i++) {
    if (ct === 2 || ct === 6) { rgb[i * 3] = px[i * ch]; rgb[i * 3 + 1] = px[i * ch + 1]; rgb[i * 3 + 2] = px[i * ch + 2]; }
    else if (ct === 3) { const k = px[i] * 3; rgb[i * 3] = plte[k]; rgb[i * 3 + 1] = plte[k + 1]; rgb[i * 3 + 2] = plte[k + 2]; }
    else { rgb[i * 3] = rgb[i * 3 + 1] = rgb[i * 3 + 2] = px[i * ch]; }
  }
  return { w, h, rgb };
}
/** Nearest-neighbour integer upscale. */
export function upscale(w, h, rgb, k) {
  const out = Buffer.alloc(w * k * h * k * 3);
  for (let y = 0; y < h * k; y++) for (let x = 0; x < w * k; x++) {
    const s = (Math.floor(y / k) * w + Math.floor(x / k)) * 3, d = (y * w * k + x) * 3;
    out[d] = rgb[s]; out[d + 1] = rgb[s + 1]; out[d + 2] = rgb[s + 2];
  }
  return out;
}
