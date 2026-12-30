import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wger/features/rpgenda/models/rpgenda_data.dart';
import 'package:wger/features/rpgenda/providers/rpgenda_controller.dart';
import 'package:wger/features/rpgenda/quests/screens/quest_editor_screen.dart';
import 'package:wger/features/rpgenda/quests/widgets/quest_confirmation.dart';
import 'package:wger/features/rpgenda/theme.dart';
import 'package:wger/features/rpgenda/widgets/background.dart';
import 'package:wger/features/rpgenda/widgets/design.dart';
import 'package:wger/features/rpgenda/widgets/pixel_button.dart';

class RpgQuestsScreen extends StatelessWidget {
  const RpgQuestsScreen({required this.data, super.key});
  final RpgendaData data;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 24),
    child: Column(
      children: [
        RpgHeading(
          'Minhas quests',
          back: false,
          style: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.bold, fontSize: 30),
          trailing: PixelButton(
            tone: PixelButtonTone.action,
            semanticLabel: 'Nova quest',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(builder: (_) => const RpgQuestEditor()),
            ),
            child: SvgPicture.asset('${rpgAssets}aeab8.svg', width: 29.116, height: 28.094),
          ),
        ),
        Align(alignment: Alignment.centerLeft, child: Text('${data.quests.length} quests')),
        const SizedBox(height: 20),
        Expanded(
          child: data.quests.isEmpty
              ? const Center(
                  child: Text('Crie sua primeira quest no botão +.', textAlign: TextAlign.center),
                )
              : ListView.builder(
                  itemCount: data.quests.length,
                  itemBuilder: (context, i) {
                    final q = data.quests[i];
                    final now = DateTime.now();
                    final done = data.history
                        .where(
                          (s) =>
                              s.quest.id == q.id &&
                              s.ended != null &&
                              DateUtils.isSameDay(s.ended, now),
                        )
                        .length;
                    return Padding(
                      // With the 8 px every card leaves below it, the 20 px of "quests-list".
                      padding: const EdgeInsets.only(bottom: 12),
                      child: RpgPanel(
                        padding: EdgeInsets.zero,
                        child: InkWell(
                          onTap: () => showQuest(context, q),
                          child: SizedBox(
                            height: 173,
                            child: Row(
                              children: [
                                Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Transform.rotate(
                                    angle: -.0675,
                                    child: SizedBox(
                                      width: 105,
                                      height: 145,
                                      child: Paper(
                                        child: Padding(
                                          padding: const EdgeInsets.all(15),
                                          child: Center(
                                            child: Text(
                                              q.name,
                                              textAlign: TextAlign.center,
                                              style: const TextStyle(fontSize: 22),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.fromLTRB(0, 16, 8, 12),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          q.name,
                                          style: const TextStyle(
                                            fontFamily: 'GrapeSoda',
                                            fontSize: 30,
                                          ),
                                          maxLines: 2,
                                        ),
                                        const SizedBox(height: 8),
                                        Row(
                                          children: [
                                            SvgPicture.asset(
                                              '${rpgAssets}7920b.svg',
                                              width: 20,
                                              height: 20,
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              '${q.exercises.length} exercícios',
                                              style: const TextStyle(fontSize: 11),
                                            ),
                                          ],
                                        ),
                                        const Spacer(),
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Container(
                                                padding: const EdgeInsets.symmetric(vertical: 5),
                                                alignment: Alignment.center,
                                                decoration: BoxDecoration(
                                                  border: Border.all(color: rpgendaOrange),
                                                ),
                                                child: Text(
                                                  '$done/1 hoje',
                                                  style: const TextStyle(fontSize: 11),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            IconButton(
                                              tooltip: 'Editar quest ${q.name}',
                                              style: IconButton.styleFrom(
                                                backgroundColor: const Color(0xFF403C32),
                                                shape: const RoundedRectangleBorder(),
                                              ),
                                              onPressed: () => Navigator.push(
                                                context,
                                                MaterialPageRoute<void>(
                                                  builder: (_) => RpgQuestEditor(quest: q),
                                                ),
                                              ),
                                              icon: SvgPicture.asset(
                                                '${rpgAssets}5655b.svg',
                                                width: 19.59,
                                                height: 19.1,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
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

Future<void> showQuest(BuildContext context, RpgQuest quest) => showDialog<void>(
  context: context,
  builder: (_) => RpgQuestConfirmation(quest: quest, questPicker: (_) => _QuestPicker()),
);

class _QuestPicker extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) => RpgBackground(
    RpgBackdrop.quests,
    child: Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('Escolher quest')),
      body: SafeArea(child: RpgQuestsScreen(data: ref.watch(rpgendaProvider).requireValue)),
    ),
  );
}
