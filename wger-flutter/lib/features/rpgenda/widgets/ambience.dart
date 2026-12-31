import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wger/features/rpgenda/hero/hero_sprite.dart';
import 'package:wger/features/rpgenda/widgets/background.dart';

/// What moves in a backdrop: flames that flicker and throw sparks in all of them, and in
/// each one the life of its place (bats leaving the castle, a rat crossing the tavern, a
/// spider coming down from the beam, fireflies at the camp, a leak in the arena, the gears
/// of the workshop). It is painted on the same 144x320 pixel grid as the picture under it
/// (`tool/rpgenda_backgrounds/scenes.mjs` has the coordinates), and only adds pixels
/// over it.
class RpgAmbience extends ConsumerStatefulWidget {
  const RpgAmbience(this.backdrop, {super.key});
  final RpgBackdrop backdrop;
  @override
  ConsumerState<RpgAmbience> createState() => _RpgAmbienceState();
}

class _RpgAmbienceState extends ConsumerState<RpgAmbience> with SingleTickerProviderStateMixin {
  /// Seconds since the screen opened.
  late final _time = AnimationController.unbounded(vsync: this);

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final on = rpgMotionOn(context, ref);
    if (on && !_time.isAnimating) {
      _time.repeat(min: 0, max: 3600, period: const Duration(hours: 1));
    } else if (!on && _time.isAnimating) {
      _time.stop();
    }
    if (!on) {
      return const SizedBox.shrink();
    }
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _AmbiencePainter(widget.backdrop, _time),
          size: Size.infinite,
        ),
      ),
    );
  }
}

enum _Fire {
  warm(Color(0xFFFFE07A), Color(0xFFFF9A2E), Color(0xFFF54400), Color(0xFFFFB060)),
  cold(Color(0xFFE4F0FF), Color(0xFF7FA9FF), Color(0xFF3A63E1), Color(0xFF6F96FF)),
  violet(Color(0xFFF1E9FF), Color(0xFFB292FF), Color(0xFF7B3DF0), Color(0xFF9A6BFF));

  const _Fire(this.hot, this.mid, this.low, this.glow);
  final Color hot, mid, low, glow;
}

/// A light source: `x` is its centre and `y` the top of its flame. `sparks` rise from it,
/// `reach` pixels high.
typedef _Flame = ({int x, int y, _Fire fire, int sparks, int reach, bool big});

_Flame _torch(int x, int y, [_Fire fire = _Fire.warm]) =>
    (x: x, y: y, fire: fire, sparks: 2, reach: 26, big: false);
_Flame _small(int x, int y) => (x: x, y: y, fire: _Fire.warm, sparks: 0, reach: 0, big: false);
List<_Flame> _walls(List<int> ys, [_Fire fire = _Fire.warm]) => [
  for (final y in ys) ...[_torch(3, y, fire), _torch(140, y, fire)],
];

final _flames = <RpgBackdrop, List<_Flame>>{
  RpgBackdrop.home: [
    ..._walls([34, 172]),
    _small(15, 247),
    _small(125, 239),
  ],
  RpgBackdrop.quests: [
    ..._walls([58, 118]),
    _small(16, 252),
  ],
  RpgBackdrop.workout: _walls([62, 176], _Fire.cold),
  RpgBackdrop.questEditor: [
    ..._walls([58, 118]),
    _small(52, 255),
  ],
  RpgBackdrop.exerciseEditor: [
    ..._walls([58]),
    _torch(140, 150),
    // The forge.
    (x: 37, y: 236, fire: _Fire.warm, sparks: 9, reach: 64, big: true),
  ],
  RpgBackdrop.catalogue: _walls([58, 136, 214]),
  // The camp fire.
  RpgBackdrop.history: [(x: 91, y: 259, fire: _Fire.warm, sparks: 8, reach: 58, big: true)],
  RpgBackdrop.settings: [
    for (final y in [62, 150]) ...[
      (x: 3, y: y, fire: _Fire.violet, sparks: 2, reach: 22, big: false),
      (x: 140, y: y, fire: _Fire.violet, sparks: 2, reach: 22, big: false),
    ],
  ],
};

