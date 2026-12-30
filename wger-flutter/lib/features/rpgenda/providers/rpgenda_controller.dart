import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wger/core/local_mode.dart';
import 'package:wger/features/routines/models/day.dart';
import 'package:wger/features/rpgenda/models/rpgenda_data.dart';
import 'package:wger/features/rpgenda/providers/rpgenda_repository.dart';
import 'package:wger/features/rpgenda/providers/wger_gateway.dart';

final rpgendaProvider = AsyncNotifierProvider<RpgendaController, RpgendaData>(
  RpgendaController.new,
);

class RpgendaController extends AsyncNotifier<RpgendaData> {
  Future<void> _tail = Future.value();
  @override
  Future<RpgendaData> build() async {
    final saved = await ref.watch(rpgendaRepositoryProvider).load(includeCatalogue: localMode);
    return localMode ? saved : ref.read(rpgendaGatewayProvider).load(saved);
  }

  Future<void> _change(Future<RpgendaData> Function(RpgendaData) action) {
    final task = _tail.then((_) async {
      final next = await action(state.requireValue);
      await ref.read(rpgendaRepositoryProvider).save(next);
      state = AsyncData(next);
    });
    _tail = task.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return task;
  }

  int _nextId(Iterable<int> ids) => ids.fold<int>(0, (min, id) => id < min ? id : min) - 1;

  Future<void> setAgendaEnabled(bool enabled) =>
      _change((data) async => data.copyWith(agendaEnabled: enabled));

  Future<void> toggleRestWeekday(int weekday) => _change((data) async {
    final days = {...data.restWeekdays};
    if (!days.remove(weekday)) {
      days.add(weekday);
    }
    return data.copyWith(restWeekdays: days);
  });

  Future<void> selectQuest(int id) => _change((data) async {
    if (!data.quests.any((q) => q.id == id)) {
      throw StateError('Quest não encontrada.');
    }
    return data.copyWith(selectedQuestId: id);
  });

  Future<void> saveQuest({
    int? id,
    required String name,
    required List<RpgPrescription> exercises,
  }) => _change((data) async {
    final clean = name.trim();
    if (clean.length < Day.MIN_LENGTH_NAME || clean.length > Day.MAX_LENGTH_NAME) {
      throw ArgumentError('O nome da quest deve ter de 3 a 20 caracteres.');
    }
    if (exercises.isEmpty) {
      throw ArgumentError('Selecione pelo menos um exercício.');
    }
    if (exercises.map((p) => p.exerciseId).toSet().length != exercises.length) {
      throw ArgumentError('Cada exercício deve aparecer uma vez na quest.');
    }
    for (final p in exercises) {
      _validate(p.sets, p.reps, p.weight);
      if (data.exercise(p.exerciseId) == null) {
        throw ArgumentError('Exercício não encontrado.');
      }
    }
    final old = id == null ? null : data.quests.firstWhere((q) => q.id == id);
    var quest = RpgQuest(
      day:
          old?.day.copyWith(name: clean) ??
          Day(
            id: _nextId(data.quests.map((q) => q.id)),
            routineId: data.routineId,
            name: clean,
            order: data.quests.length + 1,
          ),
      exercises: List.of(exercises),
    );
    if (!localMode) {
      quest = await ref.read(rpgendaGatewayProvider).saveQuest(quest, old);
    }
    final quests = [...data.quests];
    if (old == null) {
      quests.add(quest);
    } else {
      quests[quests.indexOf(old)] = quest;
    }
    return data.copyWith(
      quests: quests,
      routineId: quest.day.routineId,
      selectedQuestId: data.selectedQuestId ?? quest.id,
    );
  });

  Future<void> saveExercise(RpgExercise exercise) => _change((data) async {
    if (exercise.name.trim().length < 3 || exercise.name.trim().length > 80) {
      throw ArgumentError('Informe um nome de 3 a 80 caracteres.');
    }
    if (!rpgMuscleGroups.contains(exercise.group)) {
      throw ArgumentError('Selecione o grupo muscular.');
    }
    _validate(exercise.sets, exercise.reps, exercise.weight);
    var saved = RpgExercise(
      id: exercise.id == 0 ? _nextId(data.exercises.map((e) => e.id)) : exercise.id,
      name: exercise.name.trim(),
      group: exercise.group,
      custom: exercise.custom,
      sets: exercise.sets,
      reps: exercise.reps,
      weight: exercise.weight,
    );
    if (!localMode) {
      saved = await ref
          .read(rpgendaGatewayProvider)
          .saveExercise(saved, data.exercise(exercise.id));
    }
    return data.copyWith(exercises: [...data.exercises.where((e) => e.id != saved.id), saved]);
  });

