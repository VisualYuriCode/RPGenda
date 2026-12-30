import 'package:wger/features/rpgenda/models/rpgenda_data.dart';

DateTime rpgCalendarDay(DateTime value) {
  final local = value.toLocal();
  return DateTime(local.year, local.month, local.day);
}

DateTime rpgShiftDay(DateTime day, int offset) => DateTime(day.year, day.month, day.day + offset);

class RpgAgenda {
  RpgAgenda(RpgendaData data, DateTime now) : today = rpgCalendarDay(now) {
    for (final workout in data.history) {
      if (workout.ended case final ended?) {
        (history[rpgCalendarDay(ended)] ??= []).add(workout);
      }
    }
    for (final sessions in history.values) {
      sessions.sort((a, b) => b.ended!.compareTo(a.ended!));
    }
    if (!data.agendaEnabled) {
      return;
    }
    final routineId = data.active?.quest.day.routineId ?? data.selectedQuest?.day.routineId;
    final quests =
        data.quests
            .where((q) => q.day.routineId == routineId && !q.day.isRest && q.exercises.isNotEmpty)
            .toList()
          ..sort((a, b) => a.day.order.compareTo(b.day.order));
    if (quests.isEmpty) {
      return;
    }
    final indices = {for (var i = 0; i < quests.length; i++) quests[i].id: i};
    final past = history.keys.where((date) => date.isBefore(today)).toList()..sort();
    var next = 0;
    for (final date in past) {
      for (final workout in history[date]!.reversed) {
        if (indices[workout.quest.id] case final index?) {
          next = (index + 1) % quests.length;
        }
      }
    }

    var streak = 0;
    for (var offset = -1; history.containsKey(rpgShiftDay(today, offset)); offset--) {
      streak++;
    }
    for (var offset = 0; offset < 7; offset++) {
      final date = rpgShiftDay(today, offset);
      final recorded = history[date];
      if (recorded != null) {
        streak++;
        for (final workout in recorded.reversed) {
          if (indices[workout.quest.id] case final index?) {
            next = (index + 1) % quests.length;
          }
        }
      } else if (offset == 0 && data.active != null) {
        streak++;
        if (indices[data.active!.quest.id] case final index?) {
          next = (index + 1) % quests.length;
        }
      } else if (streak >= 3 || data.restWeekdays.contains(date.weekday)) {
        suggestions[date] = null;
        streak = 0;
      } else {
        suggestions[date] = quests[next];
        next = (next + 1) % quests.length;
        streak++;
      }
    }
  }

  final DateTime today;
  final history = <DateTime, List<RpgWorkout>>{};
  // A present date with a null quest is a suggested rest day.
  final suggestions = <DateTime, RpgQuest?>{};

  DateTime get firstHistoryDay => history.keys.fold(
    today,
    (earliest, day) => day.isBefore(earliest) ? day : earliest,
  );
}
