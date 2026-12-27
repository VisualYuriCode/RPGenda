import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wger/core/local_mode.dart';
import 'package:wger/core/splash_screen.dart';
import 'package:wger/core/widgets/about.dart';
import 'package:wger/features/account/providers/timezone_sync.dart';
import 'package:wger/features/account/widgets/settings/health_sync.dart';
import 'package:wger/features/health/providers/health_sync.dart';
import 'package:wger/features/measurements/screens/measurement_categories_screen.dart';
import 'package:wger/features/rpgenda/controller.dart';
import 'package:wger/features/rpgenda/models.dart';
import 'package:wger/features/rpgenda/screens/editors.dart';
import 'package:wger/features/rpgenda/screens/workout.dart';
import 'package:wger/features/rpgenda/theme.dart';
import 'package:wger/features/rpgenda/widgets/design.dart';
import 'package:wger/features/rpgenda/widgets/pixel_button.dart';
import 'package:wger/features/trophies/screens/trophy_screen.dart';

class RpgendaApp extends ConsumerStatefulWidget {
  const RpgendaApp({super.key});
  @override
  ConsumerState<RpgendaApp> createState() => _RpgendaAppState();
}

class _RpgendaAppState extends ConsumerState<RpgendaApp> {
  bool _ready = false;
  late final Timer _timer;
  @override
  void initState() {
    super.initState();
    if (!localMode) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) {
          return;
        }
        unawaited(ref.read(healthSyncProvider.notifier).syncIfDue());
        unawaited(ref.read(timezoneSyncProvider).reportIfNeeded());
      });
    }
    _timer = Timer(const Duration(milliseconds: 1200), () {
      if (mounted) {
        setState(() => _ready = true);
      }
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(rpgendaProvider);
    return Theme(
      data: rpgendaTheme(Theme.of(context)),
      child: !_ready
          ? const SplashScreen()
          : data.when(
              loading: () => const SplashScreen(),
              error: (error, _) => Scaffold(
                body: SafeArea(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('Não foi possível carregar o RPGenda.', style: pixelTitle),
                          const SizedBox(height: 16),
                          Text(error.toString()),
                          const SizedBox(height: 24),
                          PixelButton(
                            onPressed: () => ref.invalidate(rpgendaProvider),
                            child: const Text('Tentar novamente'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              data: (_) => const _Shell(),
            ),
    );
  }
}

class _Shell extends ConsumerStatefulWidget {
  const _Shell();
  @override
  ConsumerState<_Shell> createState() => _ShellState();
}

class _ShellState extends ConsumerState<_Shell> {
  int _tab = 1;
  @override
  Widget build(BuildContext context) {
    final data = ref.watch(rpgendaProvider).requireValue;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: Column(
              children: [
                Expanded(
                  child: switch (_tab) {
                    0 => _History(data: data),
                    1 => _Home(data: data, onQuests: () => setState(() => _tab = 2)),
                    2 => _Quests(data: data),
                    _ => const _Settings(),
                  },
                ),
                _Navigation(selected: _tab, onSelect: (index) => setState(() => _tab = index)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Navigation extends StatelessWidget {
  const _Navigation({required this.selected, required this.onSelect});
  final int selected;
  final ValueChanged<int> onSelect;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
    child: SizedBox(
      height: 90,
      child: Row(
        children: [
          for (var i = 0; i < 4; i++)
            Expanded(
              flex: i == 1 ? 3 : 2,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Semantics(
                  selected: selected == i,
                  child: Tooltip(
                    message: ['Mochila: histórico', 'Início', 'Minhas quests', 'Configurações'][i],
                    child: InkWell(
                      onTap: () => onSelect(i),
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 0,
                            height: 75.329,
                            child: Row(
                              children: [
                                Transform.flip(
                                  flipX: true,
                                  child: SvgPicture.asset(
                                    '${rpgAssets}5e0d3.svg',
                                    width: 14.738,
                                    height: 75.329,
                                  ),
                                ),
                                Expanded(
                                  child: SvgPicture.asset(
                                    '$rpgAssets${i == 1
                                        ? '0ba10.svg'
                                        : i == 0
                                        ? 'ee27b.svg'
                                        : 'a3b6c.svg'}',
                                    fit: BoxFit.fill,
                                  ),
                                ),
                                SvgPicture.asset(
                                  '${rpgAssets}3346a.svg',
                                  width: 14.738,
                                  height: 75.329,
                                ),
                              ],
                            ),
                          ),
                          Positioned.fill(
                            child: Center(
                              child: Opacity(
                                opacity: selected == i ? 1 : .85,
                                child: SizedBox(
                                  width: i == 1
                                      ? 89.24
                                      : i == 2
                                      ? 66
                                      : 56,
                                  height: i == 1
                                      ? 87.2
                                      : i == 2
                                      ? 34
                                      : 62,
                                  child: i == 2
                                      ? const SpriteCrop(
                                          '023e5.png',
                                          scaleX: 1.0375,
                                          scaleY: 1.3632,
                                          left: -.0187,
                                          top: -.1928,
                                        )
                                      : Image.asset(
                                          '$rpgAssets${['f7467.png', 'a2d07.png', '', '8ed92.png'][i]}',
                                          fit: BoxFit.contain,
                                          filterQuality: FilterQuality.none,
                                        ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

class _Home extends ConsumerWidget {
  const _Home({required this.data, required this.onQuests});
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

class _Quests extends StatelessWidget {
  const _Quests({required this.data});
  final RpgendaData data;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 24),
    child: Column(
      children: [
        RpgHeading(
          'Minhas quests',
          back: false,
          style: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.bold, fontSize: 30),
          trailing: PixelButton(
            tone: PixelButtonTone.action,
            semanticLabel: 'Nova quest',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(builder: (_) => const RpgQuestEditor()),
            ),
            child: SvgPicture.asset('${rpgAssets}aeab8.svg', width: 29.116, height: 28.094),
          ),
        ),
        Align(alignment: Alignment.centerLeft, child: Text('${data.quests.length} quests')),
        const SizedBox(height: 20),
        Expanded(
          child: data.quests.isEmpty
              ? const Center(
                  child: Text('Crie sua primeira quest no botão +.', textAlign: TextAlign.center),
                )
              : ListView.builder(
                  itemCount: data.quests.length,
                  itemBuilder: (context, i) {
                    final q = data.quests[i];
                    final now = DateTime.now();
                    final done = data.history
                        .where(
                          (s) =>
                              s.quest.id == q.id &&
                              s.ended != null &&
                              DateUtils.isSameDay(s.ended, now),
                        )
                        .length;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: RpgPanel(
                        padding: EdgeInsets.zero,
                        child: InkWell(
                          onTap: () => showQuest(context, q),
                          child: SizedBox(
                            height: 173,
                            child: Row(
                              children: [
                                Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Transform.rotate(
                                    angle: -.0675,
                                    child: SizedBox(
                                      width: 105,
                                      height: 145,
                                      child: Paper(
                                        child: Padding(
                                          padding: const EdgeInsets.all(15),
                                          child: Center(
                                            child: Text(
                                              q.name,
                                              textAlign: TextAlign.center,
                                              style: const TextStyle(fontSize: 22),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.fromLTRB(0, 16, 8, 12),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          q.name,
                                          style: const TextStyle(
                                            fontFamily: 'GrapeSoda',
                                            fontSize: 30,
                                          ),
                                          maxLines: 2,
                                        ),
                                        const SizedBox(height: 8),
                                        Row(
                                          children: [
                                            SvgPicture.asset(
                                              '${rpgAssets}7920b.svg',
                                              width: 20,
                                              height: 20,
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              '${q.exercises.length} exercícios',
                                              style: const TextStyle(fontSize: 11),
                                            ),
                                          ],
                                        ),
                                        const Spacer(),
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Container(
                                                padding: const EdgeInsets.symmetric(vertical: 5),
                                                alignment: Alignment.center,
                                                decoration: BoxDecoration(
                                                  border: Border.all(color: rpgendaOrange),
                                                ),
                                                child: Text(
                                                  '$done/1 hoje',
                                                  style: const TextStyle(fontSize: 11),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            IconButton(
                                              tooltip: 'Editar quest ${q.name}',
                                              style: IconButton.styleFrom(
                                                backgroundColor: const Color(0xFF403C32),
                                                shape: const RoundedRectangleBorder(),
                                              ),
                                              onPressed: () => Navigator.push(
                                                context,
                                                MaterialPageRoute<void>(
                                                  builder: (_) => RpgQuestEditor(quest: q),
                                                ),
                                              ),
                                              icon: SvgPicture.asset(
                                                '${rpgAssets}5655b.svg',
                                                width: 19.59,
                                                height: 19.1,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    ),
  );
}

Future<void> showQuest(BuildContext context, RpgQuest quest) => showDialog<void>(
  context: context,
  builder: (_) => _QuestConfirmation(quest: quest),
);

class _QuestConfirmation extends ConsumerStatefulWidget {
  const _QuestConfirmation({required this.quest});
  final RpgQuest quest;
  @override
  ConsumerState<_QuestConfirmation> createState() => _QuestConfirmationState();
}

class _QuestConfirmationState extends ConsumerState<_QuestConfirmation> {
  bool _busy = false;
  @override
  Widget build(BuildContext context) {
    final data = ref.watch(rpgendaProvider).requireValue;
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 377, maxHeight: 570),
        child: Paper(
          overlay: true,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(38, 36, 38, 30),
            child: Column(
              children: [
                const Text('Quest', style: TextStyle(fontSize: 20)),
                const SizedBox(height: 12),
                Text(
                  widget.quest.name,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 30),
                ),
                const SizedBox(height: 20),
                Expanded(
                  child: ListView(
                    children: [
                      for (final p in widget.quest.exercises)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                data.exercise(p.exerciseId)?.name ?? 'Exercício',
                                style: const TextStyle(fontSize: 16),
                              ),
                              Text(
                                '${p.reps} reps × ${p.sets} séries • ${p.weight} kg',
                                style: const TextStyle(fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: questInk,
                    side: const BorderSide(color: questInk),
                    shape: const RoundedRectangleBorder(),
                  ),
                  onPressed: _busy
                      ? null
                      : () async {
                          final navigator = Navigator.of(context);
                          setState(() => _busy = true);
                          try {
                            await ref.read(rpgendaProvider.notifier).selectQuest(widget.quest.id);
                            await ref.read(rpgendaProvider.notifier).startQuest(widget.quest.id);
                            if (mounted) {
                              navigator.pop();
                              navigator.push(
                                MaterialPageRoute<void>(builder: (_) => const RpgWorkoutScreen()),
                              );
                            }
                          } catch (e) {
                            if (context.mounted) {
                              rpgError(context, e);
                            }
                          } finally {
                            if (mounted) {
                              setState(() => _busy = false);
                            }
                          }
                        },
                  child: Text(
                    _busy ? 'Iniciando…' : 'Aceitar quest',
                    style: const TextStyle(fontFamily: 'Mokgech', fontSize: 24),
                  ),
                ),
                TextButton(
                  onPressed: _busy
                      ? null
                      : () {
                          Navigator.pop(context);
                          Navigator.push(
                            context,
                            MaterialPageRoute<void>(builder: (_) => _QuestPicker()),
                          );
                        },
                  child: const Text(
                    'Trocar treino',
                    style: TextStyle(color: questInk, fontFamily: 'Mokgech', fontSize: 20),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _QuestPicker extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(title: const Text('Escolher quest')),
    body: SafeArea(child: _Quests(data: ref.watch(rpgendaProvider).requireValue)),
  );
}

class _History extends StatelessWidget {
  const _History({required this.data});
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

class _Settings extends StatelessWidget {
  const _Settings();
  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(24),
    children: [
      const RpgHeading('Configurações', back: false),
      const RpgPanel(
        child: Text(
          localMode
              ? 'Modo local • seus treinos ficam salvos neste aparelho.'
              : 'Modo conectado • dados vinculados à sua conta no servidor.',
        ),
      ),
      PixelButton(
        onPressed: () =>
            Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const RpgCatalogue())),
        child: const Text('Todos os Exercícios'),
      ),
      if (!localMode) ...[
        const HealthSyncSettingsTile(),
        ListTile(
          title: const Text('Medidas de saúde'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.pushNamed(context, MeasurementCategoriesScreen.routeName),
        ),
        ListTile(
          title: const Text('Troféus'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.pushNamed(context, TrophyScreen.routeName),
        ),
      ],
      ListTile(
        title: const Text('Sobre o RPGenda'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.pushNamed(context, AboutPage.routeName),
      ),
      const SizedBox(height: 24),
      const Text(
        'Os indicadores de vida e a insígnia são visuais. As regras de XP e recompensas ainda precisam ser definidas.',
        style: TextStyle(fontSize: 12),
      ),
    ],
  );
}
