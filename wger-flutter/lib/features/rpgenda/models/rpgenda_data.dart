import 'package:wger/features/routines/models/day.dart';
import 'package:wger/features/rpgenda/hero/hero_look.dart';

const rpgMuscleGroups = [
  'Peito',
  'Costas',
  'Pernas',
  'Ombros',
  'Bíceps',
  'Tríceps',
  'Core',
  'Cardio',
  'Glúteos',
  'Panturrilhas',
  'Antebraços',
  'Pescoço',
];

class RpgExercise {
  const RpgExercise({
    required this.id,
    required this.name,
    required this.group,
    this.sourceId,
    this.custom = false,
    this.sets = 3,
    this.reps = 8,
    this.weight = 0,
  });
  final int id;
  final String name;
  final String group;
  final String? sourceId;
  final bool custom;
  final int sets;
  final int reps;
  final double weight;
  RpgPrescription prescription() =>
      RpgPrescription(exerciseId: id, sets: sets, reps: reps, weight: weight);
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'group': group,
    'custom': custom,
    'sets': sets,
    'reps': reps,
    'weight': weight,
  };
  factory RpgExercise.fromJson(Map<String, dynamic> j) => RpgExercise(
    id: j['id'] as int,
    name: j['name'] as String,
    group: j['group'] as String,
    sourceId: j['sourceId'] as String?,
    custom: j['custom'] as bool? ?? false,
    sets: j['sets'] as int? ?? 3,
    reps: j['reps'] as int? ?? 8,
    weight: (j['weight'] as num? ?? 0).toDouble(),
  );
}

class RpgPrescription {
  const RpgPrescription({
    required this.exerciseId,
    this.sets = 3,
    this.reps = 8,
    this.weight = 0,
    this.slotId,
    this.entryId,
  });
  final int exerciseId;
  final int sets;
  final int reps;
  final double weight;
  final int? slotId;
  final int? entryId;
  RpgPrescription copyWith({int? sets, int? reps, double? weight, int? slotId, int? entryId}) =>
      RpgPrescription(
        exerciseId: exerciseId,
        sets: sets ?? this.sets,
        reps: reps ?? this.reps,
        weight: weight ?? this.weight,
        slotId: slotId ?? this.slotId,
        entryId: entryId ?? this.entryId,
      );
  Map<String, dynamic> toJson() => {
    'exerciseId': exerciseId,
    'sets': sets,
    'reps': reps,
    'weight': weight,
    'slotId': slotId,
    'entryId': entryId,
  };
  factory RpgPrescription.fromJson(Map<String, dynamic> j) => RpgPrescription(
    exerciseId: j['exerciseId'] as int,
    sets: j['sets'] as int,
    reps: j['reps'] as int,
    weight: (j['weight'] as num).toDouble(),
    slotId: j['slotId'] as int?,
    entryId: j['entryId'] as int?,
  );
}

/// A quest is a Wger Day, with prescriptions specific to that day.
class RpgQuest {
  const RpgQuest({required this.day, required this.exercises});
  final Day day;
  final List<RpgPrescription> exercises;
  int get id => day.id!;
  String get name => day.name;
  Map<String, dynamic> toJson() => {
    'day': {...day.toJson(), 'id': day.id},
    'exercises': exercises.map((e) => e.toJson()).toList(),
  };
  factory RpgQuest.fromJson(Map<String, dynamic> j) => RpgQuest(
    day: Day.fromJson(j['day'] as Map<String, dynamic>),
    exercises: (j['exercises'] as List)
        .map((e) => RpgPrescription.fromJson(e as Map<String, dynamic>))
        .toList(),
  );
}

class RpgSet {
  const RpgSet({
    required this.exerciseId,
    required this.reps,
    required this.weight,
    this.done = false,
    this.entered = false,
    this.logId,
    this.rowId,
  });
  final int exerciseId;
  final int reps;
  final double weight;
  final bool done;
  final bool entered;
  final String? logId;
  final int? rowId;
  RpgSet copyWith({
    int? reps,
    double? weight,
    bool? done,
    bool? entered,
    String? logId,
    int? rowId,
    bool clearLog = false,
  }) => RpgSet(
    exerciseId: exerciseId,
    reps: reps ?? this.reps,
    weight: weight ?? this.weight,
    done: done ?? this.done,
    entered: entered ?? this.entered,
    logId: clearLog ? null : logId ?? this.logId,
    rowId: rowId ?? this.rowId,
  );
  Map<String, dynamic> toJson() => {
    'exerciseId': exerciseId,
    'reps': reps,
    'weight': weight,
    'done': done,
    'entered': entered,
    'logId': logId,
    if (rowId != null) 'rowId': rowId,
  };
  factory RpgSet.fromJson(Map<String, dynamic> j) => RpgSet(
    exerciseId: j['exerciseId'] as int,
    reps: j['reps'] as int,
    weight: (j['weight'] as num).toDouble(),
    done: j['done'] as bool,
    entered: j['entered'] as bool? ?? false,
    logId: j['logId'] as String?,
    rowId: j['rowId'] as int?,
  );
}

