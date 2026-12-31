import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wger/features/rpgenda/feel/sfx.dart';
import 'package:wger/features/rpgenda/theme.dart';

enum PixelButtonTone { primary, action, danger, neutral, completed }

/// Colours of one button: the face and its border, then the base under it with its
/// dark outline and the light line that runs along its top.
typedef _Palette = ({Color face, Color edge, Color base, Color outline, Color light});

/// A keyboard-accessible button with the two-layer construction from Figma (component
/// "Botão"): a 44 px face over a base that shows 12 px below it. Pressed, the face sinks
/// into the base, and the button says so with a sound.
class PixelButton extends ConsumerStatefulWidget {
  const PixelButton({
    required this.child,
    required this.onPressed,
    this.tone = PixelButtonTone.primary,
    this.semanticLabel,
    this.padding = const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
    this.sound,
    super.key,
  });

  final Widget child;
  final VoidCallback? onPressed;
  final PixelButtonTone tone;
  final String? semanticLabel;
  final EdgeInsets padding;

  /// What a press sounds like. Left out, it follows the [tone]: the blue button confirms,
  /// the red one cancels, the others tap.
  final RpgSound? sound;

  static const faceHeight = 44.0;
  static const baseHeight = 12.0;
  static const border = 2.0;

  /// How far the face goes down when pressed.
  static const travel = 8.0;

  @override
  ConsumerState<PixelButton> createState() => _PixelButtonState();
}

