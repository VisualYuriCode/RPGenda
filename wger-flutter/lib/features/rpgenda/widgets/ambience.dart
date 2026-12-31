import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wger/features/rpgenda/hero/hero_sprite.dart';
import 'package:wger/features/rpgenda/widgets/background.dart';

/// What moves in a backdrop: flames that flicker and throw sparks, bats leaving the
/// castle, stars that twinkle. It is painted on the same 144x320 pixel grid as the
/// picture under it (`tool/rpgenda_backgrounds/scenes.mjs` has the coordinates), and
/// only adds pixels over it.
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
    if (backdrop == RpgBackdrop.splash) {
      _stars(px, t);
      _castleWindows(px, t);
      _bats(px, t);
    }
    final flames = _flames[backdrop] ?? const <_Flame>[];
    for (var i = 0; i < flames.length; i++) {
      _flame(canvas, px, flames[i], i, t, left, top, scale);
    }
  }

  void _flame(
    Canvas canvas,
    void Function(num, num, Color, [int, int]) px,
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

  void _stars(void Function(num, num, Color, [int, int]) px, double t) {
    for (var i = 0; i < 16; i++) {
      final x = 4 + (_noise(i * 5 + 1) * 136).floor(), y = 6 + (_noise(i * 5 + 2) * 180).floor();
      final period = 2.2 + _noise(i * 5 + 3) * 3.5;
      final phase = (t / period + _noise(i * 5 + 4)) % 1;
      if (phase > 0.16) {
        continue;
      }
      // Up and down within the blink.
      final glow = math.sin(phase / 0.16 * math.pi);
      px(x, y, Colors.white.withValues(alpha: 0.35 + 0.65 * glow));
      if (glow > 0.6) {
        final arm = const Color(0xFFD5D7EE).withValues(alpha: 0.55 * glow);
        px(x - 1, y, arm);
        px(x + 1, y, arm);
        px(x, y - 1, arm);
        px(x, y + 1, arm);
      }
    }
  }

  void _castleWindows(void Function(num, num, Color, [int, int]) px, double t) {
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

  void _bats(void Function(num, num, Color, [int, int]) px, double t) {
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
