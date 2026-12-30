import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wger/features/rpgenda/catalogue/screens/catalogue_screen.dart';
import 'package:wger/features/rpgenda/models/rpgenda_data.dart';
import 'package:wger/features/rpgenda/providers/rpgenda_controller.dart';
import 'package:wger/features/rpgenda/quests/screens/exercise_prescription_screen.dart';
import 'package:wger/features/rpgenda/widgets/design.dart';
import 'package:wger/features/rpgenda/widgets/pixel_button.dart';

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
