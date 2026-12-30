import 'package:material_ui/material_ui.dart';
import 'package:wger/features/rpgenda/theme.dart';

enum PixelButtonTone { primary, action, danger, completed }

/// A keyboard-accessible button with the two-layer construction from Figma.
class PixelButton extends StatelessWidget {
  const PixelButton({
    required this.child,
    required this.onPressed,
    this.tone = PixelButtonTone.primary,
    this.semanticLabel,
    this.compact = false,
    super.key,
  });

  final Widget child;
  final VoidCallback? onPressed;
  final PixelButtonTone tone;
  final String? semanticLabel;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final (face, edge, shadow) = switch (tone) {
      PixelButtonTone.primary => (rpgendaBlue, const Color(0xFF81A0FF), const Color(0xFF002186)),
      PixelButtonTone.action => (rpgendaOrange, const Color(0xFFBF3500), const Color(0xFF792200)),
      PixelButtonTone.danger => (
        const Color(0xFFEB0100),
        const Color(0xFFDD4A15),
        const Color(0xFF6B0101),
      ),
      PixelButtonTone.completed => (
        const Color(0xFF6ABE30),
        const Color(0xFF323C39),
        const Color(0xFF4B692F),
      ),
    };
    return Semantics(
      label: semanticLabel,
      child: Opacity(
        opacity: onPressed == null ? 0.5 : 1,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: DecoratedBox(
            decoration: BoxDecoration(
              boxShadow: [BoxShadow(color: shadow, offset: const Offset(0, 10))],
            ),
            child: OutlinedButton(
              onPressed: onPressed,
              style: OutlinedButton.styleFrom(
                backgroundColor: face,
                disabledBackgroundColor: face,
                foregroundColor: Colors.white,
                disabledForegroundColor: Colors.white,
                minimumSize: Size(48, compact ? 30 : 46),
                // The shadow is drawn around the whole button box. With the padded tap
                // target a compact button is laid out 48 tall, so its shadow came out
                // twice as thick as the others.
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                padding: EdgeInsets.symmetric(
                  horizontal: compact ? 8 : 16,
                  vertical: compact ? 4 : 10,
                ),
                side: BorderSide(color: edge, width: 2),
                shape: const RoundedRectangleBorder(),
                textStyle: TextStyle(
                  fontFamily: 'GrapeSoda',
                  fontWeight: FontWeight.bold,
                  fontSize: compact ? 20 : 26,
                ),
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