/// The lit windows of the castle on the opening screen.
const _windows = [
  (48, 220), (93, 216), (71, 210), (62, 230), (80, 230), //
  (71, 238), (36, 242), (107, 238), (50, 254), (92, 254),
];

/// Paints a rectangle of the scene's pixels: x, y, colour, and optionally width and height.
typedef _Px = void Function(num x, num y, Color color, [int w, int h]);

const _warmDust = Color(0xFFFFD9A0);
const _coldDust = Color(0xFFBFD4FF);

/// The gears of the workshop: centre, radius, which way each turns, and whether it is brass.
const _gearWheels = [
  (112, 232, 24, 1, false), (78, 252, 12, -1, true), (54, 240, 7, 1, false), //
  (132, 196, 9, -1, true), (128, 38, 15, 1, true), (106, 24, 8, -1, false),
];

class _AmbiencePainter extends CustomPainter {
  _AmbiencePainter(this.backdrop, this.time) : super(repaint: time);
  final RpgBackdrop backdrop;
  final Animation<double> time;

  static const _w = 144.0, _h = 320.0;

  /// A number in [0, 1) that is always the same for the same [seed].
  static double _noise(int seed) {
    var x = (seed * 0x9E3779B1) & 0xFFFFFFFF;
    x = ((x ^ (x >> 15)) * 0x85EBCA6B) & 0xFFFFFFFF;
    x = ((x ^ (x >> 13)) * 0xC2B2AE35) & 0xFFFFFFFF;
    return ((x ^ (x >> 16)) & 0xFFFFFF) / 0x1000000;
  }

  @override
  void paint(Canvas canvas, Size size) {
    // The picture covers a column of at most 500 px, centred (see RpgBackground).
    final width = math.min(size.width, 500.0);
    final scale = math.max(width / _w, size.height / _h);
    final left = (size.width - _w * scale) / 2, top = (size.height - _h * scale) / 2;
    canvas.clipRect(Rect.fromLTWH((size.width - width) / 2, 0, width, size.height));
    final paint = Paint()..isAntiAlias = false;
    void px(num x, num y, Color color, [int w = 1, int h = 1]) => canvas.drawRect(
      Rect.fromLTRB(
        (left + x.floor() * scale).floorToDouble(),
        (top + y.floor() * scale).floorToDouble(),
        (left + (x.floor() + w) * scale).ceilToDouble(),
        (top + (y.floor() + h) * scale).ceilToDouble(),
      ),
      paint..color = color,
    );

    final t = time.value;
    switch (backdrop) {
      case RpgBackdrop.splash:
        _stars(px, t, depth: 180, moon: (106, 56, 13));
        _shootingStar(px, t, depth: 150);
        _castleWindows(px, t);
        _bats(px, t);
      case RpgBackdrop.history:
        _stars(px, t, depth: 190, moon: (116, 34, 9));
        _shootingStar(px, t, depth: 170);
        _fireflies(px, t);
      case RpgBackdrop.home:
        _motes(px, t, _warmDust);
        _spider(px, t, x: 131, drop: 40);
        _rat(px, t, floor: 265);
      case RpgBackdrop.quests:
        _motes(px, t, _warmDust);
        _spider(px, t, x: 12, drop: 38, every: 23);
      case RpgBackdrop.workout:
        _motes(px, t, _coldDust, count: 7);
        _drips(px, t);
      case RpgBackdrop.questEditor:
        _motes(px, t, _warmDust);
        _moth(px, t);
      case RpgBackdrop.exerciseEditor:
        _coals(px, t);
        _motes(px, t, const Color(0xFFFFB060), count: 8, top: 120);
      case RpgBackdrop.catalogue:
        _motes(px, t, _warmDust, count: 7);
        _glints(px, t);
        _rat(px, t, floor: 266, every: 19);
      case RpgBackdrop.settings:
        _gears(px, t);
        _steam(px, t);
    }
    final flames = _flames[backdrop] ?? const <_Flame>[];
    for (var i = 0; i < flames.length; i++) {
      _flame(canvas, px, flames[i], i, t, left, top, scale);
    }
  }

