import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wger/features/rpgenda/feel/sfx.dart';
import 'package:wger/features/rpgenda/widgets/design.dart';

class RpgNavigation extends ConsumerWidget {
  const RpgNavigation({required this.selected, required this.onSelect});
  final int selected;
  final ValueChanged<int> onSelect;

  // Resting icon sizes. The selected tab takes the wide slot and grows by
  // [_selectedScale], which is the size of the scroll on the Figma Home.
  static const _iconSizes = [Size(56, 62), Size(63.74, 62.29), Size(66, 34), Size(56, 62)];
  static const _selectedScale = 1.4;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
    child: SizedBox(
      height: 90,
      child: Row(
        children: [
          for (var i = 0; i < 4; i++)
            Expanded(
              flex: selected == i ? 3 : 2,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Semantics(
                  selected: selected == i,
                  child: Tooltip(
                    message: ['Mochila', 'Início', 'Minhas quests', 'Configurações'][i],
                    child: InkWell(
                      onTap: () {
                        if (selected != i) {
                          ref.read(rpgSfxProvider).play(RpgSound.tab);
                        }
                        onSelect(i);
                      },
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 0,
                            height: 75.329,
                            child: Row(
                              children: [
                                Transform.flip(
                                  flipX: true,
                                  child: SvgPicture.asset(
                                    '${rpgAssets}5e0d3.svg',
                                    width: 14.738,
                                    height: 75.329,
                                  ),
                                ),
                                Expanded(
                                  child: SvgPicture.asset(
                                    '$rpgAssets${selected == i
                                        ? '0ba10.svg'
                                        : i == 0
                                        ? 'ee27b.svg'
                                        : 'a3b6c.svg'}',
                                    fit: BoxFit.fill,
                                  ),
                                ),
                                SvgPicture.asset(
                                  '${rpgAssets}3346a.svg',
                                  width: 14.738,
                                  height: 75.329,
                                ),
                              ],
                            ),
                          ),
                          Positioned.fill(
                            child: Center(
                              child: Opacity(
                                opacity: selected == i ? 1 : .85,
                                // The chosen icon pops up to its size instead of jumping.
                                child: TweenAnimationBuilder<double>(
                                  tween: Tween(end: selected == i ? _selectedScale : 1),
                                  duration: const Duration(milliseconds: 220),
                                  curve: Curves.easeOutBack,
                                  builder: (context, scale, child) =>
                                      SizedBox.fromSize(size: _iconSizes[i] * scale, child: child),
                                  child: i == 2
                                      ? const SpriteCrop(
                                          '023e5.png',
                                          scaleX: 1.0375,
                                          scaleY: 1.3632,
                                          left: -.0187,
                                          top: -.1928,
                                        )
                                      : Image.asset(
                                          '$rpgAssets${['f7467.png', 'a2d07.png', '', '8ed92.png'][i]}',
                                          fit: BoxFit.contain,
                                          filterQuality: FilterQuality.none,
                                        ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}
