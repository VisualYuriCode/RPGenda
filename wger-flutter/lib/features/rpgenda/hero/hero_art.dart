// The portraits of the heroes, as text: one character is one pixel on a 28x28 canvas.
//
// The style is the one of the first character of the app (the hooded figure of the Figma
// file, whose cloak every hero wears): a bust, a thick dark line around every shape and
// flat tones. Each hero has a face of its own; the user picks the colour of the outfit,
// of the skin and of the hair.
//
//   .  nothing        K  the dark line
//   1 2 3 4  the outfit: highlight, light, the colour itself, shade
//   s d  the skin and its shade        H h  the hair and its shade
//   e E  the white and the pupil of an eye (they close in a blink)
//   W  white     R  red     Y  gold     S  steel     G  glow (it pulses)
//
// A hero is a stack of parts, painted in order. Now and then it does something of its
// own (the mage's hat throws sparks, the barbarian roars): a list of frames, each one
// painted over the portrait for a moment. `tool/rpgenda_heroes/preview.mjs` reads
// this file and writes a picture of every hero, to check the drawing without the app.

class RpgSpritePart {
  const RpgSpritePart(this.x, this.y, this.rows);
  final int x, y;
  final List<String> rows;
}

/// The side of the canvas, in pixels.
const rpgSpriteSize = 28;

/// The hood is the one of the original character, pixel for pixel; under it the face was
/// redrawn as large as the others.
const _ladino = RpgSpritePart(0, 0, [
  '.......333333...............',
  '.....3333333333.............',
  '....3333333333333...........',
  '...3333333333333333.........',
  '..33KKK3K33333333333........',
  '..3KKKKKK333333333333.......',
  '.3KK..KK33333333333333......',
  '.3K....KKK33K333333333......',
  '3KK.....KKKK33333333333.....',
  '3K......KKK111111111111K....',
  '3K.......KKKKHHHHHHHHHHK....',
  '3........KKKKHHsHHHsHHHK....',
  '3........KKKKKKKsssKKKsK..s.',
  '3.........KKKseEssseEssKsss.',
  '.3........KKKssssdsssssKds..',
  '.3.........KKsssddsssssK....',
  '...........KKsssKWWWWKsK....',
  '...........KKssssKKKKssK....',
  '............KdsssssssdK.....',
  '.............KddsssddK......',
  '...K3333333KKKKKKKKKKKK.....',
]);

/// The cloak of the original character, from the neck down: every hero wears it.
const _body = RpgSpritePart(0, 21, [
  '...KKKKK3333KKKssssssKKKK...',
  '...KKKKKKK3333KKKKKKK33KK...',
  '....KKKKKKK33333KKKKKK33KK..',
  '..4444KKKKKK33333KKKKK334K..',
  '.4444422223K333333KKKK3334K.',
  '444332222222233333KKKK3334K.',
  '44333223222444444444333333.K',
]);

// ---------- the heads: what each class wears, and its face ----------

const _guerreiro = RpgSpritePart(0, 0, [
  '......RRR...................',
  '....RRRRRR...KKKKKK.........',
  '...RRRRRRRRKK111111KK.......',
  '...RRR.RRRK1111111111K......',
  '..RRR....K111111111112K.....',
  '..RR....K11111111111122K....',
  '..R....K1111111111112223K...',
  '.......K1111111122222333K...',
  '.......K2222222222233333K...',
  '.......KKKKKKKKKKKKKKKKKKK..',
  '.......K2333KssssssssssK3K..',
  '.......K2333KKKKKssKKKKK3K..',
  '.......K2333KseEssseEssK3K..',
  '.......K2333KssssssdsRsK3K..',
  '.......K2333KsssssddssRK3K..',
  '.......K233KsssssssssssK3K..',
  '........K33KssKKKKKKsssK3K..',
  '.........KKKdssssssssdKKK...',
  '...........KddssssssddK.....',
  '............KddddddddK......',
  '...K3333333KKKKKKKKKK.......',
]);

const _mago = RpgSpritePart(0, 0, [
  '....33......................',
  '....3333....................',
  '.....33333..................',
  '......33333333..............',
  '.......3333G33333...........',
  '.......333GGG333333.........',
  '.......3333G333333333.......',
  '.....44444444444444444......',
  '..11111111111111111111111...',
  '.1111111111111111111111111..',
  '..KKKKKKKKKKKKKKKKKKKKKKK...',
  '.........KHHKssssssssssKHHK.',
  '.........KHHKHHHHssHHHHKHHK.',
  '.........KHhKssEssssEssKhHK.',
  '.........KHhKdsssssdsssKhHK.',
  '.........KHhKssssdddsssKhHK.',
  '.........KHHHHHHHssHHHHHHHK.',
  '..........KHHHHHKKKKHHHHHK..',
  '..........KHHhHHHHHHHHhHHK..',
  '...........KHHHHhHHhHHHHK...',
  '...K3333333KHHHHHHHHHHHHK...',
]);

