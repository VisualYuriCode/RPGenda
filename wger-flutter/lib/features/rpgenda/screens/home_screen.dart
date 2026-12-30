import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wger/features/rpgenda/models.dart';
import 'package:wger/features/rpgenda/screens/quest_confirmation.dart';
import 'package:wger/features/rpgenda/screens/workout_screen.dart';
import 'package:wger/features/rpgenda/widgets/design.dart';
import 'package:wger/features/rpgenda/widgets/pixel_button.dart';

class RpgHome extends ConsumerWidget {
  const RpgHome({required this.data, required this.onQuests});
  final RpgendaData data;
  final VoidCallback onQuests;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quest = data.active?.quest ?? data.selectedQuest;
    return ListView(
      children: [
        const RpgPlayerHeader(),
        const SizedBox(height: 12),
        const SizedBox(
          height: 91,
          child: Stack(
            fit: StackFit.expand,
            alignment: Alignment.center,
            children: [
              SpriteCrop('fecea.png', scaleY: 2.0661, top: -.4119),
              Center(
                child: Text(
                  'Hoje',
                  style: TextStyle(fontFamily: 'GrapeSoda', fontSize: 50, color: Color(0xFF291510)),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Container(
            constraints: const BoxConstraints(minHeight: 420),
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
                        child: SvgPicture.asset('${rpgAssets}77a2f.svg', fit: BoxFit.contain),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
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
                                  const Text('Quest', style: TextStyle(fontSize: 18)),
                                  const SizedBox(height: 20),
                                  Text(
                                    quest?.name ?? 'Sua próxima aventura',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(fontSize: 30),
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    quest == null
                                        ? 'Crie seu primeiro treino'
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
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 0, 24, 26),
                      child: SizedBox(
                        width: double.infinity,
                        child: PixelButton(
                          tone: PixelButtonTone.action,
                          onPressed: quest == null
                              ? onQuests
                              : () => data.active != null
                                    ? Navigator.push(
                                        context,
                                        MaterialPageRoute<void>(
                                          builder: (_) => const RpgWorkoutScreen(),
                                        ),
                                      )
                                    : showQuest(context, quest),
                          child: Text(
                            quest == null
                                ? 'Criar minha quest'
                                : data.active != null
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
        const SizedBox(height: 20),
      ],
    );
  }
}