  void _flame(
    Canvas canvas,
    _Px px,
    _Flame f,
    int index,
    double t,
    double left,
    double top,
    double scale,
  ) {
    // Eight steps a second, each flame on its own beat.
    final step = (t * 8 + index * 3.7).floor();
    final flicker = _noise(step * 31 + index);

    // The light it throws breathes with the flame.
    final radius = (f.big ? 30 : 16) * scale;
    final centre = Offset(left + (f.x + 0.5) * scale, top + (f.y + (f.big ? 6 : 4)) * scale);
    canvas.drawCircle(
      centre,
      radius,
      Paint()
        ..blendMode = BlendMode.plus
        ..shader = RadialGradient(
          colors: [
            f.fire.glow.withValues(alpha: 0.05 + 0.07 * flicker),
            const Color(0x00000000),
          ],
        ).createShader(Rect.fromCircle(center: centre, radius: radius)),
    );

    if (f.reach == 0) {
      // A candle or a lantern: only the wick moves.
      px(f.x + (flicker < 0.5 ? 0 : 1) - 1, f.y - 1, f.fire.hot.withValues(alpha: 0.9));
    } else {
      // The tip leans left, right or stretches, and the heart of the flame shifts.
      final lean = (flicker * 3).floor() - 1;
      px(f.x + lean, f.y - 1, f.fire.hot);
      px(f.x + lean, f.y, f.fire.hot);
      if (flicker > 0.6) {
        px(f.x + lean, f.y - 2, f.fire.mid);
      }
      px(f.x - 1 + (step.isEven ? 0 : 1), f.y + 3, f.fire.hot);
      px(f.x + (step % 3) - 1, f.y + 4, step.isEven ? f.fire.mid : f.fire.low);
      if (f.big) {
        px(f.x - 2 + (step % 4), f.y + 1, f.fire.mid);
        px(f.x + 1 - (step % 3), f.y + 2, f.fire.hot);
      }
    }

    for (var s = 0; s < f.sparks; s++) {
      final seed = index * 97 + s * 13;
      final period = 1.8 + _noise(seed) * 2.4;
      final life = (t / period + _noise(seed + 1)) % 1;
      // Each trip up takes its own path.
      final trip = (t / period + _noise(seed + 1)).floor();
      final drift = (_noise(seed + trip * 7) - 0.5) * (f.big ? 22 : 8);
      final x = f.x + drift * life + math.sin(life * 9 + seed) * 1.5;
      final y = f.y - 1 - life * f.reach;
      final color = life < 0.35 ? f.fire.hot : (life < 0.7 ? f.fire.mid : f.fire.low);
      px(x, y, color.withValues(alpha: (1 - life) * 0.95));
    }
  }

  /// Stars that twinkle over the first [depth] rows, none of them on the [moon] (its
  /// centre and radius).
  void _stars(_Px px, double t, {required int depth, required (int, int, int) moon}) {
    for (var i = 0; i < 18; i++) {
      final x = 4 + (_noise(i * 5 + 1) * 136).floor(), y = 6 + (_noise(i * 5 + 2) * depth).floor();
      if ((x - moon.$1).abs() < moon.$3 + 3 && (y - moon.$2).abs() < moon.$3 + 3) {
        continue;
      }
      final period = 2.2 + _noise(i * 5 + 3) * 3.5;
      final phase = (t / period + _noise(i * 5 + 4)) % 1;
      if (phase > 0.16) {
        continue;
      }
      _sparkle(px, x, y, math.sin(phase / 0.16 * math.pi), const Color(0xFFD5D7EE));
    }
  }

  /// A point of light at [strength] (0 to 1): at its brightest it grows four arms.
  void _sparkle(_Px px, int x, int y, double strength, Color arms) {
    px(x, y, Colors.white.withValues(alpha: 0.35 + 0.65 * strength));
    if (strength > 0.6) {
      final arm = arms.withValues(alpha: 0.55 * strength);
      px(x - 1, y, arm);
      px(x + 1, y, arm);
      px(x, y - 1, arm);
      px(x, y + 1, arm);
    }
  }