const _arqueira = RpgSpritePart(0, 0, [
  '............................',
  '............................',
  '...........KKKKKKKKK........',
  '.........KKHHHHHHHHHKK......',
  '.......KKHHHHHHHHHHHHHKK....',
  '......KHHHHHHHHHHHHHHHHHK...',
  '.....KHHHHHHhhHHHHHHHHHHHK..',
  '.....K3333333333333333333K..',
  '.....KHHHHHHHHHHHHHHHHHHHK..',
  '.....KHHHHHHHHhHHHHHsssHHK..',
  '.....KHHHHHHKHHHHssssssKHK..',
  '.....KHHHHHHKsKKKssKKKsKHK..',
  '.....KHHHHHHKseEssseEssKHK..',
  '.....KHHHHHHKseEssseEssKHK..',
  '.....KHHHHHHKsdsssdssdsKHK..',
  '.....KHHHHHHKssssddssssKHK..',
  '.....KHHHHHHKssKsssKsssKHK..',
  '.....KHHHHHHKsssKKKssssKHK..',
  '.....KHHHHHHHKssssssssKHHK..',
  '....KHHHHHHHHHKKKKKKKKHHHK..',
  '....KHHHHHHHHHHKssssKHHHHK..',
]);

const _cleriga = RpgSpritePart(0, 0, [
  '............................',
  '............................',
  '..........KKKKKKKKKK........',
  '........KK1111111111KK......',
  '......KK11111111111111K.....',
  '.....K11111111111111111K....',
  '....K1111111111111111111K...',
  '....K11111111111111111111K..',
  '....K111111KKKKKKKKKKKKK11K.',
  '....K111111KHHHHHHHHHHHK11K.',
  '....K111111KYYYYYGGYYYYK11K.',
  '....K111111KsssssssssssK11K.',
  '....K111211KsdddsssdddsK11K.',
  '....K112111KsssssssssssK11K.',
  '....K111111KsKKKsssKKKsK11K.',
  '....K111111KssssssdssssK11K.',
  '....K111121KsdsssddsssdK11K.',
  '....K111211KsssssssssssK11K.',
  '....K1111111KssKKKKsssK111K.',
  '....K11111111KsssssssK1111K.',
  '....K111111111KKKKKKK11111K.',
]);

const _barbaro = RpgSpritePart(0, 0, [
  '..11....................11..',
  '..111..................111..',
  '...111.....KKKKKK.....111...',
  '...1111..KK333333KK..1111...',
  '....1111K3333333333K1111....',
  '.....111K33313333333K111....',
  '......1K3331333333333K1.....',
  '......K33313333333333K......',
  '......K333333333333333K.....',
  '......K1111111111111111K....',
  '......KKKKKKKKKKKKKKKKKK....',
  '......KHHHHHKKKKssssKKKK....',
  '......KHHHHHKssKKssKKssK....',
  '......KHHHHHKseEsssseEsK....',
  '......KHHHHHKRRRRddRRRRK....',
  '......KHHHHHKssssddssssK....',
  '......KHHHHHHHHHHHHHHHHHK...',
  '......KHHhHHHHHKWWWWKHhHK...',
  '......KHHHHHhHHKRRRRKHHHK...',
  '.......KHHHHHHHHKKKKHHHHK...',
  '...K333KHHHhHHHHHHHHHhHHK...',
]);

const _necromante = RpgSpritePart(0, 0, [
  '............................',
  '...........KKKKKKKK.........',
  '.........KK44444444KK.......',
  '.......KK444444444444KK.....',
  '......K4444444444444444K....',
  '.....K444444444444444444K...',
  '....K44433333333333333333K..',
  '...K4443KKKKKKKKKKKKKKKK3K..',
  '...K443KKKKKKKKKKKKKKKKK3K..',
  '...K443KKKKKKssssssssssK3K..',
  '...K443KKKKKKssssssssssK3K..',
  '...K443KKKKKKsKKKssKKKsK3K..',
  '...K443KKKKKKsKGKssKGKsK3K..',
  '...K443KKKKKKdKKKssKKKdK3K..',
  '...K443KKKKKKddssKKssddK3K..',
  '...K443KKKKKKsdssssssdsK3K..',
  '...K443KKKKKKsdssssssdsK3K..',
  '...K443KKKKKKsKKKKKKKKsK3K..',
  '...K443KKKKKKKssssssssKK3K..',
  '...K4443KKKKKKKssssssKK33K..',
  '...K44433KKKKKKKKKKKKK333K..',
]);

