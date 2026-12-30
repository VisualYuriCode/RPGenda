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
    contentPadding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
    title: Text(
      workout.quest.name,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(fontFamily: 'GrapeSoda', fontSize: 30, height: 1, color: Colors.white),
    ),
    subtitle: Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Text(
        '${_dateFormat.format(workout.ended!.toLocal())} • '
        '${TimeOfDay.fromDateTime(workout.started.toLocal()).format(context)}'
        ' • ${workout.sets.where((set) => set.done).length}/${workout.sets.length} séries'
        ' • ${formatWorkoutDuration(workout)}',
        style: rpgFieldLabel,
      ),
    ),
    trailing: const Icon(Icons.chevron_right, color: rpgendaText),
    onTap: onTap,
  );

  // The calendar sits under Flutter's own Material, which does not carry the RPGenda
  // theme: without a family here the day numbers would fall back to Roboto.
  static const _dayText = TextStyle(fontFamily: 'Inter', fontSize: 14, color: rpgendaText);

  // A square of the pixel UI behind a day number, instead of the round Material one.
  static BoxDecoration _day({Color? fill, Color? border}) => BoxDecoration(
    color: fill,
    border: border == null ? null : Border.all(color: border, width: 2),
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
          RpgPanel(
            padding: EdgeInsets.zero,
            child: CheckboxListTile(
              title: Text(
                data.agendaEnabled ? 'Agenda ON' : 'Agenda OFF',
                style: rpgFieldText,
              ),
              subtitle: const Text(
                'Sugere o treino ou o descanso de cada dia.',
                style: rpgFieldLabel,
              ),
              contentPadding: const EdgeInsets.only(left: 16, right: 8),
              value: data.agendaEnabled,
              onChanged: (enabled) =>
                  _save((controller) => controller.setAgendaEnabled(enabled ?? false)),
            ),
          ),
        if (localMode && data.agendaEnabled) ...[
          const SizedBox(height: 16),
          const RpgSectionLabel('Dias de descanso'),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (index, label) in const [
                'Seg',
                'Ter',
                'Qua',
                'Qui',
                'Sex',
                'Sáb',
                'Dom',
              ].indexed) ...[
                if (index > 0) const SizedBox(width: 6),
                Expanded(
                  child: RpgFilterChip(
                    label: label,
                    selected: data.restWeekdays.contains(index + 1),
                    onTap: () => _save((controller) => controller.toggleRestWeekday(index + 1)),
                  ),
                ),
              ],
            ],
          ),
        ],
        const SizedBox(height: 16),
        RpgPanel(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
          // table_calendar is built on Flutter's own Material library, not on material_ui:
          // its ink wells need a Material of that library above them.
          child: flutter_material.Material(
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
                titleCentered: true,
                titleTextStyle: rpgFieldText,
                leftChevronIcon: Icon(Icons.chevron_left, color: rpgendaText),
                rightChevronIcon: Icon(Icons.chevron_right, color: rpgendaText),
              ),
              daysOfWeekHeight: 24,
              daysOfWeekStyle: const DaysOfWeekStyle(
                weekdayStyle: rpgFieldLabel,
                weekendStyle: rpgFieldLabel,
              ),
              calendarStyle: CalendarStyle(
                defaultTextStyle: _dayText,
                weekendTextStyle: _dayText,
                outsideTextStyle: _dayText.copyWith(color: const Color(0x66FFFFFF)),
                disabledTextStyle: _dayText.copyWith(color: const Color(0x40FFFFFF)),
                todayTextStyle: _dayText.copyWith(color: Colors.white),
                selectedTextStyle: _dayText.copyWith(color: Colors.white),
                defaultDecoration: _day(),
                weekendDecoration: _day(),
                outsideDecoration: _day(),
                disabledDecoration: _day(),
                holidayDecoration: _day(),
                todayDecoration: _day(border: rpgendaOrange),
                selectedDecoration: _day(fill: rpgendaBlue, border: const Color(0xFF81A0FF)),
              ),
              selectedDayPredicate: (day) => isSameDay(day, selected),
              eventLoader: (day) {
                final date = DateTime(day.year, day.month, day.day);
                if (agenda.history.containsKey(date)) {
                  return const ['Treino registrado'];
                }
                if (agenda.suggestions.containsKey(date)) {
                  return [
                    if (agenda.suggestions[date] == null)
                      'Descanso sugerido'
                    else
                      'Treino sugerido',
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
                          child: Semantics(
                            label: events.single,
                            child: Container(
                              key: ValueKey('agenda-marker-${day.year}-${day.month}-${day.day}'),
                              width: 6,
                              height: 6,
                              margin: const EdgeInsets.only(bottom: 2),
                              color: switch (events.single) {
                                'Treino registrado' => const Color(0xFF65C366),
                                'Descanso sugerido' => const Color(0xFFF68A61),
                                _ => const Color(0xFF81A0FF),
                              },
                            ),
                          ),
                        ),
                      ),
              ),
              onDaySelected: _selectDay,
              onPageChanged: (focused) => _focused = focused,
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (selected == null)
          const RpgSectionLabel('Treinos registrados')
        else
          Align(
            alignment: Alignment.centerLeft,
            child: SizedBox(
              width: 140,
              child: Tooltip(
                message: 'Limpar filtro de data',
                child: RpgFilterChip(
                  key: const Key('agenda-date-filter'),
                  label: '${_dateFormat.format(selected)}  x',
                  selected: true,
                  onTap: () => setState(() => _selected = null),
                ),
              ),
            ),
          ),
        const SizedBox(height: 12),
        for (final workout in sessions)
          RpgPanel(
            padding: EdgeInsets.zero,
            child: _sessionTile(workout, () => _openWorkout(workout)),
          ),
        if (sessions.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(
              suggestion != null
                  ? 'Treino sugerido: ${suggestion.name}'
                  : agenda.suggestions.containsKey(selected)
                  ? 'Descanso sugerido'
                  : 'Nenhum treino registrado.',
            ),
          ),
        const SizedBox(height: 16),
      ],
    );
  }
}