  /// Now and then a star falls across the top of the sky.
  void _shootingStar(_Px px, double t, {required int depth}) {
    const every = 11.0, life = 0.7;
    final trip = (t / every).floor(), seed = trip * 53;
    final age = t - trip * every - 3 - _noise(seed + 7) * 5;
    if (age < 0 || age > life) {
      return;
    }
    final side = _noise(seed + 8) < 0.5 ? -1.0 : 1.0;
    final x0 = 30 + _noise(seed + 9) * 84, y0 = 10 + _noise(seed + 10) * depth * 0.35;
    for (var k = 0; k < 7; k++) {
      final a = age - k * 0.025;
      if (a >= 0) {
        final alpha = (1 - k / 7) * (1 - age / life);
        px(x0 + side * a * 90, y0 + a * 55, Colors.white.withValues(alpha: alpha));
      }
    }
  }

  /// Fireflies over the grass of the camp.
  void _fireflies(_Px px, double t) {
    const light = Color(0xFFD9FF7A);
    for (var i = 0; i < 9; i++) {
      final glow = math.sin(t * (1.1 + _noise(i * 7 + 1)) + i * 2.4);
      if (glow <= 0) {
        continue;
      }
      final x =
          10 +
          _noise(i * 7 + 2) * 124 +
          math.sin(t * 0.31 + i) * 9 +
          math.sin(t * 0.83 + i * 3) * 3;
      final y = 236 + _noise(i * 7 + 3) * 62 + math.sin(t * 0.24 + i * 1.7) * 6;
      px(x, y, light.withValues(alpha: glow));
      if (glow > 0.75) {
        px(x, y - 1, light.withValues(alpha: 0.3));
        px(x - 1, y, light.withValues(alpha: 0.3));
        px(x + 1, y, light.withValues(alpha: 0.3));
      }
    }
  }

  /// Dust in the light: specks that drift up and fade, each trip from a new place.
  void _motes(_Px px, double t, Color color, {int count = 10, int top = 24, int bottom = 250}) {
    for (var i = 0; i < count; i++) {
      final at = t / (9 + _noise(i * 11 + 1) * 8) + _noise(i * 11 + 2);
      final life = at % 1, seed = i * 11 + at.floor() * 31;
      final x = 10 + _noise(seed + 3) * 124 + math.sin(life * 6 + i) * 5 + life * 6;
      final y =
          top + _noise(seed + 4) * (bottom - top) - life * 14 + math.sin(life * 9 + i * 2) * 2;
      px(x, y, color.withValues(alpha: math.sin(life * math.pi) * 0.5));
    }
  }

  // X is the body, o the ear and the nose, t the tail. It faces right.
  static const _ratRun = [
    ['..XXXo.', 'tXXXXXo', '.X...X.'],
    ['..XXXo.', 'tXXXXXo', '..X.X..'],
  ];
  static const _ratBody = Color(0xFF17120F);
  static const _ratEar = Color(0xFF8A7868);
  static const _ratTail = Color(0xFF4A3A30);

  /// A rat crosses the floor, its feet on row [floor], stopping once on the way to sniff.
  void _rat(_Px px, double t, {required int floor, double every = 14}) {
    const speed = 52.0, sniff = 0.9;
    final trip = (t / every).floor(), seed = trip * 71 + floor;
    final age = t - trip * every - 2 - _noise(seed) * 4;
    if (age < 0) {
      return;
    }
    final stop = 36 + _noise(seed + 2) * 70, reach = stop / speed;
    final still = age >= reach && age < reach + sniff;
    final gone = age < reach ? age * speed : (still ? stop : stop + (age - reach - sniff) * speed);
    if (gone > _w + 16) {
      return;
    }
    final right = _noise(seed + 1) < 0.5;
    final x = (right ? gone - 8 : _w + 8 - gone).floor();
    final sprite = _ratRun[still ? 0 : (age * 12).floor() % 2];
    for (var j = 0; j < 3; j++) {
      for (var i = 0; i < 7; i++) {
        final code = sprite[j][right ? i : 6 - i];
        if (code != '.') {
          px(x + i, floor - 3 + j, code == 'X' ? _ratBody : (code == 'o' ? _ratEar : _ratTail));
        }
      }
    }
  }