const _bardo = RpgSpritePart(0, 0, [
  '............................',
  '..................RR........',
  '................RRRR........',
  '..............RRRR..........',
  '.........KKKKRRRKKK.........',
  '.......KK3333RR33333K.......',
  '......K333333R3333333K......',
  '.....K33333333333333333K....',
  '....K444444444444444444K....',
  '..K1111111111111111111111K..',
  '.K11111111111111111111111K..',
  '...KKKKKKKHHKssssssssssKHK..',
  '.........KHHKsKKKsssKKsKHK..',
  '.........KHHKseEsssKKKsKHK..',
  '.........KHHKsssssdssssKHK..',
  '.........KHHKHsssddsssHKHK..',
  '.........KHHKsHHHssHHHsKHK..',
  '.........KHHKssKWWWWKssKHK..',
  '.........KHHKsssKKKKsssKHK..',
  '.........KHHKKssHHHHssKKHK..',
  '...K3333333KKKKKHHHHKKK.....',
]);

// ---------- over the cloak: beards, hair and veils that reach the shoulders ----------

const _beardLong = RpgSpritePart(11, 21, [
  'KHHHhHHHHhHHK',
  'KHHHHHhHHHHHK',
  '.KHhHHHHHhHK.',
  '.KHHHHhHHHHK.',
  '..KHHHHHhHK..',
  '..KHhHHHHHK..',
  '...KHHHHHK...',
]);

const _beardBig = RpgSpritePart(8, 21, [
  'KHHHHHHHHHHHHHHK',
  'KHHhHHHHHHhHHHHK',
  '.KHHHHhHHHHHHHK.',
  '.KHhHHHHHHhHHHK.',
  '..KHHHHhHHHHHK..',
  '..KHhHHHHHHhHK..',
  '...KHHHHhHHHK...',
]);

const _hairLeft = RpgSpritePart(3, 21, [
  '.KHHHHHHHHHK',
  '.KHHHhHHHHK.',
  'KHHHHHHHHK..',
  'KHHhHHHHK...',
  'KHHHHHHK....',
  '.KHHHHK.....',
  '..KKKK......',
]);

const _hairRight = RpgSpritePart(20, 21, [
  'KHHHHK.',
  'KHHHhK.',
  '.KHHHHK',
  '.KHHHHK',
  '..KHHK.',
  '...KK..',
]);

const _veilLeft = RpgSpritePart(3, 21, [
  '.K111111111K',
  '.K11211111K.',
  'K111111111K.',
  'K11121111K..',
  'K11111111K..',
  'K1111111K...',
  'K1111111K...',
]);

const _veilRight = RpgSpritePart(20, 21, [
  'K11111K.',
  'K111211K',
  '.K11111K',
  '.K11111K',
  '..K1111K',
  '..K1211K',
  '...K111K',
]);

const _goatee = RpgSpritePart(16, 21, [
  'KHHK',
  '.KK.',
]);

// ---------- what each hero does now and then ----------

/// One step of a flourish: what is painted over the portrait for a moment. [dx] pushes
/// the head that many pixels to the side.
class RpgHeroFrame {
  const RpgHeroFrame(this.parts, {this.dx = 0});
  final List<RpgSpritePart> parts;
  final int dx;
}

