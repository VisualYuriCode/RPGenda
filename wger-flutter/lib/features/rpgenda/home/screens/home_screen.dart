import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wger/features/rpgenda/models/agenda.dart';
import 'package:wger/features/rpgenda/models/rpgenda_data.dart';
import 'package:wger/features/rpgenda/quests/screens/quest_editor_screen.dart';
import 'package:wger/features/rpgenda/quests/screens/quests_screen.dart';
import 'package:wger/features/rpgenda/widgets/design.dart';
import 'package:wger/features/rpgenda/widgets/pixel_button.dart';
import 'package:wger/features/rpgenda/workout/screens/workout_screen.dart';

class RpgHomeScreen extends StatefulWidget {
  const RpgHomeScreen({
    required this.data,
    required this.agenda,
    required this.onNewWorkout,
    super.key,
  });
  final RpgendaData data;
  final RpgAgenda agenda;
  final VoidCallback onNewWorkout;

  @override
  State<RpgHomeScreen> createState() => _HomeState();
}

class _HomeState extends State<RpgHomeScreen> {
  int _dayOffset = 0;
  double _drag = 0;
  int _direction = 1;

  bool get _canGoBack =>
      rpgShiftDay(widget.agenda.today, _dayOffset).isAfter(widget.agenda.firstHistoryDay) ||
      _dayOffset == 1;