  /// A spider comes down from the beam on its thread at column [x], hangs [drop] pixels
  /// below for a while and climbs back.
  void _spider(_Px px, double t, {required int x, required int drop, double every = 19}) {
    const top = 9, travel = 2.6, hang = 3.4;
    final trip = (t / every).floor();
    final age = t - trip * every - 4 - _noise(trip * 37 + x) * 5;
    if (age < 0 || age > travel * 2 + hang) {
      return;
    }
    final out = age < travel
        ? Curves.easeInOut.transform(age / travel)
        : (age < travel + hang
              ? 1.0
              : Curves.easeInOut.transform(1 - (age - travel - hang) / travel));
    final length = (drop * out + (out == 1 ? math.sin(age * 3) * 1.3 : 0)).round();
    if (length > 0) {
      px(x, top, const Color(0x669A938A), 1, length);
    }
    final legs = (age * 6).floor().isEven;
    const body = Color(0xFF0B0A0E), leg = Color(0xFF6A6058);
    px(x - 1, top + length + 1, body, 3, 1);
    px(x, top + length + (legs ? 0 : 2), body);
    for (final side in const [-1, 1]) {
      px(x + side, top + length + (legs ? 0 : 2), leg);
      px(x + side, top + length + (legs ? 2 : 0), leg);
    }
  }

  /// Water gathers at the end of three of the arena's chains, falls and splashes.
  void _drips(_Px px, double t) {
    const water = Color(0xFF9FC4FF), ground = 261, pull = 150.0, swell = 0.9;
    const ends = [(24, 32), (122, 36), (98, 24)];
    for (var i = 0; i < ends.length; i++) {
      final (x, y0) = ends[i];
      final age = (t + i * 2.1) % (5.5 + i * 1.7);
      if (age < swell) {
        px(x, y0 + (age > 0.6 ? 1 : 0), water.withValues(alpha: 0.5 + age * 0.5));
        continue;
      }
      final fall = age - swell, hit = math.sqrt((ground - y0 - 1) / pull);
      if (fall < hit) {
        final y = y0 + 1 + pull * fall * fall;
        px(x, y, water);
        px(x, y - 1, water.withValues(alpha: 0.45));
      } else if (fall < hit + 0.3) {
        final k = ((fall - hit) / 0.1).floor();
        final spray = water.withValues(alpha: 0.9 - k * 0.25);
        px(x - 1 - k, ground - (k == 1 ? 1 : 0), spray);
        px(x + 1 + k, ground - (k == 1 ? 1 : 0), spray);
      }
    }
  }

  /// A moth circles the scribe's candle.
  void _moth(_Px px, double t) {
    final a = t * 2.3;
    final x = 52 + math.cos(a) * 7 + math.sin(a * 2.3) * 2;
    final y = 249 + math.sin(a) * 4 + math.sin(a * 1.7) * 1.5;
    const wing = Color(0xCCD8D0C0);
    px(x, y, const Color(0xFFEFE8D8));
    if ((t * 14).floor().isEven) {
      px(x - 1, y - 1, wing);
      px(x + 1, y - 1, wing);
    } else {
      px(x - 1, y, wing);
      px(x + 1, y, wing);
    }
  }

  /// The coals behind the grate of the furnace glow here and there.
  void _coals(_Px px, double t) {
    final step = (t * 6).floor();
    for (var k = 0; k < 9; k++) {
      final x = 28 + (_noise(step * 13 + k) * 19).floor(),
          y = 240 + (_noise(step * 17 + k) * 15).floor();
      px(
        x,
        y,
        (k.isEven ? _Fire.warm.hot : _Fire.warm.mid).withValues(
          alpha: 0.35 + _noise(step + k) * 0.4,
        ),
      );
    }
  }

  /// Something on the shelves of the armoury catches the torchlight.
  void _glints(_Px px, double t) {
    for (var i = 0; i < 6; i++) {
      final at = t / (2.6 + _noise(i * 9 + 1) * 3) + _noise(i * 9 + 2);
      final phase = at % 1, seed = i * 9 + at.floor() * 29;
      if (phase > 0.2) {
        continue;
      }
      // The shelves are 40 rows apart, the first at row 44; what they hold sits on top.
      final x = 16 + (_noise(seed + 3) * 110).floor();
      final y = 44 + (_noise(seed + 4) * 6).floor() * 40 - 3 - (_noise(seed + 5) * 4).floor();
      _sparkle(px, x, y, math.sin(phase / 0.2 * math.pi), _warmDust);
    }
  }

