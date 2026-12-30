import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wger/core/local_mode.dart';
import 'package:wger/features/rpgenda/models/rpgenda_data.dart';
import 'package:wger/features/rpgenda/providers/rpgenda_controller.dart';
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
  String _group = '';

  String _normalize(String value) => value
      .toLowerCase()
      .replaceAll(RegExp('[áàâãä]'), 'a')
      .replaceAll(RegExp('[éèêë]'), 'e')
      .replaceAll(RegExp('[íìîï]'), 'i')
      .replaceAll(RegExp('[óòôõö]'), 'o')
      .replaceAll(RegExp('[úùûü]'), 'u')
      .replaceAll('ç', 'c');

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
    final query = _normalize(_search.trim());
    final items = data.exercises
        .where(
          (e) =>
              (!localMode || e.sourceId != null) &&
              !(widget.replacementExclusions?.contains(e.id) ?? false) &&
              (_group.isEmpty || e.group == _group) &&
              (query.isEmpty || _normalize(e.name).contains(query)),
        )
        .toList();
    return RpgPage(
      footer: !selecting
          ? null
          : Row(
              children: [
                Expanded(
                  child: PixelButton(
                    onPressed: _selected.isEmpty
                        ? null
                        : () => Navigator.pop(
                            context,
                            replacing ? _selected.single : _selected.toList(),
                          ),
                    child: Text(replacing ? 'Confirmar troca' : 'Adicionar selecionados'),
                  ),
                ),
                const SizedBox(width: 12),
                PixelButton(
                  tone: PixelButtonTone.danger,
                  semanticLabel: 'Cancelar seleção',
                  onPressed: () => Navigator.pop(context),
                  child: const Text('x'),
                ),
              ],
            ),
      child: Column(
        children: [
          RpgHeading(replacing ? 'Trocar exercício' : 'Todos os Exercícios', back: !selecting),
          RpgInputFrame(
            child: TextField(
              decoration: rpgInput('Buscar exercício'),
              onChanged: (v) => setState(() => _search = v),
            ),
          ),
          DropdownButton<String>(
            value: _group,
            isExpanded: true,
            onChanged: (group) => setState(() => _group = group ?? ''),
            items: [
              const DropdownMenuItem(value: '', child: Text('Todos os grupos')),
              for (final group in rpgMuscleGroups)
                DropdownMenuItem(value: group, child: Text(group)),
            ],
          ),
          const SizedBox(height: 12),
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
                          subtitle: Text(e.group),
                          selected: replacing && _selected.contains(e.id),
                          leading: widget.selected == null
                              ? null
                              : Checkbox(
                                  value: _selected.contains(e.id),
                                  semanticLabel: 'Selecionar ${e.name}',
                                  onChanged: (_) => _select(e.id),
                                ),
                          onTap: selecting ? () => _select(e.id) : null,
                          trailing: replacing
                              ? (_selected.contains(e.id) ? const Icon(Icons.check) : null)
                              : null,
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