const _glint = ['.W.', 'WWW', '.W.'];
const _glintBig = ['..W..', '..W..', 'WWWWW', '..W..', '..W..'];
const _coin = ['YW', 'YY'];
const _coinEdge = ['Y', 'Y'];
const _swordLow = ['..KK..', '.KWSK.', '.KWSK.', '.KWSK.'];
const _swordMid = ['..KK..', '.KWSK.', '.KWSK.', '.KWSK.', '.KWSK.', '.KWSK.', '.KWSK.', '.KWSK.'];
const _sword = [
  '..KK..',
  '.KWSK.',
  '.KWSK.',
  '.KWSK.',
  '.KWSK.',
  '.KWSK.',
  '.KWSK.',
  '.KWSK.',
  '.KWSK.',
  '.KWSK.',
  'KYYYYK',
  '.KYYK.',
];
const _spark = ['G'];
const _starBurst = ['..G..', '..W..', 'GWWWG', '..W..', '..G..'];
const _arrow = ['RR......', '.RYYYYWW'];
const _wink = ['ss', 'KK'];
const _haloSeed = ['GGGG'];
const _halo = ['.GGGGGGGG.', 'G........G'];
const _eyeOpen = ['KKK', 'eEe'];
const _roar = ['KKKKKKKK', 'KWWWWWWK', 'KRRRRRRK', 'KRRRRRRK', 'KKKKKKKK'];
const _squint = ['KK'];
const _shoutLeft = ['W.', '.W', '..', 'WW', '..', '.W', 'W.'];
const _shoutRight = ['.W', 'W.', '..', 'WW', '..', 'W.', '.W'];
const _flare = ['GGG', 'GWG', 'GGG'];
const _wispA = ['.G', 'GG', 'G.'];
const _wispB = ['G.', 'GG', '.G'];
const _note = ['.WW', '.W.', 'WW.', 'WW.'];
const _noteGold = ['.YY', '.Y.', 'YY.', 'YY.'];

/// Tosses a coin.
const _ladinoAct = [
  RpgHeroFrame([RpgSpritePart(26, 17, _coin)]),
  RpgHeroFrame([RpgSpritePart(26, 12, _coinEdge)]),
  RpgHeroFrame([RpgSpritePart(26, 8, _coin)]),
  RpgHeroFrame([RpgSpritePart(26, 4, _coinEdge)]),
  RpgHeroFrame([RpgSpritePart(26, 1, _coin)]),
  RpgHeroFrame([RpgSpritePart(25, 0, _glint)]),
  RpgHeroFrame([RpgSpritePart(26, 1, _coin)]),
  RpgHeroFrame([RpgSpritePart(26, 4, _coinEdge)]),
  RpgHeroFrame([RpgSpritePart(26, 8, _coin)]),
  RpgHeroFrame([RpgSpritePart(26, 12, _coinEdge)]),
  RpgHeroFrame([RpgSpritePart(26, 17, _coin)]),
];

/// Raises the sword, and it gleams.
const _guerreiroAct = [
  RpgHeroFrame([RpgSpritePart(1, 16, _swordLow)]),
  RpgHeroFrame([RpgSpritePart(1, 12, _swordMid)]),
  RpgHeroFrame([RpgSpritePart(1, 8, _sword)]),
  RpgHeroFrame([RpgSpritePart(1, 8, _sword), RpgSpritePart(2, 7, _glint)]),
  RpgHeroFrame([RpgSpritePart(1, 8, _sword), RpgSpritePart(1, 6, _glintBig)]),
  RpgHeroFrame([RpgSpritePart(1, 8, _sword), RpgSpritePart(2, 7, _glint)]),
  RpgHeroFrame([RpgSpritePart(1, 8, _sword)]),
  RpgHeroFrame([RpgSpritePart(1, 8, _sword), RpgSpritePart(2, 11, _glint)]),
  RpgHeroFrame([RpgSpritePart(1, 8, _sword), RpgSpritePart(2, 14, _glint)]),
  RpgHeroFrame([RpgSpritePart(1, 8, _sword)]),
  RpgHeroFrame([RpgSpritePart(1, 12, _swordMid)]),
  RpgHeroFrame([RpgSpritePart(1, 16, _swordLow)]),
];

/// The star of the hat bursts into sparks.
const _magoAct = [
  RpgHeroFrame([RpgSpritePart(9, 3, _starBurst)]),
  RpgHeroFrame([
    RpgSpritePart(9, 3, _starBurst),
    RpgSpritePart(14, 3, _spark),
    RpgSpritePart(19, 4, _spark),
    RpgSpritePart(5, 3, _spark),
  ]),
  RpgHeroFrame([
    RpgSpritePart(9, 3, _starBurst),
    RpgSpritePart(16, 2, _spark),
    RpgSpritePart(21, 4, _spark),
    RpgSpritePart(4, 2, _spark),
  ]),
  RpgHeroFrame([
    RpgSpritePart(9, 3, _starBurst),
    RpgSpritePart(18, 1, _spark),
    RpgSpritePart(23, 5, _spark),
    RpgSpritePart(2, 3, _spark),
  ]),
  RpgHeroFrame([
    RpgSpritePart(9, 3, _starBurst),
    RpgSpritePart(20, 0, _spark),
    RpgSpritePart(25, 7, _spark),
    RpgSpritePart(1, 5, _spark),
    RpgSpritePart(14, 3, _spark),
    RpgSpritePart(19, 4, _spark),
    RpgSpritePart(5, 3, _spark),
  ]),
  RpgHeroFrame([
    RpgSpritePart(16, 2, _spark),
    RpgSpritePart(21, 4, _spark),
    RpgSpritePart(4, 2, _spark),
  ]),
  RpgHeroFrame([
    RpgSpritePart(18, 1, _spark),
    RpgSpritePart(23, 5, _spark),
    RpgSpritePart(2, 3, _spark),
  ]),
  RpgHeroFrame([
    RpgSpritePart(20, 0, _spark),
    RpgSpritePart(25, 7, _spark),
    RpgSpritePart(1, 5, _spark),
  ]),
];