class _PixelButtonState extends ConsumerState<PixelButton> with SingleTickerProviderStateMixin {
  late final _press = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 50),
    reverseDuration: const Duration(milliseconds: 120),
  );
  var _held = false;

  void _down() {
    _held = true;
    _press.forward();
  }

  /// Even the quickest tap goes all the way down before it comes back.
  void _up() {
    _held = false;
    _press.forward().whenCompleteOrCancel(() {
      if (mounted && !_held) {
        _press.reverse();
      }
    });
  }

  @override
  void dispose() {
    _press.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final onPressed = widget.onPressed;
    final _Palette palette = switch (widget.tone) {
      PixelButtonTone.primary => (
        face: rpgendaBlue,
        edge: const Color(0xFF81A0FF),
        base: const Color(0xFF002186),
        outline: const Color(0xFF001453),
        light: const Color(0xFFD4DFFF),
      ),
      PixelButtonTone.action => (
        face: rpgendaOrange,
        edge: const Color(0xFFBF3500),
        base: const Color(0xFF792200),
        outline: const Color(0xFF431300),
        light: const Color(0xFFF68A61),
      ),
      PixelButtonTone.danger => (
        face: const Color(0xFFEB0100),
        edge: const Color(0xFFEB0100),
        base: const Color(0xFF6B0101),
        outline: const Color(0xFF982F07),
        light: const Color(0xFFFF7743),
      ),
      PixelButtonTone.neutral => (
        face: const Color(0xFF9E9E9E),
        edge: const Color(0xFF717171),
        base: const Color(0xFF302E2E),
        outline: const Color(0xFF4D4D4D),
        light: const Color(0xFFDADADA),
      ),
      // Not a Figma component yet: keeps the flat base it always had.
      PixelButtonTone.completed => (
        face: const Color(0xFF6ABE30),
        edge: const Color(0xFF323C39),
        base: const Color(0xFF4B692F),
        outline: const Color(0xFF4B692F),
        light: const Color(0xFF323C39),
      ),
    };
    final sound =
        widget.sound ??
        switch (widget.tone) {
          PixelButtonTone.primary => RpgSound.confirm,
          PixelButtonTone.danger => RpgSound.cancel,
          _ => RpgSound.tap,
        };
    final button = OutlinedButton(
      onPressed: onPressed == null
          ? null
          : () {
              ref.read(rpgSfxProvider).play(sound);
              onPressed();
            },
      style: OutlinedButton.styleFrom(
        backgroundColor: palette.face,
        disabledBackgroundColor: palette.face,
        foregroundColor: rpgendaText,
        disabledForegroundColor: rpgendaText,
        minimumSize: const Size(48, PixelButton.faceHeight),
        // The base is drawn around the whole button box, so the box must not
        // grow to the 48 px tap target.
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        padding: widget.padding,
        side: BorderSide(color: palette.edge, width: PixelButton.border),
        shape: const RoundedRectangleBorder(),
        // GrapeSoda has one weight; asking for bold makes Flutter smear the pixels.
        textStyle: const TextStyle(
          fontFamily: 'GrapeSoda',
          fontSize: 22,
          height: 19.23 / 22,
        ),
      ),
      child: widget.child,
    );
    return Semantics(
      label: widget.semanticLabel,
      child: Opacity(
        opacity: onPressed == null ? 0.5 : 1,
        child: Listener(
          onPointerDown: onPressed == null ? null : (_) => _down(),
          onPointerUp: (_) => _up(),
          onPointerCancel: (_) => _up(),
          child: AnimatedBuilder(
            animation: _press,
            child: button,
            builder: (context, child) {
              // Whole pixels, like everything else on the screen.
              final sink = (_press.value * PixelButton.travel).roundToDouble();
              return CustomPaint(
                painter: _BasePainter(palette, sink, lightLine: false),
                // The light line sits on the bottom border of the face, so it is painted last.
                foregroundPainter: _BasePainter(palette, sink, lightLine: true),
                child: Padding(
                  padding: const EdgeInsets.only(bottom: PixelButton.baseHeight),
                  child: Transform.translate(offset: Offset(0, sink), child: child),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _BasePainter extends CustomPainter {
  const _BasePainter(this.palette, this.sink, {required this.lightLine});
  final _Palette palette;

  /// How far down the pressed face has pushed the top of the base.
  final double sink;
  final bool lightLine;

  @override
  void paint(Canvas canvas, Size size) {
    const b = PixelButton.border;
    // The base starts under the bottom border of the face.
    final top = size.height - PixelButton.baseHeight - b + sink;
    final paint = Paint()..isAntiAlias = false;
    if (lightLine) {
      canvas.drawRect(Rect.fromLTWH(0, top, size.width, b), paint..color = palette.light);
      return;
    }
    canvas.drawRect(Rect.fromLTRB(0, top, size.width, size.height), paint..color = palette.outline);
    canvas.drawRect(
      Rect.fromLTRB(b, top, size.width - b, size.height - b),
      paint..color = palette.base,
    );
  }

  @override
  bool shouldRepaint(_BasePainter old) =>
      old.palette != palette || old.sink != sink || old.lightLine != lightLine;
}

/// The red "x" that cancels a page (Figma: Botão, Propriedade 1=Fechar).
class PixelCloseButton extends StatelessWidget {
  const PixelCloseButton({required this.semanticLabel, required this.onPressed, super.key});
  final String semanticLabel;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 56,
    child: PixelButton(
      tone: PixelButtonTone.danger,
      semanticLabel: semanticLabel,
      onPressed: onPressed,
      // The glyph is as tall as the face, so there is no room for padding.
      padding: EdgeInsets.zero,
      child: const Text('x', style: TextStyle(fontSize: 43.42, height: 1, color: Colors.white)),
    ),
  );
}

/// The orange "+ Adicionar" button (Figma: Botão, Estado=Padrão). Its outline is pixel art
/// with stepped corners, drawn on a grid of 1.5 px.
class PixelNotchButton extends ConsumerWidget {
  const PixelNotchButton({
    required this.label,
    required this.onPressed,
    this.semanticLabel,
    super.key,
  });
  final String label;
  final VoidCallback? onPressed;
  final String? semanticLabel;

  static const _u = 1.5;
  static const height = 39 * _u;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Semantics(
    label: semanticLabel,
    child: Opacity(
      opacity: onPressed == null ? 0.5 : 1,
      child: SizedBox(
        height: height,
        child: CustomPaint(
          painter: const _NotchPainter(),
          child: ClipPath(
            clipper: const _NotchClipper(),
            child: TextButton(
              onPressed: onPressed == null
                  ? null
                  : () {
                      ref.read(rpgSfxProvider).play(RpgSound.tap);
                      onPressed!();
                    },
              style: TextButton.styleFrom(
                foregroundColor: rpgendaText,
                disabledForegroundColor: rpgendaText,
                minimumSize: const Size(112, height),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                // The label is centred on the face, which is the top 28 rows of the art.
                padding: const EdgeInsets.fromLTRB(15, _u, 15, 11 * _u),
                shape: const RoundedRectangleBorder(),
                textStyle: const TextStyle(fontFamily: 'PixelifySans', fontSize: 15),
              ),
              child: Text(label, maxLines: 1),
            ),
          ),
        ),
      ),
    ),
  );

  /// The outer edge of the art: each corner steps in by one, one and three pixels.
  static Path _silhouette(Size size) {
    const u = _u;
    final w = size.width, h = size.height;
    return Path()
      ..moveTo(3 * u, 0)
      ..lineTo(w - 3 * u, 0)
      ..lineTo(w - 3 * u, u)
      ..lineTo(w - 2 * u, u)
      ..lineTo(w - 2 * u, 2 * u)
      ..lineTo(w - u, 2 * u)
      ..lineTo(w - u, 3 * u)
      ..lineTo(w, 3 * u)
      ..lineTo(w, h - 3 * u)
      ..lineTo(w - u, h - 3 * u)
      ..lineTo(w - u, h - 2 * u)
      ..lineTo(w - 3 * u, h - 2 * u)
      ..lineTo(w - 3 * u, h - u)
      ..lineTo(w - 6 * u, h - u)
      ..lineTo(w - 6 * u, h)
      ..lineTo(6 * u, h)
      ..lineTo(6 * u, h - u)
      ..lineTo(3 * u, h - u)
      ..lineTo(3 * u, h - 2 * u)
      ..lineTo(u, h - 2 * u)
      ..lineTo(u, h - 3 * u)
      ..lineTo(0, h - 3 * u)
      ..lineTo(0, 3 * u)
      ..lineTo(u, 3 * u)
      ..lineTo(u, 2 * u)
      ..lineTo(2 * u, 2 * u)
      ..lineTo(2 * u, u)
      ..lineTo(3 * u, u)
      ..close();
  }
}

class _NotchClipper extends CustomClipper<Path> {
  const _NotchClipper();
  @override
  Path getClip(Size size) => PixelNotchButton._silhouette(size);
  @override
  bool shouldReclip(_NotchClipper old) => false;
}

class _NotchPainter extends CustomPainter {
  const _NotchPainter();
  static const _outline = Color(0xFF441300);
  static const _base = Color(0xFF792200);

  @override
  void paint(Canvas canvas, Size size) {
    const u = PixelNotchButton._u;
    final w = size.width;
    final paint = Paint()..isAntiAlias = false;
    // Rows and columns of the art, measured from the left and from the right edge.
    void rows(double inset, double from, double to, Color color) => canvas.drawRect(
      Rect.fromLTRB(inset * u, from * u, w - inset * u, to * u),
      paint..color = color,
    );

    canvas.drawPath(PixelNotchButton._silhouette(size), paint..color = _outline);
    rows(1, 27, 36, _base);
    rows(3, 36, 37, _base);
    rows(6, 37, 38, _base);
    rows(3, 1, 2, rpgendaOrange);
    rows(2, 2, 3, rpgendaOrange);
    rows(1, 3, 26, rpgendaOrange);
    rows(3, 26, 27, rpgendaOrange);
    rows(6, 27, 28, rpgendaOrange);
    // The dark step where the face meets the base, on both sides.
    for (final left in [3 * u, w - 6 * u]) {
      canvas.drawRect(Rect.fromLTWH(left, 27 * u, 3 * u, u), paint..color = _outline);
    }
  }

  @override
  bool shouldRepaint(_NotchPainter old) => false;
}
