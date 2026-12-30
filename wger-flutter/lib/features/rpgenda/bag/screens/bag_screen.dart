import 'package:flutter/material.dart' as flutter_material;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:wger/core/local_mode.dart';
import 'package:wger/features/rpgenda/bag/screens/workout_details_screen.dart';
import 'package:wger/features/rpgenda/models/agenda.dart';
import 'package:wger/features/rpgenda/models/rpgenda_data.dart';
import 'package:wger/features/rpgenda/providers/rpgenda_controller.dart';
import 'package:wger/features/rpgenda/theme.dart';
import 'package:wger/features/rpgenda/widgets/design.dart';

class RpgBag extends ConsumerStatefulWidget {
  const RpgBag({required this.data, required this.agenda, super.key});

  final RpgendaData data;
  final RpgAgenda agenda;

  @override
  ConsumerState<RpgBag> createState() => _RpgBagState();
}

class _RpgBagState extends ConsumerState<RpgBag> {
  final _dateFormat = DateFormat('dd/MM/yyyy');
  DateTime? _selected;
  DateTime? _focused;

  Future<void> _save(Future<void> Function(RpgendaController) action) async {
    try {
      await action(ref.read(rpgendaProvider.notifier));
    } catch (error) {
      if (mounted) {
        rpgError(context, error);
      }
    }
  }

  void _openWorkout(RpgWorkout workout) {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => RpgWorkoutDetailsScreen(workout: workout, data: widget.data),
      ),
    );
  }

  void _selectDay(DateTime day, DateTime focused) {
    final date = DateTime(day.year, day.month, day.day);
    setState(() {
      _selected = _selected == date ? null : date;
      _focused = focused;
    });
  }

  Widget _sessionTile(RpgWorkout workout, VoidCallback onTap) => ListTile(
    title: Text(workout.quest.name, style: pixelTitle),
    subtitle: Text(
      '${_dateFormat.format(workout.ended!.toLocal())} • '
      '${TimeOfDay.fromDateTime(workout.started.toLocal()).format(context)}'
      ' • ${workout.sets.where((set) => set.done).length}/${workout.sets.length} séries'
      ' • ${formatWorkoutDuration(workout)}',
    ),
    trailing: const Icon(Icons.chevron_right),
    onTap: onTap,
  );

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final agenda = widget.agenda;
    final selected = _selected;
    final sessions = selected == null
        ? (agenda.history.values.expand((day) => day).toList()
            ..sort((a, b) => b.ended!.compareTo(a.ended!)))
        : agenda.history[selected] ?? const <RpgWorkout>[];
    final suggestion = agenda.suggestions[selected];
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      children: [
        const RpgHeading('Mochila', back: false),
        if (localMode)
          SwitchListTile(
            title: Text(data.agendaEnabled ? 'Agenda ON' : 'Agenda OFF'),
            contentPadding: EdgeInsets.zero,
            value: data.agendaEnabled,
            onChanged: (enabled) => _save((controller) => controller.setAgendaEnabled(enabled)),
          ),
        if (localMode && data.agendaEnabled) ...[
          const Text('Dias de descanso'),
          Wrap(
            spacing: 6,
            children: [
              for (final (index, label) in const [
                'Seg',
                'Ter',
                'Qua',
                'Qui',
                'Sex',
                'Sáb',
                'Dom',
              ].indexed)
                FilterChip(
                  label: Text(label),
                  selected: data.restWeekdays.contains(index + 1),
                  onSelected: (_) => _save((controller) => controller.toggleRestWeekday(index + 1)),
                ),
            ],
          ),
        ],
        flutter_material.Material(
          type: flutter_material.MaterialType.transparency,
          child: TableCalendar<String>(
            locale: Localizations.localeOf(context).toString(),
            firstDay: rpgShiftDay(agenda.firstHistoryDay, 1 - agenda.firstHistoryDay.day),
            lastDay: rpgShiftDay(agenda.today, 6),
            currentDay: agenda.today,
            focusedDay: _focused ?? agenda.today,
            startingDayOfWeek: StartingDayOfWeek.monday,
            headerStyle: const HeaderStyle(
              formatButtonVisible: false,
              titleTextStyle: TextStyle(color: rpgendaText, fontSize: 17),
              leftChevronIcon: Icon(Icons.chevron_left, color: rpgendaText),
              rightChevronIcon: Icon(Icons.chevron_right, color: rpgendaText),
            ),
            daysOfWeekStyle: const DaysOfWeekStyle(
              weekdayStyle: TextStyle(color: rpgendaText),
              weekendStyle: TextStyle(color: rpgendaText),
            ),
            calendarStyle: const CalendarStyle(
              defaultTextStyle: TextStyle(color: rpgendaText),
              weekendTextStyle: TextStyle(color: rpgendaText),
              selectedDecoration: BoxDecoration(color: rpgendaBlue, shape: BoxShape.circle),
            ),
            selectedDayPredicate: (day) => isSameDay(day, selected),
            eventLoader: (day) {
              final date = DateTime(day.year, day.month, day.day);
              if (agenda.history.containsKey(date)) {
                return const ['Treino registrado'];
              }
              if (agenda.suggestions.containsKey(date)) {
                return [
                  if (agenda.suggestions[date] == null) 'Descanso sugerido' else 'Treino sugerido',
                ];
              }
              return const [];
            },
            calendarBuilders: CalendarBuilders(
              markerBuilder: (context, day, events) => events.isEmpty
                  ? null
                  : Align(
                      alignment: Alignment.bottomCenter,
                      child: IgnorePointer(
                        child: Icon(
                          Icons.circle,
                          key: ValueKey('agenda-marker-${day.year}-${day.month}-${day.day}'),
                          semanticLabel: events.single,
                          size: 7,
                          color: switch (events.single) {
                            'Treino registrado' => Colors.greenAccent,
                            'Descanso sugerido' => Colors.amberAccent,
                            _ => Colors.lightBlueAccent,
                          },
                        ),
                      ),
                    ),
            ),
            onDaySelected: _selectDay,
            onPageChanged: (focused) => _focused = focused,
          ),
        ),
        const SizedBox(height: 18),
        if (selected != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Align(
              alignment: Alignment.centerLeft,
              child: ActionChip(
                key: const Key('agenda-date-filter'),
                label: Text(_dateFormat.format(selected)),
                avatar: const Icon(Icons.close, size: 16),
                tooltip: 'Limpar filtro de data',
                onPressed: () => setState(() => _selected = null),
              ),
            ),
          ),
        for (final workout in sessions)
          RpgPanel(
            padding: EdgeInsets.zero,
            child: _sessionTile(workout, () => _openWorkout(workout)),
          ),
        if (sessions.isEmpty)
          Text(
            suggestion != null
                ? 'Treino sugerido: ${suggestion.name}'
                : agenda.suggestions.containsKey(selected)
                ? 'Descanso sugerido'
                : 'Nenhum treino registrado.',
          ),
        const SizedBox(height: 18),
      ],
    );
  }
}
