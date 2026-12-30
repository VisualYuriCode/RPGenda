import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wger/core/local_mode.dart';
import 'package:wger/features/rpgenda/models/rpgenda_data.dart';
import 'package:wger/features/rpgenda/providers/rpgenda_controller.dart';
import 'package:wger/features/rpgenda/theme.dart';
import 'package:wger/features/rpgenda/widgets/background.dart';
import 'package:wger/features/rpgenda/widgets/design.dart';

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
      backdrop: RpgBackdrop.catalogue,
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RpgHeading(replacing ? 'Trocar exercício' : 'Todos os Exercícios', back: !selecting),
          // 49 px: the 31 px face of a "Filtro" chip plus its 18 px base.
          SizedBox(
            height: 49,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: rpgMuscleGroups.length + 1,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final group = index == 0 ? '' : rpgMuscleGroups[index - 1];
                return SizedBox(
                  width: 109.5,
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: RpgFilterChip(
                      label: index == 0 ? 'Todos' : group,
                      selected: _group == group,
                      onTap: () => setState(() => _group = group),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 24),
          RpgInputFrame(
            child: TextField(
              style: rpgFieldText,
              decoration: rpgField('Buscar exercício'),
              onChanged: (v) => setState(() => _search = v),
            ),
          ),
          const SizedBox(height: 24),
          RpgSectionLabel(
            !selecting || replacing
                ? '${items.length} exercícios'
                : 'Exercícios selecionados (${_selected.length})',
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
                          contentPadding: const EdgeInsets.only(left: 12, right: 12),
                          title: Text(
                            e.name,
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 14,
                              height: 20 / 14,
                              fontWeight: FontWeight.w500,
                              fontVariations: [FontVariation('wght', 500)],
                              color: rpgendaText,
                            ),
                          ),
                          subtitle: Text(e.group, style: rpgFieldLabel.copyWith(fontSize: 12)),
                          selected: replacing && _selected.contains(e.id),
                          leading: widget.selected == null
                              ? null
                              : Checkbox(
                                  value: _selected.contains(e.id),
                                  semanticLabel: 'Selecionar ${e.name}',
                                  onChanged: (_) => _select(e.id),
                                ),
                          onTap: selecting ? () => _select(e.id) : null,
                          trailing: replacing && _selected.contains(e.id)
                              ? const Icon(Icons.check)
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