/// An arrow flies over her head, and she winks.
const _arqueiraAct = [
  RpgHeroFrame([RpgSpritePart(0, 0, _arrow)]),
  RpgHeroFrame([RpgSpritePart(5, 0, _arrow)]),
  RpgHeroFrame([RpgSpritePart(10, 0, _arrow)]),
  RpgHeroFrame([RpgSpritePart(15, 0, _arrow)]),
  RpgHeroFrame([RpgSpritePart(20, 0, _arrow)]),
  RpgHeroFrame([]),
  RpgHeroFrame([RpgSpritePart(19, 12, _wink)]),
  RpgHeroFrame([RpgSpritePart(19, 12, _wink)]),
  RpgHeroFrame([RpgSpritePart(19, 12, _wink)]),
  RpgHeroFrame([RpgSpritePart(19, 12, _wink)]),
  RpgHeroFrame([RpgSpritePart(19, 12, _wink)]),
];

/// Opens her eyes under a halo.
const _clerigaAct = [
  RpgHeroFrame([RpgSpritePart(13, 0, _haloSeed)]),
  RpgHeroFrame([RpgSpritePart(10, 0, _halo)]),
  RpgHeroFrame([
    RpgSpritePart(10, 0, _halo),
    RpgSpritePart(13, 13, _eyeOpen),
    RpgSpritePart(19, 13, _eyeOpen),
  ]),
  RpgHeroFrame([
    RpgSpritePart(10, 0, _halo),
    RpgSpritePart(13, 13, _eyeOpen),
    RpgSpritePart(19, 13, _eyeOpen),
    RpgSpritePart(22, 2, _spark),
    RpgSpritePart(4, 4, _spark),
    RpgSpritePart(26, 6, _spark),
  ]),
  RpgHeroFrame([
    RpgSpritePart(10, 0, _halo),
    RpgSpritePart(13, 13, _eyeOpen),
    RpgSpritePart(19, 13, _eyeOpen),
    RpgSpritePart(6, 2, _spark),
    RpgSpritePart(24, 4, _spark),
    RpgSpritePart(2, 7, _spark),
  ]),
  RpgHeroFrame([
    RpgSpritePart(10, 0, _halo),
    RpgSpritePart(13, 13, _eyeOpen),
    RpgSpritePart(19, 13, _eyeOpen),
    RpgSpritePart(22, 2, _spark),
    RpgSpritePart(4, 4, _spark),
    RpgSpritePart(26, 6, _spark),
  ]),
  RpgHeroFrame([
    RpgSpritePart(10, 0, _halo),
    RpgSpritePart(13, 13, _eyeOpen),
    RpgSpritePart(19, 13, _eyeOpen),
    RpgSpritePart(6, 2, _spark),
    RpgSpritePart(24, 4, _spark),
    RpgSpritePart(2, 7, _spark),
  ]),
  RpgHeroFrame([
    RpgSpritePart(10, 0, _halo),
    RpgSpritePart(13, 13, _eyeOpen),
    RpgSpritePart(19, 13, _eyeOpen),
    RpgSpritePart(22, 2, _spark),
    RpgSpritePart(4, 4, _spark),
    RpgSpritePart(26, 6, _spark),
  ]),
  RpgHeroFrame([
    RpgSpritePart(10, 0, _halo),
    RpgSpritePart(13, 13, _eyeOpen),
    RpgSpritePart(19, 13, _eyeOpen),
  ]),
  RpgHeroFrame([RpgSpritePart(10, 0, _halo)]),
  RpgHeroFrame([RpgSpritePart(13, 0, _haloSeed)]),
];

