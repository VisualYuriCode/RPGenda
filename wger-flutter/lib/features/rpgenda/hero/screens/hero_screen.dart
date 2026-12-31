import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wger/features/rpgenda/feel/sfx.dart';
import 'package:wger/features/rpgenda/hero/hero_art.dart';
import 'package:wger/features/rpgenda/hero/hero_look.dart';
import 'package:wger/features/rpgenda/hero/hero_sprite.dart';
import 'package:wger/features/rpgenda/providers/rpgenda_controller.dart';
import 'package:wger/features/rpgenda/theme.dart';
import 'package:wger/features/rpgenda/widgets/background.dart';
import 'package:wger/features/rpgenda/widgets/design.dart';

/// Where the user chooses who they play as: the class, then its colours.
class RpgHeroScreen extends ConsumerStatefulWidget {
  const RpgHeroScreen({super.key});
  @override
  ConsumerState<RpgHeroScreen> createState() => _RpgHeroScreenState();
}

class _RpgHeroScreenState extends ConsumerState<RpgHeroScreen> {
  late RpgHeroLook _look = ref.read(rpgendaProvider).value?.hero ?? const RpgHeroLook();
  var _hops = 0;
  var _saving = false;

  /// Every choice is answered by the hero itself: it jumps in its new look.
  void _choose(RpgHeroLook look, {RpgSound sound = RpgSound.tab}) {
    ref.read(rpgSfxProvider).play(sound);
    setState(() {
      _look = look;
      _hops++;
    });
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await ref.read(rpgendaProvider.notifier).setHero(_look);
      if (mounted) {
        Navigator.pop(context);
      }
    } on Object catch (error) {
      if (mounted) {
        setState(() => _saving = false);
        rpgError(context, error);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final kind = _look.kindData;
    return RpgPage(
      backdrop: RpgBackdrop.home,
      footer: RpgFooterActions(
        label: _saving ? 'Salvando…' : 'Salvar',
        onConfirm: _saving ? null : _save,
        cancelLabel: 'Cancelar',
        onCancel: _saving ? null : () => Navigator.pop(context),
      ),
      child: ListView(
        children: [
          const RpgHeading('Personagem', back: false),
          RpgPanel(
            child: Row(
              children: [
                Semantics(
                  button: true,
                  label: 'Fazer o personagem pular',
                  child: InkWell(
                    onTap: () => _choose(_look, sound: RpgSound.hop),
                    child: Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: RpgHeroSprite(_look, size: 112, hops: _hops),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          kind.name,
                          maxLines: 1,
                          style: const TextStyle(
                            fontFamily: 'GrapeSoda',
                            fontSize: 34,
                            height: 1,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(kind.motto, style: rpgFieldLabel),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          const RpgSectionLabel('Classe'),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, box) {
              const gap = 8.0;
              final width = (box.maxWidth - gap * 3) / 4;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (final option in rpgHeroKinds)
                    SizedBox(
                      width: width,
                      child: _Choice(
                        label: option.name,
                        selected: option.id == kind.id,
                        onTap: () => _choose(RpgHeroLook.of(option)),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(0, 6, 0, 2),
                          child: RpgHeroSprite(
                            option.id == kind.id ? _look : RpgHeroLook.of(option),
                            size: 56,
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 20),
          _Swatches(
            title: 'Pele',
            colors: [for (final c in rpgHeroSkins) (name: c.name, color: Color(c.main))],
            selected: _look.skin,
            onSelect: (index) => _choose(_look.copyWith(skin: index)),
          ),
          if (kind.showsHair)
            _Swatches(
              title: 'Cabelo',
              colors: [for (final c in rpgHeroHairs) (name: c.name, color: Color(c.main))],
              selected: _look.hair,
              onSelect: (index) => _choose(_look.copyWith(hair: index)),
            ),
          _Swatches(
            title: 'Roupa',
            colors: [for (final c in rpgHeroColors) (name: c.name, color: Color(c.tones[2]))],
            selected: _look.color,
            onSelect: (index) => _choose(_look.copyWith(color: index)),
          ),
        ],
      ),
    );
  }
}

/// A tile of the class grid: the card of the lists, with an orange border when chosen.
class _Choice extends StatelessWidget {
  const _Choice({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.child,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: RpgCardBase(
      height: 6,
      child: Material(
        color: selected ? const Color(0xFF3A3020) : rpgendaSurface,
        shape: Border.all(color: selected ? rpgendaOrange : rpgendaSurfaceBorder, width: 2),
        child: InkWell(
          onTap: onTap,
          child: Column(
            children: [
              child,
              Padding(
                padding: const EdgeInsets.fromLTRB(2, 2, 2, 6),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: TextStyle(
                      fontFamily: 'PixelifySans',
                      fontSize: 12,
                      color: selected ? Colors.white : const Color(0xB3FFFFFF),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// A row of colours to pick from, with the name of the chosen one beside the title.
class _Swatches extends StatelessWidget {
  const _Swatches({
    required this.title,
    required this.colors,
    required this.selected,
    required this.onSelect,
  });
  final String title;
  final List<({String name, Color color})> colors;
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RpgSectionLabel('$title: ${colors[selected.clamp(0, colors.length - 1)].name}'),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var i = 0; i < colors.length; i++)
              Semantics(
                button: true,
                selected: i == selected,
                label: '$title ${colors[i].name}',
                child: InkWell(
                  onTap: () => onSelect(i),
                  child: Container(
                    width: 36,
                    height: 36,
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: rpgendaSurface,
                      border: Border.all(
                        color: i == selected ? rpgendaOrange : rpgendaSurfaceBorder,
                        width: 2,
                      ),
                    ),
                    child: ColoredBox(color: colors[i].color),
                  ),
                ),
              ),
          ],
        ),
      ],
    ),
  );
}
