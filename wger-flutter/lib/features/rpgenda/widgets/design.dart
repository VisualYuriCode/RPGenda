import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wger/features/rpgenda/account/account_session.dart';
import 'package:wger/features/rpgenda/feel/sfx.dart';
import 'package:wger/features/rpgenda/hero/hero_look.dart';
import 'package:wger/features/rpgenda/hero/hero_sprite.dart';
import 'package:wger/features/rpgenda/hero/screens/hero_screen.dart';
import 'package:wger/features/rpgenda/providers/rpgenda_controller.dart';
import 'package:wger/features/rpgenda/theme.dart';
import 'package:wger/features/rpgenda/widgets/background.dart';
import 'package:wger/features/rpgenda/widgets/pixel_button.dart';

const rpgAssets = 'assets/rpgenda/';
const questInk = Color(0xFF292016);
const pixelTitle = TextStyle(fontFamily: 'GrapeSoda', fontSize: 40, color: Colors.white);

/// The title of a page: GrapeSoda 40 on a 32 px line, as in every "Tela" frame in Figma.
const rpgPageTitle = TextStyle(
  fontFamily: 'GrapeSoda',
  fontSize: 40,
  height: 32 / 40,
  leadingDistribution: TextLeadingDistribution.even,
  color: Colors.white,
);

/// The label above a field ("Grupo Muscular", "Series"): Inter 13 at 70% white.
const rpgFieldLabel = TextStyle(fontFamily: 'Inter', fontSize: 13, color: Color(0xB3FFFFFF));

/// The text typed into a field and its placeholder: Pixelify Sans Medium 16.
const rpgFieldText = TextStyle(
  fontFamily: 'PixelifySans',
  fontSize: 16,
  fontWeight: FontWeight.w500,
  fontVariations: [FontVariation('wght', 500)],
  color: rpgendaText,
);

/// The small caption over a list ("EXERCÍCIOS NA QUEST (3)"), from the Figma component
/// "Texto / Exercícios Selecionados": Pixelify Sans Bold 9.16, uppercase, 50% white.
class RpgSectionLabel extends StatelessWidget {
  const RpgSectionLabel(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    style: const TextStyle(
      fontFamily: 'PixelifySans',
      fontSize: 9.16,
      height: 12.6 / 9.16,
      leadingDistribution: TextLeadingDistribution.even,
      letterSpacing: 0.47,
      fontWeight: FontWeight.w700,
      fontVariations: [FontVariation('wght', 700)],
      color: Color(0x80FFFFFF),
    ),
  );
}

class SpriteCrop extends StatelessWidget {
  const SpriteCrop(
    this.asset, {
    this.scaleX = 1,
    this.scaleY = 1,
    this.left = 0,
    this.top = 0,
    super.key,
  });
  final String asset;
  final double scaleX, scaleY, left, top;
  @override
  Widget build(BuildContext context) => ClipRect(
    child: LayoutBuilder(
      builder: (_, c) => Stack(
        children: [
          Positioned(
            left: c.maxWidth * left,
            top: c.maxHeight * top,
            width: c.maxWidth * scaleX,
            height: c.maxHeight * scaleY,
            child: Image.asset(
              '$rpgAssets$asset',
              fit: BoxFit.fill,
              filterQuality: FilterQuality.none,
            ),
          ),
        ],
      ),
    ),
  );
}

class RpgHeading extends StatelessWidget {
  const RpgHeading(
    this.title, {
    this.back = true,
    this.trailing,
    this.style,
    this.onBack,
    super.key,
  });
  final String title;
  final bool back;
  final Widget? trailing;
  final TextStyle? style;
  final VoidCallback? onBack;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 24, bottom: 24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (back) ...[
          SizedBox(
            width: 56,
            child: PixelButton(
              tone: PixelButtonTone.action,
              semanticLabel: 'Voltar',
              onPressed: onBack ?? () => Navigator.maybePop(context),
              child: SvgPicture.asset('${rpgAssets}2b99d.svg', width: 28.47, height: 21.096),
            ),
          ),
          const SizedBox(height: 24),
        ],
        Row(
          children: [
            Expanded(child: Text(title, style: style ?? rpgPageTitle)),
            ?trailing,
          ],
        ),
      ],
    ),
  );
}

/// The card of the Figma lists and panels: a face with a 2 px border over an 18 px base,
/// and 8 px to the next card.
class RpgPanel extends StatelessWidget {
  const RpgPanel({required this.child, this.padding = const EdgeInsets.all(16), super.key});
  final Widget child;
  final EdgeInsets padding;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: RpgCardBase(
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          color: rpgendaSurface,
          border: Border.all(color: rpgendaSurfaceBorder, width: 2),
        ),
        child: Material(type: MaterialType.transparency, child: child),
      ),
    ),
  );
}