class RpgWorkout {
  const RpgWorkout({
    required this.quest,
    required this.started,
    required this.sets,
    this.ended,
    this.serverSessionId,
  });
  // Snapshot keeps history and the active session stable when a quest is edited.
  final RpgQuest quest;
  final DateTime started;
  final DateTime? ended;
  final List<RpgSet> sets;
  final String? serverSessionId;
  int rowIdentity(int index) => sets[index].rowId ?? index;
  RpgWorkout copyWith({RpgQuest? quest, List<RpgSet>? sets, DateTime? ended}) => RpgWorkout(
    quest: quest ?? this.quest,
    started: started,
    sets: sets ?? this.sets,
    ended: ended ?? this.ended,
    serverSessionId: serverSessionId,
  );
  Map<String, dynamic> toJson() => {
    'quest': quest.toJson(),
    'started': started.toIso8601String(),
    'ended': ended?.toIso8601String(),
    'sets': sets.map((s) => s.toJson()).toList(),
    'serverSessionId': serverSessionId,
  };
  factory RpgWorkout.fromJson(Map<String, dynamic> j) => RpgWorkout(
    quest: RpgQuest.fromJson(j['quest'] as Map<String, dynamic>),
    started: DateTime.parse(j['started'] as String),
    ended: j['ended'] == null ? null : DateTime.parse(j['ended'] as String),
    serverSessionId: j['serverSessionId'] as String?,
    sets: (j['sets'] as List).map((s) => RpgSet.fromJson(s as Map<String, dynamic>)).toList(),
  );
}

class RpgendaData {
  const RpgendaData({
    this.exercises = const [],
    this.quests = const [],
    this.history = const [],
    this.active,
    this.selectedQuestId,
    this.routineId = -1,
    this.agendaEnabled = false,
    this.restWeekdays = const {},
    this.hero = const RpgHeroLook(),
  });
  final List<RpgExercise> exercises;
  final List<RpgQuest> quests;
  final List<RpgWorkout> history;
  final RpgWorkout? active;
  final int? selectedQuestId;
  final int routineId;
  final bool agendaEnabled;
  final Set<int> restWeekdays;

  /// The character the user plays as.
  final RpgHeroLook hero;
  RpgQuest? get selectedQuest {
    for (final q in quests) {
      if (q.id == selectedQuestId) {
        return q;
      }
    }
    return quests.isEmpty ? null : quests.first;
  }

  RpgExercise? exercise(int id) {
    for (final e in exercises) {
      if (e.id == id) {
        return e;
      }
    }
    return null;
  }

  RpgendaData copyWith({
    List<RpgExercise>? exercises,
    List<RpgQuest>? quests,
    List<RpgWorkout>? history,
    RpgWorkout? active,
    bool clearActive = false,
    int? selectedQuestId,
    int? routineId,
    bool? agendaEnabled,
    Set<int>? restWeekdays,
    RpgHeroLook? hero,
  }) => RpgendaData(
    exercises: exercises ?? this.exercises,
    quests: quests ?? this.quests,
    history: history ?? this.history,
    active: clearActive ? null : active ?? this.active,
    selectedQuestId: selectedQuestId ?? this.selectedQuestId,
    routineId: routineId ?? this.routineId,
    agendaEnabled: agendaEnabled ?? this.agendaEnabled,
    restWeekdays: restWeekdays ?? this.restWeekdays,
    hero: hero ?? this.hero,
  );
  Map<String, dynamic> toJson() => {
    'version': 1,
    'routineId': routineId,
    'selectedQuestId': selectedQuestId,
    'exercises': exercises.where((e) => e.sourceId == null).map((e) => e.toJson()).toList(),
    'quests': quests.map((q) => q.toJson()).toList(),
    'history': history.map((s) => s.toJson()).toList(),
    'active': active?.toJson(),
    'agendaEnabled': agendaEnabled,
    'restWeekdays': restWeekdays.toList()..sort(),
    'hero': hero.toJson(),
  };
  factory RpgendaData.fromJson(Map<String, dynamic> j) {
    if (j['version'] != 1) {
      throw const FormatException('Versão de dados RPGenda não reconhecida.');
    }
    return RpgendaData(
      routineId: j['routineId'] as int,
      selectedQuestId: j['selectedQuestId'] as int?,
      agendaEnabled: j['agendaEnabled'] as bool? ?? false,
      restWeekdays: (j['restWeekdays'] as List? ?? const []).cast<int>().toSet(),
      hero: RpgHeroLook.fromJson(j['hero']),
      exercises: (j['exercises'] as List)
          .map((e) => RpgExercise.fromJson(e as Map<String, dynamic>))
          .toList(),
      quests: (j['quests'] as List)
          .map((q) => RpgQuest.fromJson(q as Map<String, dynamic>))
          .toList(),
      history: (j['history'] as List)
          .map((s) => RpgWorkout.fromJson(s as Map<String, dynamic>))
          .toList(),
      active: j['active'] == null ? null : RpgWorkout.fromJson(j['active'] as Map<String, dynamic>),
    );
  }
}
