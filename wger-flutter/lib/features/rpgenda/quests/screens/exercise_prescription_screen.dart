import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wger/core/local_mode.dart';
import 'package:wger/features/rpgenda/models/rpgenda_data.dart';
import 'package:wger/features/rpgenda/providers/rpgenda_controller.dart';
import 'package:wger/features/rpgenda/theme.dart';
import 'package:wger/features/rpgenda/widgets/design.dart';
import 'package:wger/features/rpgenda/widgets/pixel_button.dart';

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
