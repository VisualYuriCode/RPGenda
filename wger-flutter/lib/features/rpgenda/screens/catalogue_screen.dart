import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wger/core/local_mode.dart';
import 'package:wger/features/rpgenda/controller.dart';
import 'package:wger/features/rpgenda/models.dart';
import 'package:wger/features/rpgenda/screens/exercise_editor_screen.dart';
import 'package:wger/features/rpgenda/theme.dart';
import 'package:wger/features/rpgenda/widgets/design.dart';
import 'package:wger/features/rpgenda/widgets/pixel_button.dart';

/// The same catalogue supports browsing and selecting into a quest draft.
class RpgCatalogue extends ConsumerStatefulWidget {
  const RpgCatalogue({this.selected, super.key}) : replacementExclusions = null;
  const RpgCatalogue.replacement({required Set<int> excluded, super.key})
    : selected = null,
      replacementExclusions = excluded;

  final List<int>? selected;
  final Set<int>? replacementExclusions;
  @override
  ConsumerState<RpgCatalogue> createState() => _RpgCatalogueState();
}

class _RpgCatalogueState extends ConsumerState<RpgCatalogue> {
  late final _selected = {...?widget.selected};
  String _search = '';
  int _tab = 0;

  void _select(int exerciseId) {
    setState(() {
      if (_selected.remove(exerciseId)) {
        return;
      }
      if (widget.replacementExclusions != null) {
        _selected.clear();
      }
      _selected.add(exerciseId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(rpgendaProvider).requireValue;
    final replacing = widget.replacementExclusions != null;
    final selecting = replacing || widget.selected != null;
    final items = data.exercises
        .where(
          (e) =>
              !(widget.replacementExclusions?.contains(e.id) ?? false) &&
              (_tab == 0 || (_tab == 1 ? e.custom : !e.custom)) &&
              '${e.name} ${e.group}'.toLowerCase().contains(_search.toLowerCase()),
        )
        .toList();
    return RpgPage(
      footer: !selecting
          ? null
          : RpgFooterActions(
              label: replacing ? 'Confirmar troca' : 'Adicionar selecionados',
              onConfirm: _selected.isEmpty
                  ? null
                  : () => Navigator.pop(
                      context,
                      replacing ? _selected.single : _selected.toList(),
                    ),
              cancelLabel: 'Cancelar seleção',
              onCancel: () => Navigator.pop(context),
            ),
      child: Column(
        children: [
          RpgHeading(replacing ? 'Trocar exercício' : 'Todos os Exercícios', back: replacing),
          Row(
            children: [
              for (var i = 0; i < 3; i++)
                Expanded(
                  child: TextButton(
                    style: TextButton.styleFrom(
                      foregroundColor: _tab == i ? rpgendaOrange : rpgendaText,
                      side: BorderSide(color: _tab == i ? rpgendaOrange : Colors.transparent),
                      shape: const RoundedRectangleBorder(),
                    ),
                    onPressed: () => setState(() => _tab = i),
                    child: Text(['Todos', 'Criados', 'Padrão'][i]),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: Text(
                  !selecting || replacing
                      ? '${items.length} exercícios'
                      : '${_selected.length} selecionados',
                ),
              ),
              if (localMode && !replacing)
                PixelButton(
                  tone: PixelButtonTone.action,
                  compact: true,
                  semanticLabel: 'Criar exercício',
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(builder: (_) => const RpgExerciseEditor()),
                  ),
                  child: const Text('Adicionar'),
                ),
            ],
          ),
          const SizedBox(height: 12),
          RpgInputFrame(
            child: TextField(
              decoration: rpgInput('Buscar exercício'),
              onChanged: (v) => setState(() => _search = v),
            ),
          ),
          const SizedBox(height: 24),
          Expanded(
            child: items.isEmpty
                ? const Center(child: Text('Nenhum exercício encontrado.'))
                : ListView.builder(
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final e = items[index];
                      return RpgPanel(
                        padding: EdgeInsets.zero,
                        child: ListTile(
                          dense: true,
                          contentPadding: const EdgeInsets.only(left: 12, right: 4),
                          title: Text(
                            e.name,
                            style: const TextStyle(fontFamily: 'Inter', fontSize: 14),
                          ),
                          selected: replacing && _selected.contains(e.id),
                          leading: widget.selected == null
                              ? null
                              : Checkbox(
                                  value: _selected.contains(e.id),
                                  semanticLabel: 'Selecionar ${e.name}',
                                  onChanged: (_) => _select(e.id),
                                ),
                          onTap: selecting ? () => _select(e.id) : () => _edit(e),
                          trailing: replacing
                              ? (_selected.contains(e.id) ? const Icon(Icons.check) : null)
                              : IconButton(
                                  tooltip: 'Editar ${e.name}',
                                  icon: SvgPicture.asset(
                                    '${rpgAssets}5655b.svg',
                                    width: 19.59,
                                    height: 19.1,
                                  ),
                                  onPressed: () => _edit(e),
                                ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  void _edit(RpgExercise e) => Navigator.push(
    context,
    MaterialPageRoute<void>(builder: (_) => RpgExerciseEditor(exercise: e)),
  );
}
