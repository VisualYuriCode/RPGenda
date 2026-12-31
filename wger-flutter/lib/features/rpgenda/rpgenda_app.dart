import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wger/core/local_mode.dart';
import 'package:wger/core/splash_screen.dart';
import 'package:wger/features/account/providers/timezone_sync.dart';
import 'package:wger/features/health/providers/health_sync.dart';
import 'package:wger/features/rpgenda/account/account_api.dart';
import 'package:wger/features/rpgenda/account/account_session.dart';
import 'package:wger/features/rpgenda/account/screens/login_screen.dart';
import 'package:wger/features/rpgenda/bag/screens/bag_screen.dart';
import 'package:wger/features/rpgenda/home/screens/home_screen.dart';
import 'package:wger/features/rpgenda/models/agenda.dart';
import 'package:wger/features/rpgenda/providers/rpgenda_controller.dart';
import 'package:wger/features/rpgenda/quests/screens/quests_screen.dart';
import 'package:wger/features/rpgenda/settings/screens/settings_screen.dart';
import 'package:wger/features/rpgenda/theme.dart';
import 'package:wger/features/rpgenda/widgets/background.dart';
import 'package:wger/features/rpgenda/widgets/design.dart';
import 'package:wger/features/rpgenda/widgets/navigation_bar.dart';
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
    // With accounts, the data on screen belongs to whoever is signed in: nothing loads
    // before that is known, and nobody signed in means the login screen.
    final accounts = ref.watch(rpgAccountsEnabledProvider);
    final account = accounts ? ref.watch(rpgAccountProvider) : null;
    // Watched from the first frame, so the data loads behind the splash screen.
    final data = accounts && account?.value == null ? null : ref.watch(rpgendaProvider);
    return Theme(
      data: rpgendaTheme(Theme.of(context)),
      child: !_ready || (account?.isLoading ?? false)
          ? const SplashScreen()
          : data == null
          ? const RpgLoginScreen()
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
                          if (accounts) ...[
                            const SizedBox(height: 12),
                            PixelButton(
                              tone: PixelButtonTone.neutral,
                              onPressed: () => ref.read(rpgAccountProvider.notifier).logout(),
                              child: const Text('Sair da conta'),
                            ),
                          ],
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
      ref.read(rpgendaProvider.notifier).refresh();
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
    return RpgBackground(
      switch (_tab) {
        0 => RpgBackdrop.history,
        1 => RpgBackdrop.home,
        2 => RpgBackdrop.quests,
        _ => RpgBackdrop.settings,
      },
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 500),
              child: Column(
                children: [
                  Expanded(
                    // One tab fades into the next.
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 160),
                      layoutBuilder: (current, previous) =>
                          Stack(fit: StackFit.expand, children: [...previous, ?current]),
                      child: KeyedSubtree(
                        key: ValueKey(_tab),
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
                    ),
                  ),
                  RpgNavigation(selected: _tab, onSelect: (index) => setState(() => _tab = index)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