  /// The picture of the workshop cannot turn, so a gleam runs around each gear instead,
  /// the small ones faster and neighbours in opposite ways.
  void _gears(_Px px, double t) {
    for (final (cx, cy, radius, way, brass) in _gearWheels) {
      final color = brass ? const Color(0xFFFFD98A) : const Color(0xFFC9D2E8);
      for (var k = 0; k < 2; k++) {
        for (var tail = 0; tail < 3; tail++) {
          final angle = way * (t * 14 / radius - tail * 0.16) + k * math.pi + cx;
          px(
            cx + math.cos(angle) * radius * 0.72,
            cy + math.sin(angle) * radius * 0.72,
            color.withValues(alpha: 0.6 - tail * 0.2),
          );
        }
      }
    }
  }

  /// The valve of the workshop lets out a puff of steam every few seconds.
  void _steam(_Px px, double t) {
    const every = 4.2, steam = Color(0xFFE6E4F2);
    for (var k = 0; k < 6; k++) {
      final at = t / every - k * 0.03;
      final life = (at % 1) / 0.45;
      if (at < 0 || life > 1) {
        continue;
      }
      final drift = (_noise(at.floor() * 19 + k) - 0.5) * 12 * life;
      final size = life < 0.3 ? 1 : 2;
      px(23 + drift, 205 - life * 26 - k, steam.withValues(alpha: (1 - life) * 0.45), size, size);
    }
  }

  void _castleWindows(_Px px, double t) {
    for (var i = 0; i < _windows.length; i++) {
      // Someone walks past the candle now and then.
      final step = (t * 5 + i * 2.3).floor();
      if (_noise(step * 17 + i * 101) > 0.86) {
        px(_windows[i].$1, _windows[i].$2, const Color(0xFFB9772A), 2, 3);
      }
    }
  }

  // X is the body; o is the edge of the wing, lighter, so a bat still shows where the
  // sky or the castle behind it is as dark as it is.
  static const _batUp = ['o.....o', 'Xo.X.oX', '.XXXXX.', '...X...'];
  static const _batDown = ['..X.X..', '.oXXXo.', 'oX.X.Xo', 'X.....X'];
  static const _batBody = Color(0xFF07060F);
  static const _batEdge = Color(0xFF4B3A78);

  void _bats(_Px px, double t) {
    // A swarm leaves the keep every nine seconds; the first one as the screen opens.
    const every = 9.0, count = 9;
    for (final wave in [(t / every).floor(), (t / every).floor() - 1]) {
      if (wave < 0) {
        continue;
      }
      for (var b = 0; b < count; b++) {
        final seed = wave * 1000 + b * 37;
        final age = t - wave * every - 0.25 - b * 0.16 - _noise(seed) * 0.4;
        if (age < 0 || age > 12) {
          continue;
        }
        // Half go left and half go right. Two in three keep low, across the lit part of
        // the sky and out by the sides; the others climb towards the moon.
        final side = b.isEven ? -1.0 : 1.0;
        final climb = b % 3 == 2 ? 35 + _noise(seed + 1) * 35 : -6 + _noise(seed + 1) * 24;
        final angle = climb * math.pi / 180;
        final speed = 15 + _noise(seed + 2) * 13;
        final x =
            72 + side * (math.cos(angle) * speed * age + 3) + math.sin(age * 2.3 + seed) * 2.5;
        final y =
            222 -
            math.sin(angle) * speed * age +
            math.sin(age * 3.1 + seed) * 3 -
            // Out of the keep in a burst, then gliding.
            14 * (1 - math.exp(-age * 2));
        if (x < -8 || x > _w + 8 || y < -6) {
          continue;
        }
        final sprite = (age * 7 + _noise(seed + 3) * 2).floor().isEven ? _batUp : _batDown;
        final alpha = (age * 4).clamp(0, 1).toDouble();
        for (var j = 0; j < sprite.length; j++) {
          for (var i = 0; i < 7; i++) {
            final code = sprite[j].codeUnitAt(i);
            if (code != 0x2E) {
              px(x - 3 + i, y + j, (code == 0x58 ? _batBody : _batEdge).withValues(alpha: alpha));
            }
          }
        }
      }
    }
  }

  @override
  bool shouldRepaint(_AmbiencePainter old) => old.backdrop != backdrop;
}
