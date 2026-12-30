import 'package:material_ui/material_ui.dart';
import 'package:wger/features/rpgenda/models.dart';
import 'package:wger/features/rpgenda/widgets/design.dart';

class RpgHistory extends StatelessWidget {
  const RpgHistory({required this.data});
  final RpgendaData data;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(24),
    child: Column(
      children: [
        const RpgHeading('Mochila', back: false),
        const Text('Histórico de treinos concluídos'),
        const SizedBox(height: 20),
        Expanded(
          child: data.history.isEmpty
              ? const Center(child: Text('Nenhum treino concluído ainda.'))
              : ListView(
                  children: [
                    for (final s in data.history.reversed)
                      RpgPanel(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(s.quest.name, style: pixelTitle),
                            Text(
                              '${s.ended!.day}/${s.ended!.month}/${s.ended!.year} • ${s.sets.where((s) => s.done).length}/${s.sets.length} séries',
                            ),
                            Text('${s.ended!.difference(s.started).inMinutes} min'),
                          ],
                        ),
                      ),
                  ],
                ),
        ),
      ],
    ),
  );
}
