import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wger/core/consts.dart';
import 'package:wger/core/network/base_provider.dart';
import 'package:wger/core/network/wger_base.dart';
import 'package:wger/features/account/providers/account_notifier.dart';
import 'package:wger/features/exercises/models/exercise_submission.dart';
import 'package:wger/features/exercises/providers/add_exercise_repository.dart';
import 'package:wger/features/exercises/providers/exercises_notifier.dart';
import 'package:wger/features/routines/models/log.dart';
import 'package:wger/features/routines/models/routine.dart';
import 'package:wger/features/routines/models/session.dart';
import 'package:wger/features/routines/models/slot.dart';
import 'package:wger/features/routines/models/slot_entry.dart';
import 'package:wger/features/routines/providers/routines_repository.dart';
import 'package:wger/features/routines/providers/workout_logs_repository.dart';
import 'package:wger/features/routines/providers/workout_session_repository.dart';
import 'package:wger/features/rpgenda/models.dart';

final rpgendaGatewayProvider = Provider<RpgendaWgerGateway>((ref) => RpgendaWgerGateway(ref));

/// Adapter for the authenticated Wger services. The UI does not manufacture
/// server IDs or send development/local records into PowerSync.
class RpgendaWgerGateway {
  RpgendaWgerGateway(this.ref);
  final Ref ref;
  WgerBaseProvider get base => ref.read(wgerBaseProvider);
  RoutinesRepository get routines => ref.read(routinesRepositoryProvider);

  Future<List<Map<String, dynamic>>> _all(String path) async {
    var uri = base.makeUrl(path, query: {'limit': '100'});
    final seen = <Uri>{};
    final rows = <Map<String, dynamic>>[];
    while (seen.add(uri)) {
      final page = await base.fetch(uri) as Map<String, dynamic>;
      rows.addAll((page['results'] as List).cast<Map<String, dynamic>>());
      final next = page['next'] as String?;
      if (next == null) {
        return rows;
      }
      final parsed = Uri.parse(next);
      if (parsed.origin != uri.origin) {
        throw StateError('O servidor retornou uma URL de paginação incorreta.');
      }
      uri = parsed;
    }
    throw StateError('Paginação circular no servidor.');
  }

  Future<RpgendaData> load(RpgendaData cached) async {
    final catalogue = await ref.read(exercisesProvider.future).timeout(const Duration(seconds: 30));
    final exercises = catalogue.exercises.map((e) {
      final saved = cached.exercise(e.id);
      return RpgExercise(
        id: e.id,
        name: e.getTranslation('pt').name,
        group: _group(e.category.name),
        custom: saved?.custom ?? false,
        sets: saved?.sets ?? 3,
        reps: saved?.reps ?? 8,
        weight: saved?.weight ?? 0,
      );
    }).toList();
    final quests = <RpgQuest>[];
    int? routineId;
    for (final row in await _all('routine')) {
      final routine = await routines.fetchAndSetRoutineFullServer(row['id'] as int);
      routineId ??= routine.id;
      for (final day in routine.days.where((d) => !d.isRest)) {
        final prescriptions = <RpgPrescription>[];
        for (final slot in day.slots) {
          for (final entry in slot.entries) {
            prescriptions.add(
              RpgPrescription(
                exerciseId: entry.exerciseId,
                slotId: slot.id,
                entryId: entry.id,
                sets: entry.nrOfSetsConfigs.isEmpty ? 3 : entry.nrOfSetsConfigs.first.value.toInt(),
                reps: entry.repetitionsConfigs.isEmpty
                    ? 8
                    : entry.repetitionsConfigs.first.value.toInt(),
                weight: entry.weightConfigs.isEmpty
                    ? 0
                    : entry.weightConfigs.first.value.toDouble(),
              ),
            );
          }
        }
        quests.add(RpgQuest(day: day, exercises: prescriptions));
      }
    }
    return cached.copyWith(exercises: exercises, quests: quests, routineId: routineId ?? -1);
  }

  Future<RpgQuest> saveQuest(RpgQuest quest, RpgQuest? old) async {
    var routineId = quest.day.routineId;
    if (routineId < 0) {
      routineId = (await routines.addRoutineServer(
        Routine(name: 'Minha rotina', fitInWeek: false),
      )).id!;
    }
    var day = quest.day.copyWith(routineId: routineId);
    final created = old == null;
    if (created) {
      day = await routines.addDayServer(day);
    } else {
      await routines.editDayServer(day);
    }
    final addedSlots = <int>[];
    try {
      final catalogue = await ref.read(exercisesProvider.future);
      final saved = <RpgPrescription>[];
      for (var i = 0; i < quest.exercises.length; i++) {
        final p = quest.exercises[i];
        SlotEntry entry;
        int slotId;
        if (p.entryId == null) {
          final slot = await routines.addSlotServer(Slot.withData(day: day.id, order: i + 1));
          slotId = slot.id!;
          addedSlots.add(slotId);
          entry = await routines.addSlotEntryServer(
            SlotEntry.withData(
              slotId: slotId,
              exercise: catalogue.getById(p.exerciseId),
              weightUnitId: WEIGHT_UNIT_KG,
            ),
          );
        } else {
          slotId = p.slotId!;
          final slot = old!.day.slots.firstWhere((s) => s.id == slotId);
          await routines.editSlotServer(
            Slot(
              id: slot.id,
              day: slot.day,
              order: i + 1,
              comment: slot.comment,
              config: slot.config,
            ),
          );
          entry = slot.entries.firstWhere((e) => e.id == p.entryId);
        }
        await routines.handleConfigServer(entry, p.sets, ConfigType.sets);
        await routines.handleConfigServer(entry, p.reps, ConfigType.repetitions);
        await routines.handleConfigServer(entry, p.weight, ConfigType.weight);
        saved.add(p.copyWith(slotId: slotId, entryId: entry.id));
      }
      for (final previous in old?.exercises ?? <RpgPrescription>[]) {
        if (!saved.any((p) => p.entryId == previous.entryId)) {
          await routines.deleteSlotEntryServer(previous.entryId!);
        }
      }
      // Refresh the structure so future edits retain existing config IDs.
      final full = await routines.fetchAndSetRoutineFullServer(routineId);
      day = full.days.firstWhere((d) => d.id == day.id);
      return RpgQuest(day: day, exercises: saved);
    } catch (_) {
      // Creation is retry-safe: remove a partially created day. Existing-day
      // updates can be partial across REST requests; the UI keeps the draft.
      if (created) {
        await routines.deleteDayServer(day.id!);
      } else {
        for (final id in addedSlots) {
          await routines.deleteSlotServer(id);
        }
      }
      rethrow;
    }
  }

