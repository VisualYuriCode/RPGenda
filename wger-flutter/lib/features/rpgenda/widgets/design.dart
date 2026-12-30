import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wger/features/rpgenda/theme.dart';
import 'package:wger/features/rpgenda/widgets/pixel_button.dart';

const rpgAssets = 'assets/rpgenda/';
const questInk = Color(0xFF292016);
const pixelTitle = TextStyle(fontFamily: 'GrapeSoda', fontSize: 40, color: Colors.white);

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
          const SizedBox(height: 18),
        ],
        Row(
          children: [
            Expanded(child: Text(title, style: style ?? pixelTitle)),
            ?trailing,
          ],
        ),
      ],
    ),
  );
}

class RpgPanel extends StatelessWidget {
  const RpgPanel({required this.child, this.padding = const EdgeInsets.all(16), super.key});
  final Widget child;
  final EdgeInsets padding;
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 18),
    padding: padding,
    decoration: BoxDecoration(
      color: rpgendaSurface,
      border: Border.all(color: rpgendaSurfaceBorder),
      boxShadow: const [BoxShadow(color: Colors.black, offset: Offset(0, 10))],
    ),
    child: Material(type: MaterialType.transparency, child: child),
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
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

class RpgPage extends StatelessWidget {
  const RpgPage({required this.child, this.footer, super.key});
  final Widget child;
  final Widget? footer;
  @override
  Widget build(BuildContext context) => Scaffold(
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
                  Padding(padding: const EdgeInsets.only(top: 12, bottom: 20), child: footer),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// The confirm and cancel pair at the bottom of a page. Both buttons share one height:
/// the label shrinks to stay on one line instead of wrapping and outgrowing the cancel button.
class RpgFooterActions extends StatelessWidget {
  const RpgFooterActions({
    required this.label,
    required this.onConfirm,
    required this.cancelLabel,
    required this.onCancel,
    super.key,
  });
  final String label;
  final VoidCallback? onConfirm;
  final String cancelLabel;
  final VoidCallback? onCancel;
  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: PixelButton(
            onPressed: onConfirm,
            child: FittedBox(fit: BoxFit.scaleDown, child: Text(label, maxLines: 1)),
          ),
        ),
        const SizedBox(width: 12),
        SizedBox(
          width: 56,
          child: PixelButton(
            tone: PixelButtonTone.danger,
            semanticLabel: cancelLabel,
            onPressed: onCancel,
            child: const Text('x'),
          ),
        ),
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

class RpgPlayerHeader extends StatelessWidget {
  const RpgPlayerHeader({super.key});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
    child: Row(
      children: [
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(border: Border.all(color: Colors.white, width: 2)),
          child: const SpriteCrop(
            'f6805.png',
            scaleX: 2.5093,
            scaleY: 2.5093,
            left: -.6481,
            top: -.3791,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Aventureiro',
                style: TextStyle(fontFamily: 'Inter', fontSize: 22, color: Colors.white),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (var i = 0; i < 7; i++)
                    Padding(
                      padding: const EdgeInsets.only(right: 3),
                      child: SvgPicture.asset(
                        '${rpgAssets}1b253.svg',
                        width: 14.45,
                        height: 13.137,
                      ),
                    ),
                ],
              ),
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
