import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wger/core/local_mode.dart';
import 'package:wger/core/splash_screen.dart';
import 'package:wger/features/account/providers/timezone_sync.dart';
import 'package:wger/features/health/providers/health_sync.dart';
import 'package:wger/features/rpgenda/bag/screens/bag_screen.dart';
import 'package:wger/features/rpgenda/home/screens/home_screen.dart';
import 'package:wger/features/rpgenda/models/agenda.dart';
import 'package:wger/features/rpgenda/providers/rpgenda_controller.dart';
import 'package:wger/features/rpgenda/quests/screens/quests_screen.dart';
import 'package:wger/features/rpgenda/settings/screens/settings_screen.dart';
import 'package:wger/features/rpgenda/theme.dart';
import 'package:wger/features/rpgenda/widgets/design.dart';
import 'package:wger/features/rpgenda/widgets/pixel_button.dart';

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

class _ShellState extends ConsumerState<_Shell> with WidgetsBindingObserver {
  int _tab = 1;
  Timer? _midnight;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scheduleDayChange();
  }

  void _scheduleDayChange() {
    _midnight?.cancel();
    final now = clock.now();
    _midnight = Timer(rpgShiftDay(rpgCalendarDay(now), 1).difference(now), _refreshDay);
  }

  void _refreshDay() {
    if (mounted) {
      setState(_scheduleDayChange);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshDay();
    }
  }

  @override
  void dispose() {
    _midnight?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(rpgendaProvider).requireValue;
    final agenda = RpgAgenda(data, clock.now());
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: Column(
              children: [
                Expanded(
                  child: switch (_tab) {
                    0 => RpgBag(data: data, agenda: agenda),
                    1 => RpgHomeScreen(
                      data: data,
                      agenda: agenda,
                      onNewWorkout: () => setState(() => _tab = 2),
                    ),
                    2 => RpgQuestsScreen(data: data),
                    _ => const RpgSettingsScreen(),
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
                    message: ['Mochila', 'Início', 'Minhas quests', 'Configurações'][i],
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
