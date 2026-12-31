import 'package:material_ui/material_ui.dart';
import 'package:wger/features/rpgenda/theme.dart';
import 'package:wger/features/rpgenda/widgets/ambience.dart';

/// The pixel-art scene behind each screen. The images are 144x320 (9:20) and are drawn
/// by `tool/rpgenda_backgrounds/`.
enum RpgBackdrop {
  splash('splash'),
  home('home'),
  quests('quests'),
  workout('workout'),
  questEditor('quest_editor'),
  exerciseEditor('exercise_editor'),
  catalogue('catalogue'),
  history('history'),
  settings('settings');

  const RpgBackdrop(this.file);
  final String file;
  String get asset => 'assets/rpgenda/backgrounds/$file.png';
}

/// Paints a [RpgBackdrop] behind [child], which should be a `Scaffold` with a transparent
/// background. The scene sits outside the scaffold so that it runs under the status bar and
/// does not rescale when the keyboard opens. On a wide window it keeps to the 500 px column
/// of the content instead of stretching a phone-shaped image across the screen.
class RpgBackground extends StatelessWidget {
  const RpgBackground(this.backdrop, {required this.child, super.key});
  final RpgBackdrop backdrop;
  final Widget child;
  @override
  Widget build(BuildContext context) => ColoredBox(
    color: rpgendaBackground,
    child: Stack(
      fit: StackFit.expand,
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: Image.asset(
              backdrop.asset,
              width: double.infinity,
              height: double.infinity,
              fit: BoxFit.cover,
              filterQuality: FilterQuality.none,
              excludeFromSemantics: true,
            ),
          ),
        ),
        RpgAmbience(backdrop),
        child,
      ],
    ),
  );
}
