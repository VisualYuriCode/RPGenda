// The portraits of the heroes, as text: one character is one pixel on a 28x28 canvas.
//
// The style is the one of the first character of the app (the hooded figure of the Figma
// file, which is the first hero here, pixel for pixel): a bust, a thick dark line around
// every shape and flat tones. Each hero has a face of its own; the user picks the colour
// of the outfit, of the skin and of the hair.
//
//   .  nothing        K  the dark line
//   1 2 3 4  the outfit: highlight, light, the colour itself, shade
//   s d  the skin and its shade        H h  the hair and its shade
//   e E  the white and the pupil of an eye (they close in a blink)
//   W  white     R  red     Y  gold     G  glow (it pulses)
//
// A hero is a stack of parts, painted in order. `tool/rpgenda_heroes/preview.mjs` reads
// this file and writes a picture of every hero, to check the drawing without the app.

class RpgSpritePart {
  const RpgSpritePart(this.x, this.y, this.rows);
  final int x, y;
  final List<String> rows;
}

/// The side of the canvas, in pixels.
const rpgSpriteSize = 28;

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
  '3K......KK33333KK111111.....',
  '3K......KK3333K111111111....',
  '3........KKKK11111HHHHKH....',
  '3........KK11111HHHHHHHK....',
  '3........K1111HHHHHKHHHK....',
  '.3.......HHHHKHHKHHKKHHKH...',
  '.3....KssssHHKKKKKKKKKKKH...',
  '.......KsssHHKeEKssssEsKHss.',
  '........KssHHssssssssssHHs..',
  '.........KKHHssssssssssHH...',
  '.........KKHHsssdWWWsssHH...',
  '...K3333333KHHssdddKssHHK...',
  '...KKKKK3333KKKssssssKKKK...',
  '...KKKKKKK3333KKKKKKK33KK...',
  '....KKKKKKK33333KKKKKK33KK..',
  '..4444KKKKKK33333KKKKK334K..',
  '.4444422223K333333KKKK3334K.',
  '444332222222233333KKKK3334K.',
  '44333223222444444444333333.K',
]);

/// The cloak of the original, from the neck down: every other hero wears it.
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
}

const rpgHeroKinds = [
  RpgHeroKind(
    id: 'ladino',
    name: 'Ladino',
    motto: 'Rápido, silencioso e sempre um passo à frente.',
    parts: [_ladino],
    color: 0,
    skin: 6,
    hair: 5,
    eye: 0xFF9F831F,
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
  ),
  RpgHeroKind(
    id: 'barbaro',
    name: 'Bárbaro',
    motto: 'Carga alta, grito alto.',
    parts: [_body, _barbaro, _beardBig],
    color: 9,
    skin: 1,
    hair: 1,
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
  ),
  RpgHeroKind(
    id: 'bardo',
    name: 'Bardo',
    motto: 'Todo treino merece uma boa trilha.',
    parts: [_body, _bardo, _goatee],
    color: 6,
    skin: 3,
    hair: 0,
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
};