/// Roars, shaking his head.
const _barbaroAct = [
  RpgHeroFrame([
    RpgSpritePart(14, 16, _roar),
    RpgSpritePart(14, 13, _squint),
    RpgSpritePart(20, 13, _squint),
  ]),
  RpgHeroFrame([
    RpgSpritePart(14, 16, _roar),
    RpgSpritePart(14, 13, _squint),
    RpgSpritePart(20, 13, _squint),
    RpgSpritePart(1, 11, _shoutLeft),
    RpgSpritePart(25, 11, _shoutRight),
  ], dx: 1),
  RpgHeroFrame([
    RpgSpritePart(14, 16, _roar),
    RpgSpritePart(14, 13, _squint),
    RpgSpritePart(20, 13, _squint),
  ], dx: -1),
  RpgHeroFrame([
    RpgSpritePart(14, 16, _roar),
    RpgSpritePart(14, 13, _squint),
    RpgSpritePart(20, 13, _squint),
    RpgSpritePart(1, 11, _shoutLeft),
    RpgSpritePart(25, 11, _shoutRight),
  ], dx: 1),
  RpgHeroFrame([
    RpgSpritePart(14, 16, _roar),
    RpgSpritePart(14, 13, _squint),
    RpgSpritePart(20, 13, _squint),
  ], dx: -1),
  RpgHeroFrame([
    RpgSpritePart(14, 16, _roar),
    RpgSpritePart(14, 13, _squint),
    RpgSpritePart(20, 13, _squint),
    RpgSpritePart(1, 11, _shoutLeft),
    RpgSpritePart(25, 11, _shoutRight),
  ], dx: 1),
  RpgHeroFrame([
    RpgSpritePart(14, 16, _roar),
    RpgSpritePart(14, 13, _squint),
    RpgSpritePart(20, 13, _squint),
  ], dx: -1),
  RpgHeroFrame([
    RpgSpritePart(14, 16, _roar),
    RpgSpritePart(14, 13, _squint),
    RpgSpritePart(20, 13, _squint),
    RpgSpritePart(1, 11, _shoutLeft),
    RpgSpritePart(25, 11, _shoutRight),
  ], dx: 1),
  RpgHeroFrame([
    RpgSpritePart(14, 16, _roar),
    RpgSpritePart(14, 13, _squint),
    RpgSpritePart(20, 13, _squint),
  ], dx: -1),
  RpgHeroFrame([
    RpgSpritePart(14, 16, _roar),
    RpgSpritePart(14, 13, _squint),
    RpgSpritePart(20, 13, _squint),
  ]),
];

/// The eyes flare and souls rise beside him.
const _necromanteAct = [
  RpgHeroFrame([RpgSpritePart(14, 11, _flare), RpgSpritePart(19, 11, _flare)]),
  RpgHeroFrame([
    RpgSpritePart(14, 11, _flare),
    RpgSpritePart(19, 11, _flare),
    RpgSpritePart(0, 16, _wispA),
  ]),
  RpgHeroFrame([
    RpgSpritePart(14, 11, _flare),
    RpgSpritePart(19, 11, _flare),
    RpgSpritePart(0, 13, _wispB),
    RpgSpritePart(26, 16, _wispA),
  ]),
  RpgHeroFrame([
    RpgSpritePart(14, 11, _flare),
    RpgSpritePart(19, 11, _flare),
    RpgSpritePart(0, 10, _wispA),
    RpgSpritePart(26, 13, _wispB),
  ]),
  RpgHeroFrame([
    RpgSpritePart(14, 11, _flare),
    RpgSpritePart(19, 11, _flare),
    RpgSpritePart(0, 7, _wispB),
    RpgSpritePart(26, 10, _wispA),
    RpgSpritePart(0, 16, _wispA),
  ]),
  RpgHeroFrame([
    RpgSpritePart(14, 11, _flare),
    RpgSpritePart(19, 11, _flare),
    RpgSpritePart(0, 4, _wispA),
    RpgSpritePart(26, 7, _wispB),
    RpgSpritePart(0, 13, _wispB),
    RpgSpritePart(26, 16, _wispA),
  ]),
  RpgHeroFrame([
    RpgSpritePart(14, 11, _flare),
    RpgSpritePart(19, 11, _flare),
    RpgSpritePart(0, 1, _wispB),
    RpgSpritePart(26, 4, _wispA),
    RpgSpritePart(0, 10, _wispA),
    RpgSpritePart(26, 13, _wispB),
  ]),
  RpgHeroFrame([
    RpgSpritePart(26, 1, _wispB),
    RpgSpritePart(0, 7, _wispB),
    RpgSpritePart(26, 10, _wispA),
  ]),
  RpgHeroFrame([RpgSpritePart(0, 4, _wispA), RpgSpritePart(26, 7, _wispB)]),
  RpgHeroFrame([RpgSpritePart(0, 1, _wispB), RpgSpritePart(26, 4, _wispA)]),
  RpgHeroFrame([RpgSpritePart(26, 1, _wispB)]),
];

