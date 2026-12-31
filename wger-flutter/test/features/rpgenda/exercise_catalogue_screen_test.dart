import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wger/core/network/network_provider.dart';
import 'package:wger/core/splash_screen.dart';
import 'package:wger/features/exercises/models/exercise.dart';
import 'package:wger/features/exercises/providers/exercises_notifier.dart';
import 'package:wger/features/exercises/screens/exercise_screen.dart';
import 'package:wger/features/rpgenda/catalogue/screens/exercise_catalogue_screen.dart';
import 'package:wger/features/rpgenda/widgets/pixel_button.dart';
import 'package:wger/l10n/generated/app_localizations.dart';
import 'package:wger/l10n/localizations_delegates.dart';

import '../../../test_data/exercises.dart';

import 'quiet.dart';

class _SeededExercises extends Exercises {
  _SeededExercises(this.source);

  final Stream<ExerciseState> source;

  @override
  Stream<ExerciseState> build() => source;
}

void main() {
  final captureKey = GlobalKey();
  final catalogue = [testBenchPress, testCrunches, testSquats];

  Widget app({
    bool selecting = false,
    bool online = true,
    List<Exercise> initial = const [],
    Stream<ExerciseState>? source,
    void Function(List<Exercise>?)? onResult,
  }) {
    return ProviderScope(
      overrides: [
        exercisesProvider.overrideWith(
          () => _SeededExercises(source ?? Stream.value(ExerciseState(catalogue))),
        ),
        exerciseCategoriesProvider.overrideWith((ref) => Stream.value(const [testCategoryLegs])),
        exerciseEquipmentProvider.overrideWith((ref) => Stream.value(const [testEquipmentBench])),
        networkStatusProvider.overrideWithValue(online),
        quietPrefs,
      ],
      child: MaterialApp(
        locale: const Locale('pt', 'BR'),
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routes: {
          ExerciseDetailScreen.routeName: (context) =>
              const Scaffold(body: Text('Exercise details')),
        },
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                final result = await Navigator.of(context).push<List<Exercise>>(
                  MaterialPageRoute(
                    builder: (_) => RepaintBoundary(
                      key: captureKey,
                      child: ExerciseCatalogueScreen(
                        selecting: selecting,
                        initialSelection: initial,
                      ),
                    ),
                  ),
                );
                onResult?.call(result);
              },
              child: const Text('Open catalogue'),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> open(WidgetTester tester, Widget widget) async {
    await tester.pumpWidget(widget);
    await tester.tap(find.text('Open catalogue'));
    await tester.pumpAndSettle();
  }

  Future<void> confirm(WidgetTester tester) async {
    final button = find.widgetWithText(PixelButton, 'Adicionar selecionados');
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  testWidgets('retains selected exercises across search and returns them to its caller', (
    tester,
  ) async {
    List<Exercise>? result;
    await open(tester, app(selecting: true, onResult: (value) => result = value));
    await tester.tap(find.text('Bench press'));
    await tester.pumpAndSettle();
    expect(find.text('Exercícios selecionados (1)'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('rpgenda-exercise-search')), 'Crunch');
    await tester.pumpAndSettle();
    expect(find.text('Bench press'), findsNothing);
    expect(find.text('Exercícios selecionados (1)'), findsOneWidget);
    await confirm(tester);
    expect(result?.map((exercise) => exercise.id), [testBenchPress.id]);
  });

  testWidgets('toggling an initial selection prevents duplicate results', (tester) async {
    await open(tester, app(selecting: true, initial: [testBenchPress]));
    expect(find.text('Exercícios selecionados (1)'), findsOneWidget);
    await tester.tap(find.text('Bench press'));
    await tester.pumpAndSettle();
    expect(find.text('Exercícios selecionados (0)'), findsOneWidget);
    final button = tester.widget<PixelButton>(
      find.widgetWithText(PixelButton, 'Adicionar selecionados'),
    );
    expect(button.onPressed, isNull);
  });

  testWidgets('cancel returns null without changing the caller selection', (tester) async {
    var returned = false;
    final initial = [testBenchPress];
    await open(
      tester,
      app(
        selecting: true,
        initial: initial,
        onResult: (value) {
          returned = true;
          expect(value, isNull);
        },
      ),
    );
    final cancel = find.bySemanticsLabel('Cancelar');
    await tester.ensureVisible(cancel);
    await tester.pumpAndSettle();
    await tester.tap(cancel);
    await tester.pumpAndSettle();
    expect(returned, isTrue);
    expect(initial, [testBenchPress]);
  });

  testWidgets('browse mode opens exercise detail without a submission action', (tester) async {
    await open(tester, app(online: false));
    final add = find.byWidgetPredicate(
      (widget) => widget is PixelButton && widget.semanticLabel == 'Adicionar exercício',
    );
    expect(add, findsNothing);
    await tester.tap(find.text('Bench press'));
    await tester.pumpAndSettle();
    expect(find.text('Exercise details'), findsOneWidget);
  });

  testWidgets('shows catalogue failure instead of a misleading empty result', (tester) async {
    await open(tester, app(source: Stream.error(StateError('Offline database unavailable'))));
    expect(find.text('Não foi possível carregar o catálogo de exercícios.'), findsOneWidget);
    expect(find.text('Tentar novamente'), findsOneWidget);
    expect(find.text('Nenhum exercício encontrado.'), findsNothing);
  });

  testWidgets('does not return an exercise removed by a later sync', (tester) async {
    final source = StreamController<ExerciseState>();
    addTearDown(source.close);
    await tester.pumpWidget(app(selecting: true, initial: [testBenchPress], source: source.stream));
    await tester.tap(find.text('Open catalogue'));
    await tester.pump();
    source.add(ExerciseState(catalogue));
    await tester.pumpAndSettle();
    expect(find.text('Exercícios selecionados (1)'), findsOneWidget);
    source.add(ExerciseState([testCrunches, testSquats]));
    await tester.pumpAndSettle();
    expect(find.text('Exercícios selecionados (0)'), findsOneWidget);
    final confirm = tester.widget<PixelButton>(
      find.widgetWithText(PixelButton, 'Adicionar selecionados'),
    );
    expect(confirm.onPressed, isNull);
  });

  testWidgets('catalogue fits a small screen with enlarged text', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await open(tester, app(selecting: true));
    expect(tester.takeException(), isNull);
  });

  testWidgets('captures the catalogue and splash when explicitly requested', (tester) async {
    const output = String.fromEnvironment('RPGenda_SCREENSHOTS');
    if (output.isEmpty) {
      return;
    }
    tester.view.physicalSize = const Size(402, 875);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.runAsync(() async {
      for (final (family, path) in [
        ('Inter', 'assets/fonts/rpgenda/Inter.ttf'),
        ('PixelifySans', 'assets/fonts/rpgenda/PixelifySans.ttf'),
        ('MaterialIcons', 'fonts/MaterialIcons-Regular.otf'),
      ]) {
        await (FontLoader(family)..addFont(rootBundle.load(path))).load();
      }
    });
    await open(tester, app(selecting: true));
    Future<void> capture(String name) async {
      final boundary = captureKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage();
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      await File('$output/$name.png').writeAsBytes(bytes!.buffer.asUint8List());
    }

    await tester.runAsync(() => capture('catalogue'));
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await tester.pumpWidget(
      MaterialApp(
        home: RepaintBoundary(key: captureKey, child: const SplashScreen()),
      ),
    );
    await tester.runAsync(
      () => precacheImage(
        const AssetImage('assets/rpgenda/logo_transparent.png'),
        captureKey.currentContext!,
      ),
    );
    await tester.pumpAndSettle();
    await tester.runAsync(() => capture('splash'));
  });
}