  Future<void> startQuest(int id) => _change((data) async {
    if (data.active != null) {
      if (data.active!.quest.id == id) {
        return data;
      }
      throw StateError('Conclua ou retome o treino em andamento antes de iniciar outro.');
    }
    final quest = data.quests.firstWhere((q) => q.id == id);
    if (quest.exercises.isEmpty) {
      throw StateError('Adicione exercícios à quest antes de iniciar.');
    }
    final sets = [
      for (final p in quest.exercises)
        for (var i = 0; i < p.sets; i++)
          RpgSet(exerciseId: p.exerciseId, reps: p.reps, weight: p.weight),
    ];
    var workout = RpgWorkout(quest: quest, started: DateTime.now(), sets: sets);
    if (!localMode) {
      workout = await ref.read(rpgendaGatewayProvider).start(workout);
    }
    return data.copyWith(active: workout, selectedQuestId: id);
  });

  Future<void> editSet(int index, {int? reps, double? weight, bool? done}) => _change((data) async {
    final active = data.active;
    if (active == null || index < 0 || index >= active.sets.length) {
      throw StateError('Série não encontrada.');
    }
    final old = active.sets[index];
    _validate(1, reps ?? old.reps, weight ?? old.weight);
    var next = old.copyWith(
      reps: reps,
      weight: weight,
      done: done,
      entered: old.entered || reps != null || weight != null,
    );
    if (!localMode) {
      next = await ref.read(rpgendaGatewayProvider).persistSet(active, index, next);
    }
    final sets = [...active.sets]..[index] = next;
    return data.copyWith(active: active.copyWith(sets: sets));
  });

  Future<void> completeExercise(int exerciseId, {bool toggle = false}) => _change((data) async {
    final active = data.active;
    if (active == null) {
      throw StateError('Nenhum treino em andamento.');
    }
    final indices = [
      for (var i = 0; i < active.sets.length; i++)
        if (active.sets[i].exerciseId == exerciseId) i,
    ];
    if (indices.isEmpty) {
      throw StateError('Preencha pelo menos uma linha do exercício');
    }
    final current = indices.map((i) => active.sets[i]).toList();
    if (current.every((set) => set.done)) {
      if (!toggle) {
        return data;
      }
      final sets = [...active.sets];
      for (final index in indices) {
        final next = sets[index].copyWith(done: false, entered: true);
        sets[index] = localMode
            ? next
            : await ref.read(rpgendaGatewayProvider).persistSet(active, index, next);
      }
      return data.copyWith(active: active.copyWith(sets: sets));
    }
    final entered = current.where((set) => set.done || set.entered);
    List<RpgSet> previous = [];
    for (final workout in data.history.reversed) {
      final rows = workout.sets.where((set) => set.exerciseId == exerciseId).toList();
      if (rows.any((set) => set.done)) {
        previous = rows;
        break;
      }
    }
    if (previous.isEmpty && entered.isEmpty) {
      throw StateError('Preencha pelo menos uma linha do exercício');
    }

    final sets = [...active.sets];
    for (var number = 0; number < current.length; number++) {
      final old = current[number];
      if (old.done) {
        continue;
      }
      final fallback = previous.isEmpty
          ? entered.last
          : number < previous.length && previous[number].done
          ? previous[number]
          : previous.lastWhere((set) => set.done);
      final source = old.entered ? old : fallback;
      _validate(1, source.reps, source.weight);
      sets[indices[number]] = old.copyWith(reps: source.reps, weight: source.weight, done: true);
    }
    if (!localMode) {
      final gateway = ref.read(rpgendaGatewayProvider);
      for (final index in indices.where((i) => !active.sets[i].done)) {
        sets[index] = await gateway.persistSet(active, index, sets[index]);
      }
    }
    return data.copyWith(active: active.copyWith(sets: sets));
  });