/// Notes float up from his song.
const _bardoAct = [
  RpgHeroFrame([RpgSpritePart(5, 15, _note)]),
  RpgHeroFrame([RpgSpritePart(3, 12, _note)]),
  RpgHeroFrame([RpgSpritePart(4, 9, _note), RpgSpritePart(21, 6, _noteGold)]),
  RpgHeroFrame([RpgSpritePart(2, 6, _note), RpgSpritePart(23, 3, _noteGold)]),
  RpgHeroFrame([
    RpgSpritePart(3, 3, _note),
    RpgSpritePart(22, 0, _noteGold),
    RpgSpritePart(5, 15, _noteGold),
  ]),
  RpgHeroFrame([RpgSpritePart(1, 0, _note), RpgSpritePart(3, 12, _noteGold)]),
  RpgHeroFrame([RpgSpritePart(4, 9, _noteGold), RpgSpritePart(21, 6, _note)]),
  RpgHeroFrame([RpgSpritePart(2, 6, _noteGold), RpgSpritePart(23, 3, _note)]),
  RpgHeroFrame([RpgSpritePart(3, 3, _noteGold), RpgSpritePart(22, 0, _note)]),
  RpgHeroFrame([RpgSpritePart(1, 0, _noteGold)]),
];

// ---------- the heroes ----------

/// A class the user can play as. [color], [skin] and [hair] are what it starts with:
/// indexes into [rpgHeroColors], [rpgHeroSkins] and [rpgHeroHairs].
class RpgHeroKind {
  const RpgHeroKind({
    required this.id,
    required this.name,
    required this.motto,
    required this.parts,
    required this.color,
    required this.skin,
    required this.hair,
    this.showsHair = true,
    this.eye = 0xFF2A1A12,
    this.glow = const [0xFFBFF6FF, 0xFF4FD2FF],
    this.act = const [],
    this.actTick = 100,
  });
  final String id;
  final String name;
  final String motto;
  final List<RpgSpritePart> parts;
  final int color, skin, hair;

  /// False for the classes whose hair is all under a helmet or a hood.
  final bool showsHair;

  /// The colour of the pupils.
  final int eye;

  /// The bright and the dim colour of what glows.
  final List<int> glow;

  /// What it does now and then, and how many milliseconds each frame of it lasts.
  final List<RpgHeroFrame> act;
  final int actTick;
}

const rpgHeroKinds = [
  RpgHeroKind(
    id: 'ladino',
    name: 'Ladino',
    motto: 'Rápido, silencioso e sempre um passo à frente.',
    parts: [_body, _ladino],
    color: 0,
    skin: 6,
    hair: 5,
    eye: 0xFF9F831F,
    act: _ladinoAct,
  ),
  RpgHeroKind(
    id: 'guerreiro',
    name: 'Guerreiro',
    motto: 'Aço na mão e nenhuma série pela metade.',
    parts: [_body, _guerreiro],
    color: 1,
    skin: 2,
    hair: 0,
    showsHair: false,
    act: _guerreiroAct,
  ),
  RpgHeroKind(
    id: 'mago',
    name: 'Mago',
    motto: 'Conhece o feitiço certo para cada músculo.',
    parts: [_body, _mago, _beardLong],
    color: 2,
    skin: 0,
    hair: 4,
    eye: 0xFF27408C,
    act: _magoAct,
  ),
  RpgHeroKind(
    id: 'arqueira',
    name: 'Arqueira',
    motto: 'Mira no objetivo e não erra o treino.',
    parts: [_body, _arqueira, _hairLeft, _hairRight],
    color: 5,
    skin: 1,
    hair: 2,
    eye: 0xFF1F5A34,
    act: _arqueiraAct,
  ),
  RpgHeroKind(
    id: 'cleriga',
    name: 'Clériga',
    motto: 'Cura o cansaço e abençoa a constância.',
    parts: [_body, _cleriga, _veilLeft, _veilRight],
    color: 4,
    skin: 4,
    hair: 0,
    glow: [0xFFFFFFFF, 0xFFFFD23E],
    act: _clerigaAct,
    actTick: 200,
  ),
  RpgHeroKind(
    id: 'barbaro',
    name: 'Bárbaro',
    motto: 'Carga alta, grito alto.',
    parts: [_body, _barbaro, _beardBig],
    color: 9,
    skin: 1,
    hair: 1,
    act: _barbaroAct,
  ),
  RpgHeroKind(
    id: 'necromante',
    name: 'Necromante',
    motto: 'Levanta até o treino que você tinha enterrado.',
    parts: [_body, _necromante],
    color: 3,
    skin: 7,
    hair: 0,
    showsHair: false,
    glow: [0xFFD6FFB0, 0xFF6FE043],
    act: _necromanteAct,
  ),
  RpgHeroKind(
    id: 'bardo',
    name: 'Bardo',
    motto: 'Todo treino merece uma boa trilha.',
    parts: [_body, _bardo, _goatee],
    color: 6,
    skin: 3,
    hair: 0,
    act: _bardoAct,
    actTick: 200,
  ),
];

