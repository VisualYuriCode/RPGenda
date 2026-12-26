import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wger/core/local_mode.dart';
import 'package:wger/features/rpgenda/controller.dart';
import 'package:wger/features/rpgenda/models.dart';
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

class RpgQuestEditor extends ConsumerStatefulWidget {
  const RpgQuestEditor({this.quest, super.key});
  final RpgQuest? quest;
  @override
  ConsumerState<RpgQuestEditor> createState() => _RpgQuestEditorState();
}

class _RpgQuestEditorState extends ConsumerState<RpgQuestEditor> {
  late final _name = TextEditingController(text: widget.quest?.name ?? '');
  late final List<RpgPrescription> _entries = [...?widget.quest?.exercises];
  bool _busy = false, _dirty = false, _leaving = false;
  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _leave() async {
    if (_busy) {
      return;
    }
    if (!_dirty ||
        await rpgConfirm(
          context,
          'Descartar alterações?',
          'As alterações desta quest ainda não foram salvas.',
          accept: 'Descartar',
        )) {
      if (mounted) {
        setState(() => _leaving = true);
        Navigator.pop(context);
      }
    }
  }

  Future<void> _select() async {
    final ids = await Navigator.push<List<int>>(
      context,
      MaterialPageRoute(
        builder: (_) => RpgCatalogue(selected: _entries.map((p) => p.exerciseId).toList()),
      ),
    );
    if (ids == null || !mounted) {
      return;
    }
    final data = ref.read(rpgendaProvider).requireValue;
    setState(() {
      final old = {for (final p in _entries) p.exerciseId: p};
      _entries
        ..clear()
        ..addAll(ids.map((id) => old[id] ?? data.exercise(id)!.prescription()));
      _dirty = true;
    });
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    try {
      await ref
          .read(rpgendaProvider.notifier)
          .saveQuest(id: widget.quest?.id, name: _name.text, exercises: _entries);
      if (mounted) {
        setState(() => _leaving = true);
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        rpgError(context, e);
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(rpgendaProvider).requireValue;
    return PopScope(
      canPop: _leaving || (!_dirty && !_busy),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _leave();
        }
      },
      child: RpgPage(
        footer: Row(
          children: [
            Expanded(
              child: PixelButton(
                onPressed: _busy ? null : _save,
                child: Text(
                  _busy
                      ? 'Salvando…'
                      : widget.quest == null
                      ? 'Criar quest'
                      : 'Salvar',
                ),
              ),
            ),
            const SizedBox(width: 12),
            PixelButton(
              tone: PixelButtonTone.danger,
              onPressed: _busy ? null : _leave,
              semanticLabel: 'Cancelar quest',
              child: const Text('x'),
            ),
          ],
        ),
        child: Column(
          children: [
            RpgHeading(widget.quest?.name ?? 'Criando quest', onBack: _leave),
            RpgInputFrame(
              child: TextField(
                controller: _name,
                decoration: rpgInput(
                  'Nome da quest',
                ).copyWith(floatingLabelBehavior: FloatingLabelBehavior.never),
                maxLength: 20,
                onChanged: (_) => setState(() => _dirty = true),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(child: Text('${_entries.length} exercícios')),
                PixelButton(
                  tone: PixelButtonTone.action,
                  compact: true,
                  onPressed: _busy ? null : _select,
                  child: const Text('Adicionar'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: _entries.isEmpty
                  ? const Center(child: Text('Adicione os exercícios desta quest.'))
                  : ReorderableListView.builder(
                      itemCount: _entries.length,
                      onReorderItem: (oldIndex, newIndex) => setState(() {
                        _entries.insert(newIndex, _entries.removeAt(oldIndex));
                        _dirty = true;
                      }),
                      itemBuilder: (context, i) {
                        final p = _entries[i];
                        final e = data.exercise(p.exerciseId)!;
                        return RpgPanel(
                          key: ValueKey(p.exerciseId),
                          padding: EdgeInsets.zero,
                          child: ListTile(
                            title: Text(
                              e.name,
                              style: const TextStyle(fontFamily: 'GrapeSoda', fontSize: 28),
                            ),
                            subtitle: Text(
                              '${e.group} • ${p.sets} séries × ${p.reps} reps • ${p.weight} kg',
                              style: const TextStyle(fontSize: 11),
                            ),
                            onTap: () async {
                              final edited = await Navigator.push<RpgPrescription>(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => RpgExerciseEditor(exercise: e, prescription: p),
                                ),
                              );
                              if (edited != null && mounted) {
                                setState(() {
                                  _entries[i] = edited;
                                  _dirty = true;
                                });
                              }
                            },
                            trailing: IconButton(
                              tooltip: 'Remover ${e.name}',
                              onPressed: () => setState(() {
                                _entries.removeAt(i);
                                _dirty = true;
                              }),
                              icon: const Icon(Icons.close),
                            ),
                          ),
                        );
                      },
                    ),
            ),
            if (_entries.isNotEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 12),
                child: Text(
                  'Toque para configurar. Segure para reordenar.',
                  style: TextStyle(fontSize: 11),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class RpgExerciseEditor extends ConsumerStatefulWidget {
  const RpgExerciseEditor({this.exercise, this.prescription, super.key});
  final RpgExercise? exercise;
  final RpgPrescription? prescription;
  @override
  ConsumerState<RpgExerciseEditor> createState() => _RpgExerciseEditorState();
}

class _RpgExerciseEditorState extends ConsumerState<RpgExerciseEditor> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.exercise?.name ?? '');
  late final _sets = TextEditingController(
    text: '${widget.prescription?.sets ?? widget.exercise?.sets ?? 3}',
  );
  late final _reps = TextEditingController(
    text: '${widget.prescription?.reps ?? widget.exercise?.reps ?? 8}',
  );
  late final _weight = TextEditingController(
    text: '${widget.prescription?.weight ?? widget.exercise?.weight ?? 0}',
  );
  late String? _group = widget.exercise?.group;
  bool _busy = false, _dirty = false, _leaving = false;
  bool get _identityEditable =>
      widget.prescription == null &&
      (widget.exercise == null || (localMode && widget.exercise!.custom));
  @override
  void dispose() {
    for (final c in [_name, _sets, _reps, _weight]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _leave() async {
    if (_busy) {
      return;
    }
    if (!_dirty ||
        await rpgConfirm(
          context,
          'Descartar alterações?',
          'As alterações deste exercício ainda não foram salvas.',
          accept: 'Descartar',
        )) {
      if (mounted) {
        setState(() => _leaving = true);
        Navigator.pop(context);
      }
    }
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) {
      return;
    }
    if (_group == null) {
      rpgError(context, 'Selecione o grupo muscular.');
      return;
    }
    final sets = int.parse(_sets.text), reps = int.parse(_reps.text);
    final weight = double.parse(_weight.text.replaceAll(',', '.'));
    setState(() => _busy = true);
    try {
      if (widget.prescription != null) {
        final p = widget.prescription!.copyWith(sets: sets, reps: reps, weight: weight);
        setState(() => _leaving = true);
        Navigator.pop(context, p);
        return;
      }
      await ref
          .read(rpgendaProvider.notifier)
          .saveExercise(
            RpgExercise(
              id: widget.exercise?.id ?? 0,
              name: _name.text,
              group: _group!,
              custom: widget.exercise?.custom ?? true,
              sets: sets,
              reps: reps,
              weight: weight,
            ),
          );
      if (mounted) {
        setState(() => _leaving = true);
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        rpgError(context, e);
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Widget _number(String label, TextEditingController c, {bool decimal = false, int max = 3000}) =>
      Expanded(
        child: TextFormField(
          key: ValueKey(label),
          controller: c,
          decoration: rpgInput(label),
          keyboardType: TextInputType.numberWithOptions(decimal: decimal),
          onChanged: (_) => setState(() => _dirty = true),
          validator: (v) {
            final n = num.tryParse((v ?? '').replaceAll(',', '.'));
            return n == null ||
                    !n.isFinite ||
                    n < (decimal ? 0 : 1) ||
                    n > max ||
                    (!decimal && n != n.roundToDouble())
                ? 'Inválido'
                : null;
          },
        ),
      );
  @override
  Widget build(BuildContext context) => PopScope(
    canPop: _leaving || (!_dirty && !_busy),
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) {
        _leave();
      }
    },
    child: RpgPage(
      footer: Row(
        children: [
          Expanded(
            child: PixelButton(
              onPressed: _busy ? null : _save,
              child: Text(
                _busy
                    ? 'Salvando…'
                    : widget.exercise == null
                    ? 'Criar exercício'
                    : 'Salvar',
              ),
            ),
          ),
          const SizedBox(width: 12),
          PixelButton(
            tone: PixelButtonTone.danger,
            semanticLabel: 'Cancelar exercício',
            onPressed: _busy ? null : _leave,
            child: const Text('x'),
          ),
        ],
      ),
      child: Form(
        key: _form,
        child: ListView(
          children: [
            RpgHeading(widget.exercise?.name ?? 'Criando exercício', onBack: _leave),
            if (_identityEditable)
              RpgInputFrame(
                child: TextFormField(
                  controller: _name,
                  readOnly: !_identityEditable,
                  maxLength: 80,
                  decoration: rpgInput(
                    'Nome do exercício',
                  ).copyWith(floatingLabelBehavior: FloatingLabelBehavior.never),
                  onChanged: (_) => setState(() => _dirty = true),
                  validator: (v) =>
                      (v?.trim().length ?? 0) < 3 ? 'Use pelo menos 3 caracteres.' : null,
                ),
              ),
            const SizedBox(height: 24),
            const Text('Grupo muscular'),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, c) => Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final g in rpgMuscleGroups)
                    SizedBox(
                      width: (c.maxWidth - 16) / 3,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          foregroundColor: _group == g ? Colors.white : rpgendaText,
                          backgroundColor: _group == g ? rpgendaOrange : rpgendaSurface,
                          shape: const RoundedRectangleBorder(),
                        ),
                        onPressed: !_identityEditable
                            ? null
                            : () => setState(() {
                                _group = g;
                                _dirty = true;
                              }),
                        child: Text(
                          g,
                          style: TextStyle(color: _group == g ? Colors.white : rpgendaText),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 30),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _number('Séries', _sets, max: 30),
                const SizedBox(width: 12),
                _number('Reps', _reps),
                const SizedBox(width: 12),
                _number('Peso (kg)', _weight, decimal: true),
              ],
            ),
            const SizedBox(height: 24),
            Text(
              widget.prescription != null
                  ? 'Configuração apenas para esta quest.'
                  : 'Valores iniciais para adicionar este exercício às próximas quests.',
              style: const TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
    ),
  );
}