  void _navigate(int direction) {
    if ((direction < 0 && !_canGoBack) || (direction > 0 && _dayOffset >= 1)) {
      return;
    }
    setState(() {
      _direction = direction;
      _dayOffset += direction;
    });
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final agenda = widget.agenda;
    final date = rpgShiftDay(agenda.today, _dayOffset);
    final isToday = _dayOffset == 0;
    final active = isToday ? data.active : null;
    final sessions = agenda.history[date] ?? const <RpgWorkout>[];
    final recorded = active == null ? sessions.firstOrNull : null;
    final emptyToday = isToday && active == null && recorded == null && data.quests.isEmpty;
    final suggested = agenda.suggestions[date];
    final resting = agenda.suggestions.containsKey(date) && suggested == null;
    final quest =
        active?.quest ??
        recorded?.quest ??
        suggested ??
        (isToday && !data.agendaEnabled ? data.selectedQuest : null);
    final dayLabel = switch (_dayOffset) {
      0 => 'Hoje',
      1 => 'Amanhã',
      -1 => 'Ontem',
      _ => '${date.day}/${date.month}/${date.year}',
    };
    final plateKey = ValueKey(_dayOffset);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onHorizontalDragStart: (_) => _drag = 0,
      onHorizontalDragUpdate: (details) => _drag += details.delta.dx,
      onHorizontalDragEnd: (_) {
        if (_drag.abs() >= 36) {
          _navigate(_drag < 0 ? 1 : -1);
        }
      },
      child: LayoutBuilder(
        builder: (context, constraints) => Column(
          children: [
            SizedBox(
              height: (constraints.maxHeight * .24).clamp(0.0, 112.0),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: SizedBox(
                  width: constraints.maxWidth.clamp(360.0, double.infinity),
                  child: const RpgPlayerHeader(),
                ),
              ),
            ),
            Expanded(
              child: ClipRect(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  layoutBuilder: (current, previous) => Stack(
                    fit: StackFit.expand,
                    children: [...previous, ?current],
                  ),
                  transitionBuilder: (child, animation) {
                    final incoming = child.key == plateKey;
                    final start = Offset(
                      incoming ? _direction.toDouble() : -_direction.toDouble(),
                      0,
                    );
                    return IgnorePointer(
                      ignoring: !incoming,
                      child: SlideTransition(
                        position: Tween<Offset>(begin: start, end: Offset.zero).animate(animation),
                        child: child,
                      ),
                    );
                  },
                  child: Column(
                    key: plateKey,
                    children: [
                      SizedBox(
                        height: (constraints.maxHeight * .17).clamp(0.0, 91.0),
                        child: Stack(
                          fit: StackFit.expand,
                          alignment: Alignment.center,
                          children: [
                            const SpriteCrop('fecea.png', scaleY: 2.0661, top: -.4119),
                            Row(
                              children: [
                                IconButton(
                                  tooltip: 'Dia anterior',
                                  onPressed: _canGoBack ? () => _navigate(-1) : null,
                                  // Beside the wooden plate, over the dark page: the ink
                                  // brown of the label would be invisible here.
                                  icon: const Icon(Icons.chevron_left),
                                  color: Colors.white,
                                  disabledColor: const Color(0x4DFFFFFF),
                                ),
                                Expanded(
                                  child: Text(
                                    dayLabel,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontFamily: 'GrapeSoda',
                                      fontSize: 39,
                                      color: Color(0xFF291510),
                                    ),
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Próximo dia',
                                  onPressed: _dayOffset < 1 ? () => _navigate(1) : null,
                                  icon: const Icon(Icons.chevron_right),
                                  color: Colors.white,
                                  disabledColor: const Color(0x4DFFFFFF),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: constraints.maxHeight < 540 ? 12 : 24),
                      if (emptyToday)
                        Center(
                          child: PixelButton(
                            tone: PixelButtonTone.action,
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute<void>(builder: (_) => const RpgQuestEditor()),
                            ),
                            child: const Text('Criar minha quest'),
                          ),
                        )
                      else if (quest == null)
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              resting
                                  ? 'Descanso sugerido'
                                  : _dayOffset < 0
                                  ? 'Nenhum treino registrado.'
                                  : 'Nenhuma quest sugerida.',
                            ),
                            if (isToday) ...[
                              const SizedBox(height: 12),
                              PixelButton(
                                tone: PixelButtonTone.action,
                                onPressed: widget.onNewWorkout,
                                child: const Text('Novo treino'),
                              ),
                            ],
                          ],
                        )
                      else
                        Flexible(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 24),
                            child: Container(
                              key: const Key('home-quest-frame'),
                              height: 420,
                              width: double.infinity,
                              decoration: BoxDecoration(
                                color: const Color(0xFF090932),
                                border: Border.all(color: const Color(0xFF76358E), width: 3),
                              ),
                              child: Stack(
                                children: [
                                  const Positioned(
                                    left: 16,
                                    top: 20,
                                    width: 107,
                                    height: 119.125,
                                    child: SpriteCrop('c523c.png', scaleX: 2.093, scaleY: 1.88),
                                  ),
                                  const Positioned(
                                    right: 16,
                                    top: 20,
                                    width: 119.125,
                                    height: 107,
                                    child: RotatedBox(
                                      quarterTurns: 1,
                                      child: SpriteCrop('c523c.png', scaleX: 2.093, scaleY: 1.88),
                                    ),
                                  ),
                                  Column(
                                    children: [
                                      Padding(
                                        padding: const EdgeInsets.only(top: 12),
                                        child: SizedBox(
                                          width: 92,
                                          height: 26,
                                          child: SvgPicture.asset(
                                            '${rpgAssets}77a2f.svg',
                                            fit: BoxFit.contain,
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 8,
                                          ),
                                          child: FittedBox(
                                            fit: BoxFit.scaleDown,
                                            child: Transform.rotate(
                                              angle: -.0675,
                                              child: SizedBox(
                                                width: 215,
                                                height: 280,
                                                child: Paper(
                                                  child: Padding(
                                                    padding: const EdgeInsets.all(25),
                                                    child: Column(
                                                      mainAxisAlignment: MainAxisAlignment.center,
                                                      children: [
                                                        Text(
                                                          recorded != null
                                                              ? 'Treino registrado'
                                                              : suggested != null && active == null
                                                              ? 'Quest sugerida'
                                                              : 'Quest',
                                                          style: const TextStyle(fontSize: 18),
                                                        ),
                                                        const SizedBox(height: 20),
                                                        Text(
                                                          quest.name,
                                                          textAlign: TextAlign.center,
                                                          style: const TextStyle(fontSize: 30),
                                                        ),
                                                        const SizedBox(height: 16),
                                                        Text(
                                                          recorded != null
                                                              ? '${recorded.sets.where((set) => set.done).length}/${recorded.sets.length} séries'
                                                              : '${quest.exercises.length} exercícios',
                                                          textAlign: TextAlign.center,
                                                          style: const TextStyle(fontSize: 14),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      if (isToday)
                                        Padding(
                                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                                          child: SizedBox(
                                            width: double.infinity,
                                            child: PixelButton(
                                              tone: PixelButtonTone.action,
                                              onPressed: recorded != null
                                                  ? widget.onNewWorkout
                                                  : () => active != null
                                                        ? Navigator.push(
                                                            context,
                                                            MaterialPageRoute<void>(
                                                              builder: (_) =>
                                                                  const RpgWorkoutScreen(),
                                                            ),
                                                          )
                                                        : showQuest(context, quest),
                                              child: Text(
                                                recorded != null
                                                    ? 'Novo treino'
                                                    : active != null
                                                    ? 'Retomar treino'
                                                    : 'Aceitar quest',
                                              ),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      const SizedBox(height: 12),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