/// The colours an outfit can be, each as four tones: highlight, light, the colour itself
/// and its shade. The first is the green of the original character.
const rpgHeroColors = [
  (name: 'Musgo', tones: [0xFFDAF1A3, 0xFFD0DF7A, 0xFFA4B833, 0xFF3A5F33]),
  (name: 'Rubi', tones: [0xFFFFD9C7, 0xFFF7AE94, 0xFFD9473A, 0xFF6E1F2B]),
  (name: 'Safira', tones: [0xFFD6E9FF, 0xFFA9CBF7, 0xFF4A7BE0, 0xFF22306E]),
  (name: 'Ametista', tones: [0xFFEEDDFF, 0xFFCFB3F7, 0xFF8A52E0, 0xFF3B2470]),
  (name: 'Âmbar', tones: [0xFFFFF2B8, 0xFFF7DB7C, 0xFFE0A030, 0xFF6E4A1A]),
  (name: 'Turquesa', tones: [0xFFD4FFF2, 0xFFA4EEDB, 0xFF30B0A0, 0xFF1A5A5A]),
  (name: 'Rosa', tones: [0xFFFFDDEE, 0xFFF7ACD2, 0xFFE0559B, 0xFF6E2450]),
  (name: 'Prata', tones: [0xFFF6F6FA, 0xFFDADAE6, 0xFF9AA0B8, 0xFF3E4258]),
  (name: 'Sombra', tones: [0xFFCFCADB, 0xFFABA5BD, 0xFF5F5878, 0xFF28243A]),
  (name: 'Cobre', tones: [0xFFFFE3BF, 0xFFF9C48E, 0xFFE87830, 0xFF70351A]),
];

/// The skins, each with its shade. Goblin is the skin of the original character.
const rpgHeroSkins = [
  (name: 'Clara', main: 0xFFF6D3B3, shade: 0xFFD9A27E),
  (name: 'Pêssego', main: 0xFFEDBE94, shade: 0xFFC98F66),
  (name: 'Dourada', main: 0xFFD9A066, shade: 0xFFB0733F),
  (name: 'Morena', main: 0xFFB9794A, shade: 0xFF8A5230),
  (name: 'Escura', main: 0xFF8A5A3A, shade: 0xFF5E3A24),
  (name: 'Retinta', main: 0xFF5C3A28, shade: 0xFF3A2318),
  (name: 'Goblin', main: 0xFFD0DF7A, shade: 0xFFA4B833),
  (name: 'Pálida', main: 0xFFD5DCE0, shade: 0xFF9AA9B5),
];

/// The colours of hair and beard, each with its shade.
const rpgHeroHairs = [
  (name: 'Preto', main: 0xFF2B2633, shade: 0xFF15121C),
  (name: 'Castanho', main: 0xFF6B4226, shade: 0xFF432614),
  (name: 'Ruivo', main: 0xFFC2511F, shade: 0xFF8A3212),
  (name: 'Loiro', main: 0xFFE8C25A, shade: 0xFFB78A2C),
  (name: 'Branco', main: 0xFFF2F2F7, shade: 0xFFB9BCCB),
  (name: 'Musgo', main: 0xFF3A5F33, shade: 0xFF244024),
  (name: 'Azul', main: 0xFF3F6FD9, shade: 0xFF274394),
  (name: 'Rosa', main: 0xFFE0559B, shade: 0xFF9C2F68),
];

/// The colours that are the same for everyone.
const rpgHeroFixedColors = <String, int>{
  'K': 0xFF00000F,
  'e': 0xFFFFFFFF,
  'W': 0xFFFFFFFF,
  'R': 0xFFE61B0D,
  'Y': 0xFFF2C14E,
  'S': 0xFFAEB7C7,
};
