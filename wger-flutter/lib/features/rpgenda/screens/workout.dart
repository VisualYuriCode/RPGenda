import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wger/features/rpgenda/controller.dart';
import 'package:wger/features/rpgenda/models.dart';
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
  final _fields = <String, GlobalKey<_SetFieldState>>{};
  bool _busy = false;
  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      for (final key in _fields.values) {
        await key.currentState?.commit();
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
    final data = ref.watch(rpgendaProvider).requireValue;
    final active = data.active;
    if (active == null) {
      return const Scaffold(body: Center(child: Text('Treino concluído.')));
    }
    return RpgPage(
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
          const RpgPlayerHeader(),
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
          for (var i = 0; i < active.quest.exercises.length; i++) _exercise(data, active, i),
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
    final done = indices.every((i) => active.sets[i].done);
    final name = data.exercise(p.exerciseId)?.name ?? 'Exercício';
    return RpgPanel(
      key: _keys.putIfAbsent(p.exerciseId, () => GlobalKey()),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(name, style: pixelTitle.copyWith(fontSize: 32))),
              if (done) const Icon(Icons.check_circle, color: Color(0xFF65C366)),
            ],
          ),
          const SizedBox(height: 16),
          for (var number = 0; number < indices.length; number++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  SizedBox(
                    width: 58,
                    child: Text('Série ${number + 1}', style: const TextStyle(fontSize: 12)),
                  ),
                  Expanded(
                    child: _SetField(
                      key: _fields.putIfAbsent(
                        '${indices[number]}-reps',
                        () => GlobalKey<_SetFieldState>(),
                      ),
                      value: active.sets[indices[number]].reps.toDouble(),
                      label: 'Reps',
                      decimal: false,
                      enabled: !_busy,
                      onSave: (v) => ref
                          .read(rpgendaProvider.notifier)
                          .editSet(indices[number], reps: v.toInt()),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _SetField(
                      key: _fields.putIfAbsent(
                        '${indices[number]}-weight',
                        () => GlobalKey<_SetFieldState>(),
                      ),
                      value: active.sets[indices[number]].weight,
                      label: 'kg',
                      decimal: true,
                      enabled: !_busy,
                      onSave: (v) =>
                          ref.read(rpgendaProvider.notifier).editSet(indices[number], weight: v),
                    ),
                  ),
                  const SizedBox(width: 6),
                  IconButton(
                    tooltip: 'Concluir série ${number + 1} de $name',
                    onPressed: _busy
                        ? null
                        : () => _run(
                            () => ref
                                .read(rpgendaProvider.notifier)
                                .editSet(indices[number], done: !active.sets[indices[number]].done),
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
          Row(
            children: [
              TextButton(
                onPressed: _busy
                    ? null
                    : () => _run(() => ref.read(rpgendaProvider.notifier).addSet(p.exerciseId)),
                child: const Text('+ série'),
              ),
              const Spacer(),
              TextButton(
                onPressed: !done
                    ? null
                    : () {
                        final next = position + 1;
                        if (next < active.quest.exercises.length) {
                          final c = _keys[active.quest.exercises[next].exerciseId]?.currentContext;
                          if (c != null) {
                            Scrollable.ensureVisible(
                              c,
                              duration: const Duration(milliseconds: 300),
                            );
                          }
                        } else {
                          _finish();
                        }
                      },
                child: Text(done ? 'Cabei ✓' : 'Cabei'),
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
    required this.onSave,
    super.key,
  });
  final double value;
  final String label;
  final bool decimal, enabled;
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

  double? _submitted;
  Future<void> commit() async {
    final v = double.tryParse(_text.text.replaceAll(',', '.'));
    if (v == null ||
        !v.isFinite ||
        v < (widget.decimal ? 0 : 1) ||
        v > 3000 ||
        (!widget.decimal && v != v.roundToDouble())) {
      throw ArgumentError('Informe um valor válido entre ${widget.decimal ? 0 : 1} e 3000.');
    }
    if (v != widget.value && v != _submitted) {
      _submitted = v;
      try {
        await widget.onSave(v);
      } catch (_) {
        _submitted = null;
        rethrow;
      }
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
      fillColor: const Color(0xFFAA2BFF),
      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
    ),
    keyboardType: TextInputType.numberWithOptions(decimal: widget.decimal),
    onSubmitted: (_) => _focus.unfocus(),
  );
}
