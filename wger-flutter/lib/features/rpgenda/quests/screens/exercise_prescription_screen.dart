import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wger/core/local_mode.dart';
import 'package:wger/features/rpgenda/models/rpgenda_data.dart';
import 'package:wger/features/rpgenda/providers/rpgenda_controller.dart';
import 'package:wger/features/rpgenda/widgets/background.dart';
import 'package:wger/features/rpgenda/widgets/design.dart';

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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: rpgFieldLabel),
            const SizedBox(height: 8),
            TextFormField(
              key: ValueKey(label),
              controller: c,
              textAlign: TextAlign.center,
              // Pixelify Sans Medium 22.7 at 80% white, as in the Figma number boxes.
              style: rpgFieldText.copyWith(fontSize: 22.7, color: const Color(0xCCFFFFFF)),
              decoration: rpgNumberField(),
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
          ],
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
      backdrop: RpgBackdrop.exerciseEditor,
      footer: RpgFooterActions(
        label: _busy
            ? 'Salvando…'
            : widget.exercise == null
            ? 'Criar exercício'
            : 'Salvar',
        onConfirm: _busy ? null : _save,
        cancelLabel: 'Cancelar exercício',
        onCancel: _busy ? null : _leave,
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
                  style: rpgFieldText,
                  decoration: rpgField('Nome do exercício'),
                  onChanged: (_) => setState(() => _dirty = true),
                  validator: (v) =>
                      (v?.trim().length ?? 0) < 3 ? 'Use pelo menos 3 caracteres.' : null,
                ),
              ),
            if (_identityEditable) const SizedBox(height: 16),
            const Text('Grupo muscular', style: rpgFieldLabel),
            const SizedBox(height: 8),
            LayoutBuilder(
              builder: (context, c) => Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final g in rpgMuscleGroups)
                    SizedBox(
                      width: (c.maxWidth - 16) / 3,
                      child: RpgFilterChip(
                        label: g,
                        selected: _group == g,
                        onTap: !_identityEditable
                            ? null
                            : () => setState(() {
                                _group = g;
                                _dirty = true;
                              }),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _number('Séries', _sets, max: 30),
                const SizedBox(width: 8),
                _number('Reps', _reps),
                const SizedBox(width: 8),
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
