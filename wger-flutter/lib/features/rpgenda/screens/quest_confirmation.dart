import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wger/features/rpgenda/controller.dart';
import 'package:wger/features/rpgenda/models.dart';
import 'package:wger/features/rpgenda/screens/quests_screen.dart';
import 'package:wger/features/rpgenda/screens/workout_screen.dart';
import 'package:wger/features/rpgenda/widgets/background.dart';
import 'package:wger/features/rpgenda/widgets/design.dart';

Future<void> showQuest(BuildContext context, RpgQuest quest) => showDialog<void>(
  context: context,
  builder: (_) => _QuestConfirmation(quest: quest),
);

class _QuestConfirmation extends ConsumerStatefulWidget {
  const _QuestConfirmation({required this.quest});
  final RpgQuest quest;
  @override
  ConsumerState<_QuestConfirmation> createState() => _QuestConfirmationState();
}

class _QuestConfirmationState extends ConsumerState<_QuestConfirmation> {
  bool _busy = false;
  @override
  Widget build(BuildContext context) {
    final data = ref.watch(rpgendaProvider).requireValue;
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 377, maxHeight: 570),
        child: Paper(
          overlay: true,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(38, 36, 38, 30),
            child: Column(
              children: [
                const Text('Quest', style: TextStyle(fontSize: 20)),
                const SizedBox(height: 12),
                Text(
                  widget.quest.name,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 30),
                ),
                const SizedBox(height: 20),
                Expanded(
                  child: ListView(
                    children: [
                      for (final p in widget.quest.exercises)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                data.exercise(p.exerciseId)?.name ?? 'Exercício',
                                style: const TextStyle(fontSize: 16),
                              ),
                              Text(
                                '${p.reps} reps × ${p.sets} séries • ${p.weight} kg',
                                style: const TextStyle(fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: questInk,
                    side: const BorderSide(color: questInk),
                    shape: const RoundedRectangleBorder(),
                  ),
                  onPressed: _busy
                      ? null
                      : () async {
                          final navigator = Navigator.of(context);
                          setState(() => _busy = true);
                          try {
                            await ref.read(rpgendaProvider.notifier).selectQuest(widget.quest.id);
                            await ref.read(rpgendaProvider.notifier).startQuest(widget.quest.id);
                            if (mounted) {
                              navigator.pop();
                              navigator.push(
                                MaterialPageRoute<void>(builder: (_) => const RpgWorkoutScreen()),
                              );
                            }
                          } catch (e) {
                            if (context.mounted) {
                              rpgError(context, e);
                            }
                          } finally {
                            if (mounted) {
                              setState(() => _busy = false);
                            }
                          }
                        },
                  child: Text(
                    _busy ? 'Iniciando…' : 'Aceitar quest',
                    style: const TextStyle(fontFamily: 'Mokgech', fontSize: 24),
                  ),
                ),
                TextButton(
                  onPressed: _busy
                      ? null
                      : () {
                          Navigator.pop(context);
                          Navigator.push(
                            context,
                            MaterialPageRoute<void>(builder: (_) => _QuestPicker()),
                          );
                        },
                  child: const Text(
                    'Trocar treino',
                    style: TextStyle(color: questInk, fontFamily: 'Mokgech', fontSize: 20),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _QuestPicker extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) => RpgBackground(
    RpgBackdrop.quests,
    child: Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('Escolher quest')),
      body: SafeArea(child: RpgQuests(data: ref.watch(rpgendaProvider).requireValue)),
    ),
  );
}