/// Draws the base of a card under [child]: black, with a dark outline and a light line
/// along its top ("Rectangle 18" in the Figma components).
class RpgCardBase extends StatelessWidget {
  const RpgCardBase({required this.child, this.height = 18, super.key});
  final Widget child;
  final double height;
  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _CardBasePainter(height),
    child: Padding(
      padding: EdgeInsets.only(bottom: height),
      child: child,
    ),
  );
}

class _CardBasePainter extends CustomPainter {
  const _CardBasePainter(this.height);
  final double height;
  @override
  void paint(Canvas canvas, Size size) {
    final top = size.height - height;
    final paint = Paint()..isAntiAlias = false;
    canvas.drawRect(
      Rect.fromLTRB(0, top, size.width, size.height),
      paint..color = const Color(0xFF252118),
    );
    canvas.drawRect(
      Rect.fromLTRB(2, top, size.width - 2, size.height - 2),
      paint..color = const Color(0xFF060606),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, top, size.width, 2),
      paint..color = const Color(0xFF6B6248),
    );
  }

  @override
  bool shouldRepaint(_CardBasePainter old) => old.height != height;
}

/// A filter or muscle-group chip (Figma component "Filtro"): a 31 px face over the card
/// base. Selected, it stays pressed down, with only 6 px of the base showing.
class RpgFilterChip extends StatelessWidget {
  const RpgFilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    super.key,
  });
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    enabled: onTap != null,
    child: Opacity(
      opacity: onTap == null && !selected ? 0.5 : 1,
      child: Padding(
        padding: EdgeInsets.only(top: selected ? 12 : 0),
        child: RpgCardBase(
          height: selected ? 6 : 18,
          child: Material(
            color: rpgendaSurface,
            shape: Border.all(color: selected ? rpgendaOrange : rpgendaSurfaceBorder, width: 2),
            child: InkWell(
              onTap: onTap,
              child: SizedBox(
                height: 31,
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Text(
                        label,
                        maxLines: 1,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          height: 20 / 12,
                          leadingDistribution: TextLeadingDistribution.even,
                          fontWeight: FontWeight.w500,
                          fontVariations: [FontVariation('wght', 500)],
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class RpgInputFrame extends StatelessWidget {
  const RpgInputFrame({required this.child, super.key});
  final Widget child;
  @override
  Widget build(BuildContext context) => Stack(
    children: [
      child,
      Positioned.fill(
        child: IgnorePointer(child: SvgPicture.asset('${rpgAssets}0dd76.svg', fit: BoxFit.fill)),
      ),
    ],
  );
}

InputDecoration rpgInput(String label) => InputDecoration(
  labelText: label,
  counterText: '',
  filled: true,
  fillColor: rpgendaBackground,
  border: const OutlineInputBorder(borderRadius: BorderRadius.zero),
  enabledBorder: const OutlineInputBorder(
    borderRadius: BorderRadius.zero,
    borderSide: BorderSide(color: rpgendaOrange),
  ),
  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
);

/// A text field with a placeholder instead of a label (Figma component "Campo"), to go
/// inside an [RpgInputFrame]. Type with [rpgFieldText].
InputDecoration rpgField(String placeholder) => rpgInput(placeholder).copyWith(
  floatingLabelBehavior: FloatingLabelBehavior.never,
  isDense: true,
  labelStyle: rpgFieldText.copyWith(color: const Color(0xFF6B6B6B)),
  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
);

/// The box of a number in the exercise editor: no label, a 2 px orange border.
InputDecoration rpgNumberField() => const InputDecoration(
  counterText: '',
  isDense: true,
  filled: true,
  fillColor: rpgendaBackground,
  border: OutlineInputBorder(
    borderRadius: BorderRadius.zero,
    borderSide: BorderSide(color: rpgendaOrange, width: 2),
  ),
  enabledBorder: OutlineInputBorder(
    borderRadius: BorderRadius.zero,
    borderSide: BorderSide(color: rpgendaOrange, width: 2),
  ),
  focusedBorder: OutlineInputBorder(
    borderRadius: BorderRadius.zero,
    borderSide: BorderSide(color: rpgendaText, width: 2),
  ),
  contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 5),
);

Future<bool> rpgConfirm(
  BuildContext context,
  String title,
  String message, {
  String accept = 'Confirmar',
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(accept)),
        ],
      ),
    ) ??
    false;

void rpgError(BuildContext context, Object error) {
  final message = error.toString().replaceFirst(
    RegExp(r'^(Invalid argument\(s\)|Bad state|Exception): '),
    '',
  );
  ProviderScope.containerOf(context, listen: false).read(rpgSfxProvider).play(RpgSound.error);
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

class RpgPage extends StatelessWidget {
  const RpgPage({required this.backdrop, required this.child, this.footer, super.key});
  final RpgBackdrop backdrop;
  final Widget child;
  final Widget? footer;
  @override
  Widget build(BuildContext context) => RpgBackground(
    backdrop,
    child: Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  Expanded(child: child),
                  if (footer != null)
                    Padding(padding: const EdgeInsets.only(top: 24, bottom: 24), child: footer),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// The confirm and cancel pair at the bottom of a page ("footer" in the Figma frames): the
/// confirm button has a fixed width and the "x" sits at the far end. Both buttons share
/// one height: the label shrinks to stay on one line instead of wrapping and outgrowing
/// the cancel button.
class RpgFooterActions extends StatelessWidget {
  const RpgFooterActions({
    required this.label,
    required this.onConfirm,
    required this.cancelLabel,
    required this.onCancel,
    this.tone = PixelButtonTone.primary,
    this.confirmWidth = 259,
    super.key,
  });
  final String label;
  final VoidCallback? onConfirm;
  final String cancelLabel;
  final VoidCallback? onCancel;
  final PixelButtonTone tone;

  /// 259 for the blue "Botão", 198 for the grey "botao edicao". Narrower on a small phone.
  final double confirmWidth;
  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Flexible(
          child: SizedBox(
            width: confirmWidth,
            child: PixelButton(
              tone: tone,
              onPressed: onConfirm,
              child: FittedBox(fit: BoxFit.scaleDown, child: Text(label, maxLines: 1)),
            ),
          ),
        ),
        const SizedBox(width: 24),
        PixelCloseButton(semanticLabel: cancelLabel, onPressed: onCancel),
      ],
    ),
  );
}

class Paper extends StatelessWidget {
  const Paper({required this.child, this.overlay = false, super.key});
  final Widget child;
  final bool overlay;
  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      SpriteCrop(
        '8dde8.png',
        scaleX: overlay ? 1.5773 : 1.6493,
        scaleY: overlay ? 1.5773 : 1.6171,
        left: overlay ? -.2886 : -.3269,
        top: overlay ? -.2886 : -.3099,
      ),
      DefaultTextStyle(
        style: const TextStyle(color: questInk, fontFamily: 'Mokgech', fontSize: 24),
        child: child,
      ),
    ],
  );
}

/// The seven hearts of the header. A beat runs along them every few seconds.
class _Hearts extends ConsumerStatefulWidget {
  const _Hearts();
  @override
  ConsumerState<_Hearts> createState() => _HeartsState();
}

class _HeartsState extends ConsumerState<_Hearts> with SingleTickerProviderStateMixin {
  late final _beat = AnimationController(vsync: this, duration: const Duration(seconds: 4));

  @override
  void dispose() {
    _beat.dispose();
    super.dispose();
  }

  /// The wave takes the first second of the cycle, one heart after another.
  double _swell(int heart) {
    final beat = (_beat.value * 4 - heart * 0.09) / 0.36;
    return beat > 0 && beat < 1 ? 1 + 0.28 * math.sin(beat * math.pi) : 1;
  }

  @override
  Widget build(BuildContext context) {
    final on = rpgMotionOn(context, ref);
    if (on && !_beat.isAnimating) {
      _beat.repeat();
    } else if (!on && _beat.isAnimating) {
      _beat
        ..stop()
        ..value = 0;
    }
    return AnimatedBuilder(
      animation: _beat,
      builder: (context, _) => Row(
        children: [
          for (var i = 0; i < 7; i++)
            Padding(
              padding: const EdgeInsets.only(right: 3),
              child: Transform.scale(
                scale: _swell(i),
                child: SvgPicture.asset('${rpgAssets}1b253.svg', width: 14.45, height: 13.137),
              ),
            ),
        ],
      ),
    );
  }
}

class RpgPlayerHeader extends ConsumerWidget {
  const RpgPlayerHeader({this.cheers = 0, super.key});

  /// The hero jumps each time this number changes: a set done, an exercise finished.
  final int cheers;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Padding(
    // The portrait is 84 px (three screen pixels for each of its own): with this, the
    // header keeps the 112 px it always had, and the hero has room to jump.
    padding: const EdgeInsets.fromLTRB(24, 14, 24, 14),
    child: Row(
      children: [
        // The portrait stands free on the scene, with no frame, and opens its own screen.
        Semantics(
          button: true,
          label: 'Personagem',
          child: InkWell(
            onTap: () {
              ref.read(rpgSfxProvider).play(RpgSound.hop);
              Navigator.push(
                context,
                MaterialPageRoute<void>(builder: (_) => const RpgHeroScreen()),
              );
            },
            child: RpgHeroSprite(
              ref.watch(rpgendaProvider.select((data) => data.value?.hero)) ?? const RpgHeroLook(),
              size: 84,
              hops: cheers,
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                ref.watch(rpgAccountProvider).value?.username ?? 'Aventureiro',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontFamily: 'Inter', fontSize: 22, color: Colors.white),
              ),
              const SizedBox(height: 8),
              const _Hearts(),
            ],
          ),
        ),
        const SizedBox(
          width: 70,
          height: 54,
          child: SpriteCrop('82e17.png', scaleX: 3.7352, scaleY: 5.302, left: -.74, top: -.0697),
        ),
      ],
    ),
  );
}
