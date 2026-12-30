import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wger/core/local_mode.dart';
import 'package:wger/core/splash_screen.dart';
import 'package:wger/features/account/providers/timezone_sync.dart';
import 'package:wger/features/health/providers/health_sync.dart';
import 'package:wger/features/rpgenda/controller.dart';
import 'package:wger/features/rpgenda/screens/history_screen.dart';
import 'package:wger/features/rpgenda/screens/home_screen.dart';
import 'package:wger/features/rpgenda/screens/quests_screen.dart';
import 'package:wger/features/rpgenda/screens/settings_screen.dart';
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
                    child: switch (_tab) {
                      0 => RpgHistory(data: data),
                      1 => RpgHome(data: data, onQuests: () => setState(() => _tab = 2)),
                      2 => RpgQuests(data: data),
                      _ => const RpgSettings(),
                    },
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
