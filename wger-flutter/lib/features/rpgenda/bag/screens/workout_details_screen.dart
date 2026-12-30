import 'package:material_ui/material_ui.dart';
import 'package:wger/features/rpgenda/models/rpgenda_data.dart';
import 'package:wger/features/rpgenda/widgets/background.dart';
import 'package:wger/features/rpgenda/widgets/design.dart';

String formatWorkoutDuration(RpgWorkout workout) {
  final elapsed = workout.ended!.difference(workout.started);
  final minutes = elapsed.isNegative ? 0 : elapsed.inMinutes;
  return minutes >= 60 ? '${minutes ~/ 60} h ${minutes % 60} min' : '$minutes min';
}

class RpgWorkoutDetailsScreen extends StatelessWidget {
  const RpgWorkoutDetailsScreen({required this.workout, required this.data, super.key});

  final RpgWorkout workout;
  final RpgendaData data;

  String _formatDateTime(DateTime instant) {
    final date = instant.toLocal();
    String twoDigits(int value) => value.toString().padLeft(2, '0');
    return '${twoDigits(date.day)}/${twoDigits(date.month)}/${date.year}'
        ' às ${twoDigits(date.hour)}:${twoDigits(date.minute)}';
  }

  String _formatWeight(double weight) =>
      (weight == weight.truncateToDouble() ? '${weight.toInt()}' : '$weight').replaceAll('.', ',');

  @override
  Widget build(BuildContext context) {
    final setsByExercise = <int, List<RpgSet>>{};
    for (final row in workout.sets) {
      (setsByExercise[row.exerciseId] ??= []).add(row);
    }
    final completed = workout.sets.where((set) => set.done).length;
    final exercises = {
      for (final exercise in workout.quest.exercises) exercise.exerciseId,
      ...setsByExercise.keys,
    };
    return RpgPage(
      backdrop: RpgBackdrop.history,
      child: ListView(
        children: [
          RpgHeading(workout.quest.name),
          RpgPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Resumo do treino', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Text('Início em ${_formatDateTime(workout.started)}'),
                Text('Fim em ${_formatDateTime(workout.ended!)}'),
                Text('Duração de ${formatWorkoutDuration(workout)}'),
                Text(
                  '${exercises.length} ${exercises.length == 1 ? 'exercício' : 'exercícios'}'
                  ' • $completed/${workout.sets.length} séries concluídas',
                ),
              ],
            ),
          ),
          for (final id in exercises)
            _exerciseCard(data.exercise(id)?.name ?? 'Exercício', setsByExercise[id] ?? const []),
        ],
      ),
    );
  }

  Widget _exerciseCard(String name, List<RpgSet> rows) {
    return RpgPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(name, style: pixelTitle.copyWith(fontSize: 24)),
          const SizedBox(height: 8),
          Text('${rows.where((set) => set.done).length}/${rows.length} séries concluídas'),
          for (final (index, row) in rows.indexed)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                row.done
                    ? 'Série ${index + 1} • ${row.reps} reps • ${_formatWeight(row.weight)} kg'
                    : 'Série ${index + 1} • Pendente',
              ),
            ),
        ],
      ),
    );
  }
}
