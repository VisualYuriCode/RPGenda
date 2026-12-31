import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wger/features/rpgenda/feel/prefs.dart';
import 'package:wger/features/rpgenda/hero/hero_art.dart';
import 'package:wger/features/rpgenda/hero/hero_look.dart';

/// Whether the animations that never end may run here: the user has not switched them
/// off in the settings, and the system is not asking for reduced motion.
bool rpgMotionOn(BuildContext context, WidgetRef ref) =>
    ref.watch(rpgPrefsProvider.select((prefs) => prefs.motion)) &&
    !MediaQuery.disableAnimationsOf(context);

/// The portrait of a hero, alive: it breathes, blinks, and whatever glows on it pulses.
/// Each time [hops] changes it jumps once.
class RpgHeroSprite extends ConsumerStatefulWidget {
  const RpgHeroSprite(this.look, {this.size = 64, this.hops = 0, super.key});
  final RpgHeroLook look;

  /// The side of the square it fills. Multiples of 28 keep the pixels square.
  final double size;
  final int hops;

  @override
  ConsumerState<RpgHeroSprite> createState() => _RpgHeroSpriteState();
}

class _RpgHeroSpriteState extends ConsumerState<RpgHeroSprite> with SingleTickerProviderStateMixin {
  static var _born = 0;

  late final _hop = AnimationController(vsync: this, duration: const Duration(milliseconds: 360));
  final _clock = Stopwatch();

  /// Heroes on the same screen do not breathe in step.
  final _offset = (_born++ * 370) % 2400;
  Timer? _timer;
  var _pose = (breath: false, blink: false, glow: 0);

  @override
  void didUpdateWidget(RpgHeroSprite old) {
    super.didUpdateWidget(old);
    if (widget.hops != old.hops) {
      _hop.forward(from: 0);
    }
  }

  void _run(bool on) {
    if (on == (_timer != null)) {
      return;
    }
    _timer?.cancel();
    _timer = null;
    if (on) {
      _clock.start();
      _timer = Timer.periodic(const Duration(milliseconds: 100), (_) => _tick());
    } else {
      _clock.stop();
    }
  }

  void _tick() {
    final ms = _clock.elapsedMilliseconds + _offset;
    final pose = (
      breath: (ms ~/ 600).isOdd,
      blink: ms % 3400 < 150,
      // 0 1 2 1: the glow goes up and comes back.
      glow: const [0, 1, 2, 1][(ms ~/ 220) % 4],
    );
    if (pose != _pose) {
      setState(() => _pose = pose);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _hop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _run(rpgMotionOn(context, ref));
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _hop,
        builder: (context, _) => CustomPaint(
          size: Size.square(widget.size),
          painter: _HeroPainter(
            widget.look,
            breath: _pose.breath,
            blink: _pose.blink,
            glow: _pose.glow,
            // Up and down again, three pixels at the top.
            lift: math.sin(_hop.value * math.pi) * 3,
          ),
        ),
      ),
    );
  }
}

typedef _Grid = List<List<int>>;

class _HeroPainter extends CustomPainter {
  const _HeroPainter(
    this.look, {
    required this.breath,
    required this.blink,
    required this.glow,
    required this.lift,
  });
  final RpgHeroLook look;
  final bool breath, blink;
  final int glow;
  final double lift;

  static const _n = rpgSpriteSize;

  /// The last row that moves with the breath: the chin, over the neck and the cloak.
  static const _chin = 20;
  static final _grids = <String, _Grid>{};

  /// The parts of a class, flattened into one grid of character codes (0 is empty).
  static _Grid _grid(RpgHeroKind kind) => _grids.putIfAbsent(kind.id, () {
    final grid = List.generate(_n, (_) => List.filled(_n, 0));
    for (final part in kind.parts) {
      for (var j = 0; j < part.rows.length; j++) {
        final row = part.rows[j];
        for (var i = 0; i < row.length; i++) {
          final code = row.codeUnitAt(i);
          final x = part.x + i, y = part.y + j;
          if (code != 0x2E && x < _n && y < _n) {
            grid[y][x] = code;
          }
        }
      }
    }
    return grid;
  });

  static Color _mix(int a, int b, double t) => Color.lerp(Color(a), Color(b), t)!;

  Color _color(int code, RpgHeroKind kind) {
    final tones = rpgHeroColors[look.color.clamp(0, rpgHeroColors.length - 1)].tones;
    final skin = rpgHeroSkins[look.skin.clamp(0, rpgHeroSkins.length - 1)];
    final hair = rpgHeroHairs[look.hair.clamp(0, rpgHeroHairs.length - 1)];
    return switch (String.fromCharCode(code)) {
      '1' => Color(tones[0]),
      '2' => Color(tones[1]),
      '3' => Color(tones[2]),
      '4' => Color(tones[3]),
      's' => Color(skin.main),
      'd' => Color(skin.shade),
      'H' => Color(hair.main),
      'h' => Color(hair.shade),
      // A closed eye is a line of shade.
      'e' || 'E' when blink => Color(skin.shade),
      'E' => Color(kind.eye),
      'G' => _mix(kind.glow[1], kind.glow[0], glow / 2),
      final other => Color(rpgHeroFixedColors[other] ?? 0xFFFF00FF),
    };
  }

  @override
  void paint(Canvas canvas, Size size) {
    final kind = look.kindData;
    final grid = _grid(kind);
    final px = size.width / _n;
    final paint = Paint()..isAntiAlias = false;
    // Snapping both edges of a pixel keeps a fractional scale from leaving seams.
    Rect cell(int x, int y) => Rect.fromLTRB(
      (x * px).floorToDouble(),
      (y * px).floorToDouble(),
      ((x + 1) * px).ceilToDouble(),
      ((y + 1) * px).ceilToDouble(),
    );

    final up = lift.round();
    final colors = <int, Color>{};
    for (var y = 0; y < _n; y++) {
      // The breath: the head comes down one pixel into the cloak, the shoulders stay.
      final source = !breath || y > _chin ? y : y - 1;
      if (source < 0) {
        continue;
      }
      final row = grid[source];
      for (var x = 0; x < _n; x++) {
        final code = row[x];
        if (code != 0) {
          canvas.drawRect(cell(x, y - up), paint..color = colors[code] ??= _color(code, kind));
        }
      }
    }
  }

  @override
  bool shouldRepaint(_HeroPainter old) =>
      old.look != look ||
      old.breath != breath ||
      old.blink != blink ||
      old.glow != glow ||
      old.lift != lift;
}