  Future<RpgExercise> saveExercise(RpgExercise value, RpgExercise? previous) async {
    if (previous != null) {
      // Per-user defaults and quest prescriptions never rename a shared catalogue entry.
      if (previous.name != value.name || previous.group != value.group) {
        throw StateError(
          'O nome e o grupo do catálogo do servidor são compartilhados. Crie um novo exercício para alterá-los.',
        );
      }
      return value;
    }
    final account = await ref.read(accountProvider.future);
    if (account == null || !account.isTrustworthy) {
      throw StateError('O servidor exige uma conta autorizada para criar exercícios.');
    }
    final categories = await ref.read(exerciseCategoriesProvider.future);
    final matching = categories.where((c) => _group(c.name) == value.group).toList();
    if (matching.isEmpty) {
      throw StateError('Grupo muscular indisponível no servidor.');
    }
    final languages = await ref.read(languagesProvider.future);
    final language = languages.firstWhere(
      (l) => l.shortName == 'pt',
      orElse: () => languages.firstWhere((l) => l.shortName == 'en'),
    );
    final id = await ref
        .read(addExerciseRepositoryProvider)
        .submit(
          ExerciseSubmissionApi(
            category: matching.first.id,
            muscles: [],
            musclesSecondary: [],
            equipment: [],
            author: account.username,
            translations: [
              ExerciseTranslationSubmissionApi(
                name: value.name,
                descriptionSource: '',
                language: language.id,
                author: account.username,
              ),
            ],
          ),
        );
    return RpgExercise(
      id: id,
      name: value.name,
      group: value.group,
      custom: true,
      sets: value.sets,
      reps: value.reps,
      weight: value.weight,
    );
  }

  Future<RpgWorkout> start(RpgWorkout workout) async {
    final session = await ref
        .read(workoutSessionRepositoryProvider)
        .addLocalDrift(
          WorkoutSession(
            routineId: workout.quest.day.routineId,
            dayId: workout.quest.id,
            datetimeStart: workout.started,
          ),
        );
    return RpgWorkout(
      quest: workout.quest,
      started: workout.started,
      sets: workout.sets,
      serverSessionId: session.id,
    );
  }

  Future<RpgSet> persistSet(RpgWorkout workout, RpgSet previous, RpgSet next) async {
    final repo = ref.read(workoutLogRepositoryProvider);
    if (!next.done) {
      if (previous.logId != null) {
        await repo.deleteLocalDrift(previous.logId!);
      }
      return next.copyWith(clearLog: true);
    }
    final p = workout.quest.exercises.firstWhere((p) => p.exerciseId == next.exerciseId);
    final log = Log(
      id: previous.logId,
      exerciseId: next.exerciseId,
      routineId: workout.quest.day.routineId,
      sessionId: workout.serverSessionId,
      slotEntryId: p.entryId,
      repetitions: next.reps,
      weight: next.weight,
    );
    if (previous.logId == null) {
      await repo.addLocalDrift(log, dayId: workout.quest.id);
    } else {
      await repo.updateLocalDrift(log);
    }
    return next.copyWith(logId: log.id);
  }

  Future<void> finish(RpgWorkout workout) => ref
      .read(workoutSessionRepositoryProvider)
      .editLocalDrift(
        WorkoutSession(
          id: workout.serverSessionId,
          routineId: workout.quest.day.routineId,
          dayId: workout.quest.id,
          datetimeStart: workout.started,
          datetimeEnd: workout.ended,
        ),
      );

  String _group(String name) {
    final n = name.toLowerCase();
    const aliases = {
      'chest': 'Peito',
      'back': 'Costas',
      'legs': 'Pernas',
      'shoulders': 'Ombros',
      'arms': 'Bíceps',
      'abs': 'Core',
      'calves': 'Pernas',
      'triceps': 'Tríceps',
      'biceps': 'Bíceps',
    };
    return aliases[n] ??
        rpgMuscleGroups.firstWhere((g) => g.toLowerCase() == n, orElse: () => name);
  }
}