  Future<void> replaceExercise(int exerciseId, int replacementId) => _change((data) async {
    final active = data.active;
    if (active == null) {
      throw StateError('Nenhum treino em andamento.');
    }
    final exercises = [...active.quest.exercises];
    final position = exercises.indexWhere((p) => p.exerciseId == exerciseId);
    if (position == -1) {
      throw StateError('Exercício não encontrado no treino.');
    }
    if (exercises.any((p) => p.exerciseId == replacementId)) {
      throw ArgumentError('Este exercício já está no treino.');
    }
    final replacement = data.exercise(replacementId);
    if (replacement == null) {
      throw ArgumentError('Exercício não encontrado no catálogo.');
    }

    final current = active.sets.where((set) => set.exerciseId == exerciseId);
    final completed = current.where((set) => set.done).length;
    final pending = current.length - completed;
    if (pending == 0) {
      throw StateError('Este exercício não tem séries pendentes para trocar.');
    }
    final prescription = replacement.prescription().copyWith(sets: pending);
    _validate(prescription.sets, prescription.reps, prescription.weight);

    if (completed == 0) {
      exercises[position] = prescription;
    } else {
      exercises[position] = exercises[position].copyWith(sets: completed);
      exercises.insert(position + 1, prescription);
    }
    final sets = active.sets.map((set) {
      if (set.exerciseId == exerciseId && !set.done) {
        return RpgSet(
          exerciseId: replacementId,
          reps: prescription.reps,
          weight: prescription.weight,
          rowId: set.rowId,
        );
      }
      return set;
    }).toList();
    final quest = RpgQuest(day: active.quest.day, exercises: exercises);
    return data.copyWith(
      active: active.copyWith(quest: quest, sets: sets),
    );
  });

  Future<void> addSet(int exerciseId) => _change((data) async {
    final active = data.active;
    if (active == null) {
      throw StateError('Nenhum treino em andamento.');
    }
    final prescription = active.quest.exercises.firstWhere((p) => p.exerciseId == exerciseId);
    final existing = active.sets.where((s) => s.exerciseId == exerciseId).toList();
    if (existing.length >= 30) {
      throw StateError('Limite de 30 séries por exercício.');
    }
    final last = existing.lastOrNull;
    var nextRowId = 0;
    for (var i = 0; i < active.sets.length; i++) {
      final id = active.rowIdentity(i);
      if (id >= nextRowId) {
        nextRowId = id + 1;
      }
    }
    return data.copyWith(
      active: active.copyWith(
        sets: [
          ...active.sets,
          RpgSet(
            exerciseId: exerciseId,
            reps: last?.reps ?? prescription.reps,
            weight: last?.weight ?? prescription.weight,
            rowId: nextRowId,
          ),
        ],
      ),
    );
  });

  Future<void> removeSet(int exerciseId, int rowId) => _change((data) async {
    final active = data.active;
    if (active == null) {
      throw StateError('Nenhum treino em andamento.');
    }
    final index = active.sets
        .asMap()
        .entries
        .where(
          (entry) => entry.value.exerciseId == exerciseId && active.rowIdentity(entry.key) == rowId,
        )
        .map((entry) => entry.key)
        .firstOrNull;
    if (index == null) {
      throw StateError('Série não encontrada.');
    }
    if (!localMode) {
      final old = active.sets[index];
      await ref.read(rpgendaGatewayProvider).persistSet(active, index, old.copyWith(done: false));
    }
    final sets = [
      for (var i = 0; i < active.sets.length; i++)
        if (i != index) active.sets[i].copyWith(rowId: active.rowIdentity(i)),
    ];
    return data.copyWith(active: active.copyWith(sets: sets));
  });

  Future<void> finishQuest({bool allowIncomplete = false}) => _change((data) async {
    final active = data.active;
    if (active == null) {
      throw StateError('Nenhum treino em andamento.');
    }
    if (!allowIncomplete && active.sets.any((s) => !s.done)) {
      throw StateError('Existem séries pendentes.');
    }
    if (!active.sets.any((s) => s.done)) {
      throw StateError('Conclua pelo menos uma série antes de finalizar.');
    }
    final finished = active.copyWith(ended: DateTime.now());
    if (!localMode) {
      await ref.read(rpgendaGatewayProvider).finish(finished);
    }
    return data.copyWith(clearActive: true, history: [...data.history, finished]);
  });

  void _validate(int sets, int reps, double weight) {
    if (sets < 1 ||
        sets > 30 ||
        reps < 1 ||
        reps > 3000 ||
        !weight.isFinite ||
        weight < 0 ||
        weight > 3000) {
      throw ArgumentError('Use 1–30 séries, 1–3000 repetições e 0–3000 kg.');
    }
  }
}
