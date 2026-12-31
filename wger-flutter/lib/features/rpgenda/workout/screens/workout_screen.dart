import 'package:flutter/gestures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wger/features/rpgenda/catalogue/screens/catalogue_screen.dart';
import 'package:wger/features/rpgenda/feel/sfx.dart';
import 'package:wger/features/rpgenda/models/rpgenda_data.dart';
import 'package:wger/features/rpgenda/providers/rpgenda_controller.dart';
import 'package:wger/features/rpgenda/widgets/background.dart';
import 'package:wger/features/rpgenda/widgets/design.dart';
import 'package:wger/features/rpgenda/widgets/pixel_button.dart';

class RpgWorkoutScreen extends ConsumerStatefulWidget {
  const RpgWorkoutScreen({super.key});
  @override
  ConsumerState<RpgWorkoutScreen> createState() => _RpgWorkoutScreenState();
}

class _RpgWorkoutScreenState extends ConsumerState<RpgWorkoutScreen> {
  final _scroll = ScrollController();
  final _keys = <int, GlobalKey>{};
  final _fields = <(int, int, String), GlobalKey<_SetFieldState>>{};
  final _opened = <int>{};
  bool _busy = false;
  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _run(
    Future<void> Function() action, {
    int? exerciseId,
    bool commitFields = true,
  }) async {
    if (_busy) {
      return;
    }
    setState(() => _busy = true);
    try {
      if (commitFields) {
        for (final entry in _fields.entries.toList()) {
          if (exerciseId == null || entry.key.$1 == exerciseId) {
            await entry.value.currentState?.commit();
          }
        }
      }
      await action();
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

  void _scrollToExercise(int exerciseId) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _keys[exerciseId]?.currentContext;
      if (mounted && target != null) {
        Scrollable.ensureVisible(target, duration: const Duration(milliseconds: 300));
      }
    });
  }

  Future<void> _replaceExercise(int exerciseId, RpgWorkout active) async {
    final replacementId = await Navigator.of(context).push<int>(
      MaterialPageRoute(
        builder: (_) => RpgCatalogue.replacement(
          excluded: active.quest.exercises.map((p) => p.exerciseId).toSet(),
        ),
      ),
    );
    if (!mounted || replacementId == null) {
      return;
    }
    await _run(() async {
      await ref.read(rpgendaProvider.notifier).replaceExercise(exerciseId, replacementId);
      _opened.remove(exerciseId);
      _scrollToExercise(replacementId);
    }, commitFields: false);
  }

  Future<void> _updateExercise(int position, Future<void> Function() action) async {
    final before = ref.read(rpgendaProvider).requireValue.active!;
    final id = before.quest.exercises[position].exerciseId;
    final previous = before.sets.where((s) => s.exerciseId == id);
    final wasDone = previous.isNotEmpty && previous.every((s) => s.done);
    await _run(() async {
      await action();
      if (!mounted) {
        return;
      }
      final active = ref.read(rpgendaProvider).requireValue.active!;
      final pending = active.sets.where((s) => !s.done).map((s) => s.exerciseId).toSet();
      if (pending.contains(id)) {
        _opened.remove(id);
      } else if (!wasDone) {
        _opened.remove(id);
        for (final exercise in active.quest.exercises.skip(position + 1)) {
          if (!pending.contains(exercise.exerciseId)) {
            continue;
          }
          _scrollToExercise(exercise.exerciseId);
          break;
        }
      }
    }, exerciseId: id);
  }

  Future<void> _removeSet(int exerciseId, int rowId, int number) async {
    if (_busy ||
        !await rpgConfirm(
          context,
          'Excluir série $number?',
          'Tem certeza que deseja excluir esta série?',
          accept: 'Excluir',
        ) ||
        !mounted) {
      return;
    }
    await _run(
      () => ref.read(rpgendaProvider.notifier).removeSet(exerciseId, rowId),
      commitFields: false,
    );
  }

  /// Sets marked as done since the screen opened: the hero jumps for each.
  var _cheers = 0;

  Future<void> _finish() async {
    final active = ref.read(rpgendaProvider).requireValue.active!;
    final pending = active.sets.where((s) => !s.done).length;
    if (pending > 0 &&
        !await rpgConfirm(
          context,
          'Finalizar com séries pendentes?',
          '$pending séries não foram concluídas. Somente as séries marcadas serão registradas.',
          accept: 'Finalizar',
        )) {
      return;
    }
    await _run(() async {
      await ref.read(rpgendaProvider.notifier).finishQuest(allowIncomplete: pending > 0);
      if (mounted) {
        Navigator.popUntil(context, (route) => route.isFirst);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Treino salvo!')));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    // The workout answers what happens to it: a coin for each set done, a jump from the
    // hero, and the fanfare when the quest is over.
    ref.listen(rpgendaProvider, (before, after) {
      final was = before?.value?.active;
      if (was == null) {
        return;
      }
      final now = after.value?.active;
      final sfx = ref.read(rpgSfxProvider);
      if (now == null) {
        sfx.play(RpgSound.victory);
        return;
      }
      final doneBefore = was.sets.where((s) => s.done).length;
      final doneNow = now.sets.where((s) => s.done).length;
      if (doneNow > doneBefore) {
        sfx.play(RpgSound.set);
        setState(() => _cheers++);
      } else if (doneNow < doneBefore) {
        sfx.play(RpgSound.unset);
      }
    });
    final data = ref.watch(rpgendaProvider).requireValue;
    final active = data.active;
    if (active == null) {
      return const Scaffold(body: Center(child: Text('Treino concluído.')));
    }
    return RpgPage(
      backdrop: RpgBackdrop.workout,
      footer: Row(
        children: [
          Expanded(
            child: PixelButton(
              onPressed: _busy ? null : _finish,
              child: Text(_busy ? 'Salvando…' : 'Acabei'),
            ),
          ),
        ],
      ),
      child: ListView(
        controller: _scroll,
        children: [
          RpgPlayerHeader(cheers: _cheers),
          const Center(
            child: Text('Quest de hoje', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
          const SizedBox(height: 12),
          Center(
            child: Text(
              active.quest.name,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'Marque cada série depois de executá-la. Seu progresso é salvo automaticamente.',
            style: TextStyle(fontSize: 12),
          ),
          const SizedBox(height: 24),
          Column(
            children: [
              for (var i = 0; i < active.quest.exercises.length; i++) _exercise(data, active, i),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'Você pode voltar e retomar este treino pela Home.',
            style: TextStyle(fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _exercise(RpgendaData data, RpgWorkout active, int position) {
    final p = active.quest.exercises[position];
    final indices = [
      for (var i = 0; i < active.sets.length; i++)
        if (active.sets[i].exerciseId == p.exerciseId) i,
    ];
    final done = indices.isNotEmpty && indices.every((i) => active.sets[i].done);
    final name = data.exercise(p.exerciseId)?.name ?? 'Exercício';
    final key = _keys.putIfAbsent(p.exerciseId, () => GlobalKey());
    final title = Row(
      children: [
        Expanded(
          child: Text(name, style: pixelTitle.copyWith(fontSize: done ? 24 : 32, height: 1.1)),
        ),
        IconButton(
          tooltip: done ? 'Desmarcar todas as séries de $name' : 'Marcar todas as séries de $name',
          onPressed: _busy || indices.isEmpty
              ? null
              : () => _updateExercise(
                  position,
                  () => ref
                      .read(rpgendaProvider.notifier)
                      .completeExercise(p.exerciseId, toggle: true),
                ),
          icon: Icon(
            done ? Icons.check_circle : Icons.check_circle_outline,
            color: done ? const Color(0xFF65C366) : null,
          ),
        ),
      ],
    );
    if (done && !_opened.contains(p.exerciseId)) {
      return RpgPanel(
        key: key,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            title,
            const SizedBox(height: 12),
            Center(
              child: PixelButton(
                tone: PixelButtonTone.completed,
                semanticLabel: 'Reabrir $name',
                onPressed: _busy ? null : () => setState(() => _opened.add(p.exerciseId)),
                child: const Text('Cabado'),
              ),
            ),
          ],
        ),
      );
    }
    return RpgPanel(
      key: key,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          title,
          if (!done && indices.isNotEmpty)
            TextButton.icon(
              onPressed: _busy ? null : () => _replaceExercise(p.exerciseId, active),
              icon: const Icon(Icons.swap_horiz),
              label: const Text('Trocar exercício'),
            ),
          const SizedBox(height: 16),
          for (var number = 0; number < indices.length; number++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: RawGestureDetector(
                behavior: HitTestBehavior.opaque,
                gestures: {
                  LongPressGestureRecognizer:
                      GestureRecognizerFactoryWithHandlers<LongPressGestureRecognizer>(
                        () => LongPressGestureRecognizer(duration: const Duration(seconds: 1)),
                        (recognizer) => recognizer.onLongPress = _busy
                            ? null
                            : () => _removeSet(
                                p.exerciseId,
                                active.rowIdentity(indices[number]),
                                number + 1,
                              ),
                      ),
                },
                child: Row(
                  children: [
                    SizedBox(
                      width: 58,
                      child: Text('Série ${number + 1}', style: const TextStyle(fontSize: 12)),
                    ),
                    Expanded(
                      child: _SetField(
                        key: _fields.putIfAbsent(
                          (p.exerciseId, active.rowIdentity(indices[number]), 'reps'),
                          () => GlobalKey<_SetFieldState>(),
                        ),
                        value: active.sets[indices[number]].reps.toDouble(),
                        label: 'Reps',
                        decimal: false,
                        enabled: !_busy,
                        done: active.sets[indices[number]].done,
                        onSave: (v) => ref
                            .read(rpgendaProvider.notifier)
                            .editSet(indices[number], reps: v.toInt()),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _SetField(
                        key: _fields.putIfAbsent(
                          (p.exerciseId, active.rowIdentity(indices[number]), 'weight'),
                          () => GlobalKey<_SetFieldState>(),
                        ),
                        value: active.sets[indices[number]].weight,
                        label: 'kg',
                        decimal: true,
                        enabled: !_busy,
                        done: active.sets[indices[number]].done,
                        onSave: (v) =>
                            ref.read(rpgendaProvider.notifier).editSet(indices[number], weight: v),
                      ),
                    ),
                    const SizedBox(width: 6),
                    IconButton(
                      tooltip: 'Concluir série ${number + 1} de $name',
                      onPressed: _busy
                          ? null
                          : () => _updateExercise(
                              position,
                              () => ref
                                  .read(rpgendaProvider.notifier)
                                  .editSet(
                                    indices[number],
                                    done: !active.sets[indices[number]].done,
                                  ),
                            ),
                      icon: SvgPicture.asset(
                        '$rpgAssets${active.sets[indices[number]].done ? 'c64a4.svg' : 'faf57.svg'}',
                        width: 42,
                        height: 42,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Row(
            children: [
              TextButton(
                onPressed: _busy
                    ? null
                    : () => _updateExercise(
                        position,
                        () => ref.read(rpgendaProvider.notifier).addSet(p.exerciseId),
                      ),
                child: const Text('+ série'),
              ),
              const Spacer(),
              TextButton(
                onPressed: _busy
                    ? null
                    : done
                    ? () => _run(() async {
                        _opened.remove(p.exerciseId);
                      }, exerciseId: p.exerciseId)
                    : () => _updateExercise(
                        position,
                        () => ref.read(rpgendaProvider.notifier).completeExercise(p.exerciseId),
                      ),
                child: Text(done ? 'Recolher' : 'Cabei'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SetField extends StatefulWidget {
  const _SetField({
    required this.value,
    required this.label,
    required this.decimal,
    required this.enabled,
    required this.done,
    required this.onSave,
    super.key,
  });
  final double value;
  final String label;
  final bool decimal, enabled, done;
  final Future<void> Function(double) onSave;
  @override
  State<_SetField> createState() => _SetFieldState();
}

class _SetFieldState extends State<_SetField> {
  late final _text = TextEditingController(text: _format(widget.value));
  late final _focus = FocusNode()..addListener(_onFocus);
  String _format(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toString();
  @override
  void didUpdateWidget(covariant _SetField old) {
    super.didUpdateWidget(old);
    if (!_focus.hasFocus && old.value != widget.value) {
      _text.text = _format(widget.value);
    }
  }

  void _onFocus() {
    if (!_focus.hasFocus) {
      commit().catchError((Object error) {
        if (mounted) {
          rpgError(context, error);
        }
      });
    }
  }

  bool _edited = false;
  Future<void>? _saving;

  Future<void> commit() async {
    final saving = _saving;
    if (saving != null) {
      await saving;
    }
    if (!_edited) {
      return;
    }
    final v = double.tryParse(_text.text.replaceAll(',', '.'));
    if (v == null ||
        !v.isFinite ||
        v < (widget.decimal ? 0 : 1) ||
        v > 3000 ||
        (!widget.decimal && v != v.roundToDouble())) {
      throw ArgumentError('Informe um valor válido entre ${widget.decimal ? 0 : 1} e 3000.');
    }
    _edited = false;
    final task = widget.onSave(v);
    _saving = task;
    try {
      await task;
    } catch (_) {
      _edited = true;
      rethrow;
    } finally {
      _saving = null;
    }
  }

  @override
  void dispose() {
    _focus.removeListener(_onFocus);
    _focus.dispose();
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
    controller: _text,
    focusNode: _focus,
    enabled: widget.enabled,
    style: const TextStyle(fontSize: 14),
    decoration: rpgInput(widget.label).copyWith(
      fillColor: widget.done ? const Color(0xFF344A2D) : const Color(0xFF42403A),
      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
    ),
    keyboardType: TextInputType.numberWithOptions(decimal: widget.decimal),
    onChanged: (_) => _edited = true,
    onSubmitted: (_) => _focus.unfocus(),
  );
}
