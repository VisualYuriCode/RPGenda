// One background per screen of the app. 144x320 logical pixels (9:20), drawn to sit
// behind the UI: dark in the middle, with the detail on the edges, the top and the floor.
import { W, H, Scene, mul, mix, ramp, bayer } from './lib.mjs';
import * as P from './parts.mjs';

const FLOOR = 257;   // where the wall meets the floor in the indoor scenes

function woodFloor(s) {
  s.rect(0, FLOOR - 6, W, 6, '#4d3520'); s.rect(0, FLOOR - 6, W, 1, '#83603a'); s.rect(0, FLOOR - 1, W, 1, '#2a1c12');
  P.planksH(s, 0, FLOOR, W - 1, H - 1, { rh: 7, pal: ['#6b4b2e', '#644528', '#735232'], seam: '#3a2717' });
}
function woodPosts(s, top = 9) {
  P.post(s, 0, 7, top, FLOOR - 1); P.post(s, 137, 7, top, FLOOR - 1);
}
function torches(s, ys, opts) {
  for (const y of ys) { P.torch(s, 3, y, opts); P.torch(s, 140, y, opts); }
}

export const scenes = {
  // 1. Abertura: o castelo ao luar, com o céu livre no meio para o logo.
  splash() {
    const s = new Scene(7, { ambient: 1 });
    const D = 24;                                 // the castle sits low, clear of the logo
    P.sky(s, 262 + D, ['#0a0918', '#0e0c20', '#13102b', '#1a1538', '#241a45', '#33204f', '#4a2458', '#642a58']);
    P.stars(s, 210, 150);
    P.moon(s, 106, 56, 13);
    P.cloud(s, 86, 70, 22, '#231c44'); P.cloud(s, 124, 48, 16, '#1c1739'); P.cloud(s, 30, 92, 20, '#1a1536');
    P.cloud(s, 112, 214, 26, '#3a2150'); P.cloud(s, 26, 232, 22, '#40234f');
    P.ridge(s, 250 + D, 46, 5, '#241b40', { scale: 34, rim: '#33265a' });
    P.ridge(s, 268 + D, 30, 12, '#19132e', { scale: 24, rim: '#241b40' });
    const sil = '#0e0c1c', edge = '#262148', win = '#ffb648', roof = '#3a1f4d', base = 246 + D;
    for (let x = 0; x < W; x++) {
      const t = Math.round(262 + D - 26 * Math.exp(-(((x - 72) / 44) ** 2)));
      s.rect(x, t, 1, H - t, sil); s.px(x, t, x < 72 ? edge : sil);
    }
    const tower = (x, w, top, cone) => {
      top += D;
      s.rect(x, top, w, base - top, sil); s.rect(x, top, 1, base - top, edge);
      for (let k = 0; k < 6; k++) s.px(x + 2 + s.r() * (w - 4), top + 4 + s.r() * (base - 10 - top), '#16132a');
      if (cone) {
        const h = Math.round(w * 1.2);
        for (let k = 0; k < h; k++) {
          const half = ((k + 1) / h) * (w / 2 + 1.5), x0 = Math.round(x + w / 2 - half);
          s.rect(x0, top - h + k, Math.max(1, Math.round(half * 2)), 1, roof); s.px(x0, top - h + k, '#5a2f66');
        }
        const fx = x + (w >> 1);
        s.rect(fx, top - h - 6, 1, 6, edge); s.rect(fx + 1, top - h - 6, 4, 2, '#f54400'); s.px(fx + 4, top - h - 4, '#f54400');
      } else {
        s.rect(x - 1, top, w + 2, 2, sil); s.px(x - 1, top, edge);
        for (let i = -1; i < w + 1; i += 4) { s.rect(x + i, top - 3, 2, 3, sil); s.px(x + i, top - 3, edge); }
      }
    };
    tower(40, 64, 222, false);                 // curtain wall
    tower(58, 28, 198, false);                 // keep
    tower(44, 11, 186, true); tower(89, 11, 182, true); tower(66, 12, 176, true);
    tower(32, 9, 210, true); tower(103, 9, 206, true);
    for (let y = 232 + D; y < base; y++) for (let x = 67; x < 77; x++) {   // the gate
      if (Math.hypot(x - 71.5, Math.max(0, 237 + D - y)) < 5) s.px(x, y, '#060510');
    }
    s.rect(70, 240 + D, 4, 6, win); s.rect(71, 238 + D, 2, 2, '#ff8a2e');
    for (const [x, y] of [[48, 196], [93, 192], [71, 186], [62, 206], [80, 206], [71, 214], [36, 218], [107, 214], [50, 230], [92, 230]]) {
      s.rect(x, y + D, 2, 3, win); s.px(x, y + D, '#ffe07a');
    }
    for (const [x, h] of [[6, 40], [17, 30], [127, 34], [138, 44], [27, 20], [117, 22]]) P.pine(s, x, 306 + (h > 36 ? 6 : 0), h, ['#0a0916', '#151230', '#060510'], 1);
    s.rect(0, 306, W, 14, '#07060f');
    for (let x = 0; x < W; x++) if (s.r() < 0.4) s.px(x, 305, '#07060f');
    return s;
  },

  // 2. Home: a taverna da guilda, com barris, lanterna e o tapete diante do quadro de quests.
  home() {
    const s = new Scene(101, { ambient: 0.4, tint: '#fff1e0' });
    P.bricks(s, 0, 0, W - 1, FLOOR, { pal: ['#5a4f43', '#52483d', '#635848', '#4b4238'], mortar: '#2b2520' });
    P.beam(s, 0, 9);
    woodFloor(s);
    P.rug(s, 40, 267, 64, 15);
    woodPosts(s);
    P.barrel(s, 23, 247, 12, 15); P.barrel(s, 9, 251, 14, 18);
    P.lantern(s, 13, 245);
    P.crate(s, 117, 256, 15, 13); P.crate(s, 120, 246, 11, 10);
    P.candle(s, 124, 239);
    torches(s, [34, 172]);
    return s;
  },

  // 3. Minhas quests: o salão da guilda, com o mural de missões e os estandartes.
  quests() {
    const s = new Scene(202, { ambient: 0.4, tint: '#fff1e0' });
    P.planksV(s, 0, 0, W - 1, FLOOR, { pw: 10, pal: ['#5c4330', '#553d2b', '#634936'], seam: '#2c1f15' });
    s.rect(0, 228, W, 3, '#6b4b2e'); s.rect(0, 228, W, 1, '#83603a'); s.rect(0, 230, W, 1, '#3a2717');
    s.shade(0, 231, W, FLOOR - 231, 0.82);
    P.beam(s, 0, 9);
    P.board(s, 31, 146, 82, 60);
    P.banner(s, 12, 140, 13, 62); P.banner(s, 119, 140, 13, 62, { cloth: '#a8322a', trim: '#e0a030' });
    woodFloor(s);
    woodPosts(s);
    P.crate(s, 10, 256, 14, 13);
    P.barrel(s, 119, 250, 13, 18);
    torches(s, [58, 118]);
    P.lantern(s, 14, 250);
    return s;
  },

  // 4. Treino ativo: a arena de treino, com fogo azul, o rack de halteres e o boneco.
  workout() {
    const s = new Scene(303, { ambient: 0.4, tint: '#e6ecff' });
    P.blocks(s, 0, 0, W - 1, 262, { pal: ['#555b6b', '#4d5362', '#5e6576', '#474c5a'], mortar: '#24262e' });
    s.rect(0, 0, W, 5, '#33363d'); s.rect(0, 4, W, 1, '#5c616b'); s.shade(0, 5, W, 2, 0.65);
    for (const [x, len] of [[24, 27], [49, 14], [98, 19], [122, 31]]) P.chain(s, x, 5, len);
    s.rect(0, 262, W, H - 262, '#6e6350');                      // sand
    for (let y = 266; y < H; y++) for (let x = 0; x < W; x++) {
      const t = s.r();
      if (t < 0.12) s.px(x, y, '#5e5443'); else if (t < 0.2) s.px(x, y, '#7c705b');
    }
    for (let k = 0; k < 9; k++) { const x = s.r() * W, y = 270 + s.r() * 46; s.rect(x, y, 2, 1, '#8a8474'); s.px(x, y + 1, '#4a4336'); }
    s.rect(0, 262, W, 4, '#4a4f5c'); s.rect(0, 262, W, 1, '#6c7284'); s.rect(0, 265, W, 1, '#24262e');
    for (let x = 11; x < W; x += 22) s.rect(x, 263, 1, 2, '#24262e');
    // the rack
    s.rect(36, 218, 2, 44, '#4a4640'); s.rect(106, 218, 2, 44, '#4a4640'); s.rect(36, 218, 1, 44, '#6a655c'); s.rect(106, 218, 1, 44, '#6a655c');
    for (const [y, k0] of [[234, 0], [252, 1]]) {
      for (let i = 0; i < 4; i++) P.dumbbell(s, 39 + i * 17, y - 8, k0 + i);
      s.rect(34, y, 76, 2, '#4a4640'); s.rect(34, y, 76, 1, '#6a655c'); s.shade(34, y + 2, 76, 2, 0.7);
    }
    P.kettle(s, 12, 253); P.kettle(s, 22, 253);
    P.dummy(s, 116, 234);
    P.pillar(s, 0, 7, 5, 261); P.pillar(s, 137, 7, 5, 261);
    torches(s, [62, 176], { kind: 'cold', radius: 48, intensity: 0.8 });
    return s;
  },

  // 5. Criar/editar quest: o scriptorium, com a estante e a mesa do escriba.
  questEditor() {
    const s = new Scene(404, { ambient: 0.4, tint: '#fff1e0' });
    P.planksV(s, 0, 0, W - 1, FLOOR, { pw: 12, pal: ['#4e3a2c', '#483527', '#554031'], seam: '#261a12' });
    P.beam(s, 0, 9);
    P.bookshelf(s, 13, 151, 118, 106);
    s.shade(13, 151, 118, 106, 0.8);            // books stay behind the empty-state text
    woodFloor(s);
    P.rug(s, 34, 284, 76, 12, { cloth: '#2f3f8a', trim: '#b8873a' });
    // the desk, with an open book, the inkwell and a candle
    s.rect(44, 262, 56, 3, '#83603a'); s.rect(44, 262, 56, 1, '#a07848'); s.rect(44, 265, 56, 2, '#4d3520');
    s.rect(47, 267, 3, 15, '#6b4b2e'); s.rect(94, 267, 3, 15, '#6b4b2e'); s.rect(47, 267, 1, 15, '#83603a'); s.rect(94, 267, 1, 15, '#83603a');
    s.rect(50, 272, 44, 2, '#4d3520'); s.shade(45, 282, 54, 1, 0.6);
    s.sprite(60, 258, ['.pppppp.pppppp.', 'pPPPPPPpPPPPPPp', 'pPiiiPPpPiiiPPp', 'bbbbbbbbbbbbbbb'], { p: '#a8956a', P: '#e2d3a3', i: '#9c8a60', b: '#7a2a2a' });
    s.sprite(80, 255, ['....q', '...q.', '..q..', '.q...', 'kkk..', 'kKk..', 'kkk..'], { q: '#e2e8f0', k: '#1f2440', K: '#3a63e1' });
    P.candle(s, 51, 255, { radius: 40, intensity: 0.65 });
    woodPosts(s);
    torches(s, [58, 118]);
    return s;
  },

  // 6. Criar/editar exercício: a forja, com a fornalha acesa, a bigorna e as ferramentas.
  exerciseEditor() {
    const s = new Scene(505, { ambient: 0.4, tint: '#ffeede' });
    P.bricks(s, 0, 0, W - 1, FLOOR, { pal: ['#5e4238', '#563b32', '#69493d', '#4c342c'], mortar: '#281a16' });
    P.beam(s, 0, 9);
    P.slabs(s, 0, FLOOR, W - 1, H - 1, { size: 20, rh: 9, pal: ['#4a443e', '#423d37', '#524b44'], mortar: '#201d1a' });
    // the furnace and its chimney
    const stone = { pal: ['#6a6259', '#615950', '#746b61'], mortar: '#2e2a26' };
    P.bricks(s, 26, 10, 48, 190, { ...stone, bw: 12, bh: 7 });
    s.rect(26, 10, 1, 181, '#857b70'); s.rect(48, 10, 1, 181, '#3a3530');
    for (let k = 0; k < 14; k++) {
      const c = k % 7 === 6 ? stone.mortar : k % 7 === 0 ? '#857b70' : stone.pal[(k / 7) | 0];
      s.rect(26 - k, 190 + k, 23 + 2 * k, 1, c);
      if (k % 7 !== 6) for (let x = 20 + ((k / 7) | 0) * 6; x < 60; x += 12) if (x > 26 - k && x < 48 + k) s.px(x, 190 + k, stone.mortar);
      s.px(26 - k, 190 + k, '#857b70'); s.px(48 + k, 190 + k, '#3a3530');
    }
    P.bricks(s, 12, 204, 62, FLOOR - 1, { ...stone, bw: 12, bh: 7 });
    s.rect(12, 204, 1, FLOOR - 204, '#857b70'); s.rect(62, 204, 1, FLOOR - 204, '#3a3530');
    for (let y = 222; y < FLOOR; y++) for (let x = 24; x <= 50; x++) {
      const d = Math.hypot(x - 37, Math.max(0, 236 - y) * 1.05) / 13;
      if (d > 1.15) continue;
      if (d > 1) { s.px(x, y, '#8c8176'); continue; }
      const t = Math.hypot(x - 37, (FLOOR - 2 - y) * 0.8) / 24;
      s.px(x, y, ramp(['#ffe98a', '#ffc04a', '#ff8a2e', '#f54400', '#9c2a00', '#4a1400'], t, x, y), 1);
    }
    for (let x = 27; x <= 47; x += 4) s.rect(x, 246, 1, FLOOR - 246, '#2a1c12', 1);
    s.rect(24, 245, 27, 1, '#2a1c12', 1);
    s.light(37, 246, 70, 0.95, '#ff8a3a');
    for (const [x, y] of [[41, 214], [33, 208], [45, 200], [52, 216], [29, 196], [56, 228]]) s.px(x, y, s.r() < 0.5 ? '#ffc04a' : '#ff8a2e', 1);
    // coal, the anvil on its stump, the water bucket
    s.sprite(64, 250, ['....cc....', '..cCccc...', '.cccccCcc.', 'ccCccccccc', 'cccccccccc', 'cccccccccc', 'cccccccccc'], { c: '#2a2724', C: '#4a443e' });
    s.rect(88, 247, 14, 10, '#6b4b2e'); s.rect(88, 247, 14, 1, '#83603a'); s.rect(88, 247, 1, 10, '#83603a'); s.rect(100, 247, 2, 10, '#4d3520');
    s.sprite(83, 238, ['...hhhhhhhhhhhhhhhh.', 'aaaaaaaaaaaaaaaaaaaa', '.aaaaaaaaaaaaaaaaaa.', '.....aaaaaaaaaa.....', '......aaaaaaaa......', '......aaaaaaaa......', '.....aaaaaaaaaa.....', '...aaaaaaaaaaaaaa...', '...dddddddddddddd...'],
      { a: '#555a63', h: '#9aa0ad', d: '#33363d' });
    s.sprite(113, 245, ['i.......i', 'iwwwwwwwi', 'wWWWWWWWw', 'iiiiiiiii', 'wwwwwwwww', '.wwwwwww.', '.iiiiiii.', '.wwwwwww.', '..wwwww..'], { i: '#4a4640', w: '#6b4b2e', W: '#3a63e1' });
    s.rect(114, 253, 7, 4, '#6b4b2e'); s.shade(112, FLOOR, 11, 1, 0.6); s.shade(84, FLOOR, 20, 1, 0.6);
    // the tool rail
    s.rect(78, 196, 52, 2, '#4a4640'); s.rect(78, 196, 52, 1, '#6a655c');
    const tool = { i: '#555a63', I: '#9aa0ad', w: '#7a5533' };
    s.sprite(83, 198, ['iiiii', 'iIIIi', 'iiiii', '..w..', '..w..', '..w..', '..w..', '..w..', '..w..'], tool);
    s.sprite(96, 198, ['.i.i.', '.i.i.', '.i.i.', '..i..', '..I..', '.i.i.', '.i.i.', '.i.i.', 'i...i', 'i...i', 'i...i'], tool);
    s.sprite(108, 198, ['.iiiii.', 'iI...Ii', 'i.....i', 'i.....i', 'i.....i', 'iI...Ii', '.i...i.'], tool);
    s.sprite(121, 198, ['.iii.', 'iIIIi', 'iiiii', '..w..', '..w..', '..w..', '..w..'], tool);
    woodPosts(s);
    torches(s, [58]);
    P.torch(s, 140, 150);
    return s;
  },

  // 7. Todos os exercícios: o arsenal, prateleiras de equipamento do chão ao teto.
  catalogue() {
    const s = new Scene(606, { ambient: 0.4, tint: '#f4f0ff' });
    P.blocks(s, 0, 0, W - 1, FLOOR, { pal: ['#57524c', '#4f4a45', '#605b54', '#48443f'], mortar: '#26231f' });
    P.beam(s, 0, 9);
    for (let y = 44; y <= 244; y += 40) P.shelf(s, 12, 131, y);
    s.shade(7, 12, 130, 239, 0.68);             // the gear sits back, behind the small captions
    woodFloor(s);
    woodPosts(s);
    P.crate(s, 9, 257, 14, 13); P.crate(s, 25, 260, 11, 10);
    P.barrel(s, 120, 252, 13, 18);
    P.kettle(s, 106, 262); P.plates(s, 88, 270, 3);
    torches(s, [58, 136, 214], { radius: 42, intensity: 0.7 });
    return s;
  },

  // 8. Histórico (mochila): o acampamento à noite, com a barraca, a fogueira e a mochila.
  history() {
    const s = new Scene(707, { ambient: 0.5, tint: '#c9d2ff' });
    P.sky(s, 250, ['#0a0918', '#0d0c20', '#11102a', '#161434', '#1c183e', '#241c47', '#2d2150']);
    P.stars(s, 215, 170);
    P.moon(s, 116, 34, 9);
    P.cloud(s, 96, 46, 18, '#1b1738'); P.cloud(s, 34, 74, 20, '#17142f');
    P.ridge(s, 236, 62, 3, '#1b1736', { scale: 38, rim: '#2a2450' });
    P.ridge(s, 250, 36, 21, '#13112a', { scale: 22, rim: '#1d1a3c' });
    for (let x = -2; x < W + 4; x += 5 + ((s.r() * 4) | 0)) P.pine(s, x, 256, 12 + ((s.r() * 16) | 0), ['#0c0b1c', '#13112a', '#080714'], 1);
    // lit ground
    s.rect(0, 256, W, H - 256, '#3d4a34');
    for (let y = 256; y < H; y++) for (let x = 0; x < W; x++) {
      const t = s.r();
      if (t < 0.1) s.px(x, y, '#33402c'); else if (t < 0.16) s.px(x, y, '#49583e');
    }
    for (let x = 0; x < W; x += 1 + ((s.r() * 3) | 0)) { s.px(x, 255, '#3d4a34'); if (s.r() < 0.4) s.px(x, 254, '#49583e'); }
    for (let k = 0; k < 26; k++) {
      const x = s.r() * W, y = 260 + s.r() * 56;
      s.px(x, y, '#5a6b4a'); s.px(x + 1, y - 1, '#5a6b4a'); s.px(x - 1, y - 1, '#49583e');
    }
    // the tent
    for (let j = 0; j < 30; j++) {
      const half = Math.round((j + 1) * 0.72);
      for (let i = -half; i <= half; i++) {
        let c = i < 0 ? '#9a8660' : '#74653f';
        if (i === -half) c = '#b8a276';
        if (Math.abs(i) < (j - 10) * 0.28) c = '#1e1a14';
        else if (i < 0 && (i + j) % 7 === 0) c = '#8a7754';
        s.px(38 + i, 232 + j, c);
      }
    }
    s.rect(38, 228, 1, 5, '#6b4b2e'); s.rect(39, 228, 3, 2, '#f54400'); s.shade(16, 262, 46, 1, 0.65);
    // the backpack, the logs and the fire
    s.sprite(63, 252, ['..hhhhh..', '.rrrrrrr.', 'rrRRRRRrr', 'rRRRRRRRr', 'rRRyyyRRr', 'rRRRRRRRr', 'rRbbbbbRr', 'rRbbbbbRr', '.rrrrrrr.'],
      { h: '#6a655c', r: '#7a2a22', R: '#a84032', y: '#e0a030', b: '#8a3328' });
    s.shade(63, 261, 10, 1, 0.65);
    s.rect(106, 263, 20, 5, '#7a5533'); s.rect(106, 263, 20, 1, '#a07848'); s.rect(106, 267, 20, 1, '#3a2717');
    s.rect(105, 263, 3, 5, '#b89466'); s.px(106, 265, '#7a5533'); s.rect(113, 265, 5, 1, '#5a3d22'); s.rect(120, 264, 3, 1, '#5a3d22');
    s.shade(105, 268, 22, 1, 0.6);
    s.sprite(86, 268, ['.ssss..ssss.', 'ssSs.ll.sSss', '.lllllllllll', '..dllllllld.'], { s: '#6a655c', S: '#8f8a80', l: '#5a3d22', d: '#3a2717' });
    s.sprite(88, 259, P.FLAME_BIG, P.WARM_PAL, { emis: 'yor' });
    s.light(91, 264, 64, 1.0, '#ff9a4a');
    for (const [x, y] of [[90, 252], [94, 246], [87, 240], [93, 236], [96, 229]]) s.px(x, y, s.r() < 0.5 ? '#ffc04a' : '#ff8a2e', 1);
    // tall pines frame the sides, lit by the fire
    const tree = ['#35472f', '#5a7049', '#1f2b1e'];
    P.pine(s, 3, 262, 96, tree); P.pine(s, 139, 266, 112, tree); P.pine(s, 14, 258, 44, tree); P.pine(s, 130, 258, 52, tree);
    return s;
  },

  // 9. Configurações: a oficina, com engrenagens, canos e luz de cristal.
  settings() {
    const s = new Scene(808, { ambient: 0.4, tint: '#e8e4ff' });
    P.blocks(s, 0, 0, W - 1, 262, { rh: 16, wmin: 20, wmax: 34, pal: ['#4f4c5e', '#484556', '#575468'], mortar: '#211f2a', rivets: true });
    s.rect(0, 0, W, 5, '#33303d'); s.rect(0, 4, W, 1, '#5f5b70'); s.shade(0, 5, W, 2, 0.65);
    // floor grating
    s.rect(0, 262, W, H - 262, '#3a3846'); s.rect(0, 262, W, 1, '#6a6680');
    for (let y = 266; y < H; y += 4) s.rect(0, y, W, 1, '#24222d');
    for (let x = 3; x < W; x += 6) s.rect(x, 263, 1, H - 263, '#2c2a36');
    const brass = ['#8a6a34', '#c09a52', '#5c4520', '#1a1820'], steel = ['#5a5f6e', '#8a91a8', '#363a46', '#1a1820'];
    P.gear(s, 112, 232, 24, 14, steel, 0.02); P.gear(s, 78, 252, 12, 9, brass, 0.03); P.gear(s, 132, 196, 9, 8, brass, 0.06);
    P.gear(s, 54, 240, 7, 7, steel, 0.02);
    P.gear(s, 128, 38, 15, 10, brass, 0.01); P.gear(s, 106, 24, 8, 7, steel, 0.05);
    // pipes, a valve and a gauge
    P.vpipe(s, 1, 5, 261); P.vpipe(s, 138, 5, 261);
    P.hpipe(s, 6, 44, 214);
    s.rect(42, 214, 5, 48, '#5a5f6e'); s.rect(43, 214, 1, 48, '#8a91a8'); s.rect(46, 214, 1, 48, '#363a46'); s.rect(41, 213, 7, 3, '#363a46');
    s.sprite(20, 207, ['.rrrrr.', 'r..r..r', 'r..r..r', 'rrrRrrr', 'r..r..r', 'r..r..r', '.rrrrr.'], { r: '#a8322a', R: '#e2e8f0' });
    s.sprite(9, 190, ['..iiiii..', '.iwwwwwi.', 'iwwwnwwwi', 'iwwwnwwwi', 'iwwwNwwwi', 'iwwwwwwwi', 'iwwwwwwwi', '.iwwwwwi.', '..iiiii..'], { i: '#363a46', w: '#d8d4c4', n: '#a8322a', N: '#33303d' });
    s.rect(13, 199, 1, 15, '#5a5f6e');
    // the workbench
    s.rect(8, 246, 30, 3, '#83603a'); s.rect(8, 246, 30, 1, '#a07848'); s.rect(8, 249, 30, 1, '#4d3520');
    s.rect(10, 250, 3, 12, '#6b4b2e'); s.rect(33, 250, 3, 12, '#6b4b2e');
    s.sprite(14, 241, ['i.i....', 'iii....', '.i.....', '.i.....', '.i.....'], { i: '#8a91a8' });
    s.sprite(22, 242, ['hhh.', 'hhh.', '.w..', '.w..'], { h: '#5a5f6e', w: '#7a5533' });
    for (const [x, y] of [[3, 62], [140, 62], [3, 150], [140, 150]]) {
      s.sprite(x - 2, y, ['..i..', '.iii.', '.vVv.', 'vVWVv', 'vVWVv', '.vVv.', '..v..'], { i: '#363a46', v: '#7b3df0', V: '#b292ff', W: '#f1e9ff' }, { emis: 'vVW' });
      s.light(x, y + 4, 46, 0.78, '#9a6bff');
    }
    s.light(112, 232, 36, 0.3, '#ffb060');
    return s;
  },
};

export const meta = {
  splash: ['Abertura', 'Castelo ao luar'],
  home: ['Home', 'Taverna da guilda'],
  quests: ['Minhas quests', 'Salão da guilda'],
  workout: ['Treino ativo', 'Arena de treino'],
  questEditor: ['Criar / editar quest', 'Scriptorium'],
  exerciseEditor: ['Criar / editar exercício', 'Forja'],
  catalogue: ['Todos os exercícios', 'Arsenal'],
  history: ['Histórico (mochila)', 'Acampamento'],
  settings: ['Configurações', 'Oficina'],
};
