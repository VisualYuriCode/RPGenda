import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wger/features/rpgenda/account/account_api.dart';
import 'package:wger/features/rpgenda/models/agenda.dart';
import 'package:wger/features/rpgenda/models/rpgenda_data.dart';
import 'package:wger/features/rpgenda/providers/rpgenda_controller.dart';
import 'package:wger/features/rpgenda/providers/rpgenda_repository.dart';
import 'package:wger/features/rpgenda/rpgenda_app.dart';
import 'package:wger/features/rpgenda/theme.dart';
import 'package:wger/features/rpgenda/widgets/design.dart';
import 'package:wger/features/rpgenda/widgets/pixel_button.dart';

import 'quiet.dart';

const bench = RpgExercise(id: 100044, name: 'Supino Reto com Barra - Pegada Média', group: 'Peito');
const incline = RpgExercise(id: 100344, name: 'Supino Inclinado com Halteres', group: 'Peito');
const squat = RpgExercise(id: 100048, name: 'Agachamento Livre com Barra', group: 'Pernas');

class MemoryStorage implements RpgendaStorage {
  String? value;
  bool fail = false;
  @override
  Future<String?> read(String key) async => value;
  @override
  Future<void> write(String key, String value) async {
    if (fail) {
      throw const FileSystemException('Disk full');
    }
    this.value = value;
  }

  @override
  Future<void> remove(String key) async => value = null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // These tests are about the app itself, so they run it without accounts.
  ProviderContainer container(MemoryStorage storage) => ProviderContainer(
    overrides: [
      rpgendaStorageProvider.overrideWithValue(storage),
      rpgApiUrlProvider.overrideWithValue(''),
      quietPrefs,
    ],
  );

  test('quest is a day; prescriptions, active session and history survive restart', () async {
    final storage = MemoryStorage();
    var c = container(storage);
    await c.read(rpgendaProvider.future);
    var controller = c.read(rpgendaProvider.notifier);
    await controller.saveQuest(
      name: 'Treino A',
      exercises: [const RpgPrescription(exerciseId: 100044, sets: 2, reps: 12, weight: 20)],
    );
    final q = c.read(rpgendaProvider).requireValue.quests.single;
    expect(q.day.routineId, -1);
    expect(q.id, isNegative);
    expect(c.read(rpgendaProvider).requireValue.exercise(bench.id)!.reps, 8);
    await controller.startQuest(q.id);
    await controller.editSet(0, done: true, weight: 22.5);
    c.dispose();
    c = container(storage);
    await c.read(rpgendaProvider.future);
    controller = c.read(rpgendaProvider.notifier);
    expect(c.read(rpgendaProvider).requireValue.active!.sets.first.weight, 22.5);
    await expectLater(controller.finishQuest(), throwsStateError);
    await controller.editSet(0, done: false);
    await expectLater(controller.finishQuest(allowIncomplete: true), throwsStateError);
    await controller.editSet(0, done: true);
    await controller.finishQuest(allowIncomplete: true);
    c.dispose();
    c = container(storage);
    final saved = await c.read(rpgendaProvider.future);
    expect(saved.active, isNull);
    expect(saved.history.single.sets.where((s) => s.done).length, 1);
    expect(saved.history.single.quest.name, 'Treino A');
    c.dispose();
  });

  test('Cabei requires an entered row or completed sets from an earlier quest', () async {
    final storage = MemoryStorage();
    final c = container(storage);
    addTearDown(c.dispose);
    await c.read(rpgendaProvider.future);
    final controller = c.read(rpgendaProvider.notifier);
    const exercise = RpgPrescription(exerciseId: 100044, sets: 3, reps: 8, weight: 0);
    await controller.saveQuest(name: 'Treino A', exercises: [exercise]);
    await controller.saveQuest(
      name: 'Treino B',
      exercises: [exercise, incline.prescription()],
    );
    final quests = c.read(rpgendaProvider).requireValue.quests;
    await controller.startQuest(quests.first.id);
    await expectLater(
      controller.completeExercise(bench.id),
      throwsA(
        isA<StateError>().having(
          (e) => e.message,
          'message',
          'Preencha pelo menos uma linha do exercício',
        ),
      ),
    );
    await controller.editSet(1, reps: 12, weight: 22.5);
    await controller.completeExercise(bench.id);
    final first = c.read(rpgendaProvider).requireValue.active!.sets;
    expect(first.every((set) => set.done && set.reps == 12 && set.weight == 22.5), isTrue);
    await controller.editSet(0, reps: 10, weight: 25);
    await controller.editSet(1, done: false);
    await controller.finishQuest(allowIncomplete: true);

    await controller.startQuest(quests.last.id);
    await controller.editSet(2, weight: 30);
    await controller.completeExercise(bench.id);
    final current = c.read(rpgendaProvider).requireValue.active!.sets;
    expect(current.take(3).map((set) => set.weight), [25, 22.5, 30]);
    expect(current.take(3).every((set) => set.done), isTrue);
    expect(current.skip(3).every((set) => !set.done), isTrue);
  });

  test('replacing an exercise keeps completed sets and updates only the active quest', () async {
    final storage = MemoryStorage();
    final c = container(storage);
    addTearDown(c.dispose);
    await c.read(rpgendaProvider.future);
    final controller = c.read(rpgendaProvider.notifier);
    await controller.saveQuest(
      name: 'Treino A',
      exercises: [
        const RpgPrescription(exerciseId: 100044, sets: 3, reps: 12, weight: 20),
        squat.prescription(),
      ],
    );
    final quest = c.read(rpgendaProvider).requireValue.quests.single;
    await controller.startQuest(quest.id);
    await controller.editSet(1, done: true, weight: 22.5);
    await expectLater(controller.replaceExercise(bench.id, squat.id), throwsArgumentError);
    await controller.replaceExercise(bench.id, incline.id);

    final saved = await RpgendaRepository(storage, 'test').load();
    expect(saved.quests.single.exercises.map((p) => p.exerciseId), [bench.id, squat.id]);
    final active = saved.active!;
    expect(active.quest.exercises.map((p) => p.exerciseId), [bench.id, incline.id, squat.id]);
    expect(active.quest.exercises.take(2).map((p) => p.sets), [1, 2]);
    expect(active.sets.take(3).map((set) => set.exerciseId), [incline.id, bench.id, incline.id]);
    expect(active.sets[1].weight, 22.5);
    expect(active.sets[1].done, isTrue);
    expect(active.sets[0].weight, incline.weight);
    expect(active.sets[0].reps, incline.reps);
    expect(active.sets[0].done, isFalse);
    expect(active.sets[2].done, isFalse);
    await expectLater(controller.replaceExercise(bench.id, 100001), throwsStateError);
  });

  test('failed persistence keeps previous state and subsequent writes recover', () async {
    final storage = MemoryStorage();
    final c = container(storage);
    addTearDown(c.dispose);
    await c.read(rpgendaProvider.future);
    final controller = c.read(rpgendaProvider.notifier);
    storage.fail = true;
    await expectLater(
      controller.saveQuest(name: 'Treino A', exercises: [bench.prescription()]),
      throwsA(isA<FileSystemException>()),
    );
    expect(c.read(rpgendaProvider).requireValue.quests, isEmpty);
    storage.fail = false;
    await controller.saveQuest(
      name: 'Treino B',
      exercises: [bench.prescription()],
    );
    expect(c.read(rpgendaProvider).requireValue.quests.single.name, 'Treino B');
  });

  test('invalid data cannot create empty quests or erase corrupt storage', () async {
    final storage = MemoryStorage();
    final c = container(storage);
    addTearDown(c.dispose);
    await c.read(rpgendaProvider.future);
    await expectLater(
      c.read(rpgendaProvider.notifier).saveQuest(name: 'Treino A', exercises: []),
      throwsArgumentError,
    );
    storage.value = 'broken';
    await expectLater(RpgendaRepository(storage, 'test').load(), throwsFormatException);
    expect(storage.value, 'broken');
  });

  test('Agenda forecasts rest after three workout days and keeps history in OFF mode', () async {
    final storage = MemoryStorage();
    final c = container(storage);
    addTearDown(c.dispose);
    final initial = await c.read(rpgendaProvider.future);
    expect(initial.agendaEnabled, isFalse);
    expect(initial.exercises.length, 873);
    expect(initial.exercise(bench.id)?.group, 'Peito');
    // Every group of the catalogue must be one the app can filter by.
    expect(
      initial.exercises.map((e) => e.group).toSet().difference(rpgMuscleGroups.toSet()),
      isEmpty,
    );
    final controller = c.read(rpgendaProvider.notifier);
    await controller.saveQuest(name: 'Treino A', exercises: [bench.prescription()]);
    await controller.saveQuest(name: 'Treino B', exercises: [squat.prescription()]);
    await controller.setAgendaEnabled(true);
    final data = c.read(rpgendaProvider).requireValue;
    final today = DateTime(2026, 12, 28);
    final history = [
      for (var offset = -3; offset < 0; offset++)
        RpgWorkout(
          quest: data.quests.first,
          started: rpgShiftDay(today, offset),
          ended: rpgShiftDay(today, offset).add(const Duration(hours: 1)),
          sets: [RpgSet(exerciseId: bench.id, reps: 8, weight: 0, done: true)],
        ),
    ];
    final agenda = RpgAgenda(data.copyWith(history: history), today);
    expect(agenda.suggestions.containsKey(today), isTrue);
    expect(agenda.suggestions[today], isNull);
    expect(agenda.suggestions[rpgShiftDay(today, 1)]?.name, 'Treino B');
    await controller.toggleRestWeekday(DateTime.tuesday);
    final saved = await RpgendaRepository(storage, 'test').load();
    expect(saved.agendaEnabled, isTrue);
    expect(saved.restWeekdays, {DateTime.tuesday});
    final configured = RpgAgenda(saved.copyWith(history: history), today);
    expect(configured.suggestions.containsKey(rpgShiftDay(today, 1)), isTrue);
    expect(configured.suggestions[rpgShiftDay(today, 1)], isNull);
    expect(configured.suggestions[rpgShiftDay(today, 2)]?.name, 'Treino B');
    final disabled = RpgAgenda(saved.copyWith(history: history, agendaEnabled: false), today);
    expect(disabled.history.length, 3);
    expect(disabled.suggestions, isEmpty);
  });

  test('set removal keeps other row identities and can leave an empty exercise', () async {
    final c = container(MemoryStorage());
    addTearDown(c.dispose);
    await c.read(rpgendaProvider.future);
    final controller = c.read(rpgendaProvider.notifier);
    await controller.saveQuest(name: 'Treino A', exercises: [bench.prescription()]);
    await controller.startQuest(c.read(rpgendaProvider).requireValue.quests.single.id);
    await controller.editSet(0, weight: 18);
    await controller.completeExercise(bench.id, toggle: true);
    await controller.completeExercise(bench.id, toggle: true);
    await controller.removeSet(bench.id, 0);
    var active = c.read(rpgendaProvider).requireValue.active!;
    expect(active.sets.map((set) => set.done), [false, false]);
    expect(active.sets.map((set) => set.weight), [18, 18]);
    expect(active.sets.map((set) => set.rowId), [1, 2]);
    await controller.removeSet(bench.id, 2);
    await controller.removeSet(bench.id, 1);
    await controller.addSet(bench.id);
    active = c.read(rpgendaProvider).requireValue.active!;
    expect(active.sets.single.exerciseId, bench.id);
    expect(active.sets.single.done, isFalse);
  });

  testWidgets('ten screens: create, configure, edit, accept, complete and reopen', (tester) async {
    tester.view.reset();
    tester.view.physicalSize = const Size(402, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final font in ['GrapeSoda', 'Mokgech', 'Inter', 'PixelifySans']) {
      final loader = FontLoader(font)
        ..addFont(
          rootBundle.load(
            'assets/fonts/rpgenda/${font == 'Mokgech' ? 'Mokgech-Regular' : font}.ttf',
          ),
        );
      await loader.load();
    }
    final storage = MemoryStorage();
    final c = container(storage);
    addTearDown(c.dispose);
    final key = GlobalKey();
    Future<void> capture(String name) async {
      const dir = String.fromEnvironment('RPGenda_SCREENSHOTS');
      if (dir.isEmpty) {
        return;
      }
      await tester.runAsync(() async {
        final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await boundary.toImage();
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        await File('$dir/$name.png').writeAsBytes(bytes!.buffer.asUint8List());
        image.dispose();
      });
    }

    Future<void> tap(String text) async {
      await tester.tap(find.text(text).last);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: MaterialApp(
          theme: rpgendaTheme(ThemeData.dark()),
          builder: (_, child) => RepaintBoundary(key: key, child: child),
          home: const RpgendaApp(),
        ),
      ),
    );
    await tester.pump();
    await tester.runAsync(() async {
      for (final f in Directory(
        'assets/rpgenda',
      ).listSync().whereType<File>().where((f) => f.path.endsWith('.png'))) {
        await precacheImage(
          AssetImage('assets/rpgenda/${f.uri.pathSegments.last}'),
          key.currentContext!,
        );
      }
    });
    await tester.pump();
    await capture('01-splash');
    await tester.pumpAndSettle(const Duration(seconds: 2));
    await capture('02-home-empty');
    await tap('Criar minha quest');
    await capture('06-create-quest');
    await tester.enterText(find.byType(TextField).first, 'Treino A');
    await tap('+ Adicionar');
    await capture('08-catalogue');
    tester.view.physicalSize = const Size(320, 568);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    tester.view.physicalSize = const Size(402, 900);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(RpgFilterChip, 'Peito'));
    await tester.pumpAndSettle();
    expect(find.text('Abdominal 3/4'), findsNothing);
    await tester.enterText(find.byType(TextField).first, 'supino reto com barra - pegada media');
    await tester.pumpAndSettle();
    await tap(bench.name);
    await tap('Adicionar selecionados');
    await tap(bench.name);
    await capture('10-edit-exercise');
    await tester.enterText(find.byKey(const ValueKey('Séries')), '1');
    await tap('Salvar');
    await tap('Criar quest');
    expect(c.read(rpgendaProvider).requireValue.quests.single.exercises.single.sets, 1);
    await tester.tap(find.byTooltip('Minhas quests'));
    await tester.pumpAndSettle();
    await capture('03-quests');
    await tester.tap(find.byTooltip('Editar quest Treino A'));
    await tester.pumpAndSettle();
    await capture('09-edit-quest');
    await tester.enterText(find.byType(TextField).first, 'Peito A');
    await tap('Salvar');
    await tester.tap(find.byTooltip('Editar quest Peito A'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Descartar teste');
    await tester.tap(find.bySemanticsLabel('Voltar'));
    await tester.pumpAndSettle();
    expect(find.text('Descartar alterações?'), findsOneWidget);
    await tap('Cancelar');
    expect(find.text('Descartar teste'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Voltar'));
    await tester.pumpAndSettle();
    await tap('Descartar');
    expect(c.read(rpgendaProvider).requireValue.quests.single.name, 'Peito A');
    await tap('Peito A');
    await capture('04-confirmation');
    await tap('Aceitar quest');
    await capture('05-active');
    await tap('Trocar exercício');
    expect(find.text(bench.name), findsNothing);
    await tester.enterText(find.byType(TextField).first, squat.name);
    await tester.pumpAndSettle();
    await tap(squat.name);
    await tap('Confirmar troca');
    expect(find.text(squat.name), findsOneWidget);
    await tap('Trocar exercício');
    await tester.enterText(find.byType(TextField).first, bench.name);
    await tester.pumpAndSettle();
    await tap(bench.name);
    await tap('Confirmar troca');
    await tap('Cabei');
    expect(find.text('Preencha pelo menos uma linha do exercício'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, '22.5');
    await tap('Cabei');
    expect(find.byType(TextField), findsNothing);
    expect(find.text(bench.name), findsOneWidget);
    await tester.tap(find.byTooltip('Desmarcar todas as séries de ${bench.name}'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNWidgets(2));
    await tap('+ série');
    final longPress = await tester.startGesture(tester.getCenter(find.text('Série 2')));
    await tester.pump(const Duration(milliseconds: 900));
    expect(find.text('Excluir série 2?'), findsNothing);
    await tester.pump(const Duration(milliseconds: 150));
    await longPress.up();
    await tester.pumpAndSettle();
    expect(find.text('Excluir série 2?'), findsOneWidget);
    await tap('Excluir');
    expect(find.text('Série 2'), findsNothing);
    await tester.tap(find.byTooltip('Marcar todas as séries de ${bench.name}'));
    await tester.pumpAndSettle();
    await tap('Cabado');
    await tester.enterText(find.byType(TextField).last, '24.5');
    await tap('Acabei');
    expect(c.read(rpgendaProvider).requireValue.history.length, 1);
    expect(c.read(rpgendaProvider).requireValue.history.single.sets.single.weight, 24.5);
    expect(c.read(rpgendaProvider).requireValue.active, isNull);
    expect(jsonDecode(storage.value!)['history'], hasLength(1));
    await tester.tap(find.byTooltip('Início'));
    await tester.pumpAndSettle();
    await tap('Novo treino');
    expect(find.bySemanticsLabel('Nova quest'), findsOneWidget);
    await tap('Peito A');
    expect(find.text('Aceitar quest'), findsOneWidget);
    await tester.tapAt(const Offset(4, 4));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Mochila'));
    await tester.pumpAndSettle();
    expect(find.text('Agenda OFF'), findsOneWidget);
    expect(find.text('Peito A'), findsOneWidget);
    await capture('11-bag');
    final date = rpgCalendarDay(c.read(rpgendaProvider).requireValue.history.single.ended!);
    final marker = find.byKey(ValueKey('agenda-marker-${date.year}-${date.month}-${date.day}'));
    await tester.ensureVisible(marker);
    await tester.tapAt(tester.getCenter(marker));
    await tester.pumpAndSettle();
    final dateFilter = find.byKey(const Key('agenda-date-filter'));
    expect(dateFilter, findsOneWidget);
    expect(find.text('Resumo do treino'), findsNothing);
    await tester.ensureVisible(dateFilter);
    await tester.tap(dateFilter);
    await tester.pumpAndSettle();
    expect(dateFilter, findsNothing);
    await tester.ensureVisible(find.text('Peito A'));
    await tap('Peito A');
    expect(find.text('Resumo do treino'), findsOneWidget);
    expect(find.text(bench.name), findsOneWidget);
    expect(find.text('Série 1 • 8 reps • 24,5 kg'), findsOneWidget);
    await capture('12-workout-details');
    await tester.tap(
      find.byWidgetPredicate(
        (widget) => widget is PixelButton && widget.semanticLabel == 'Voltar',
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Agenda OFF'));
    await tap('Agenda OFF');
    expect(find.text('Agenda ON'), findsOneWidget);
    expect(find.text('Peito A'), findsOneWidget);
    await capture('13-bag-agenda-on');
    await tester.tap(find.byTooltip('Início'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Próximo dia'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.getCenter(find.text('Amanhã')).dx, greaterThan(201));
    await tester.pumpAndSettle();
    expect(find.text('Amanhã'), findsOneWidget);
    expect(find.text('Quest sugerida'), findsOneWidget);
    await capture('14-home-tomorrow');
    tester.view.physicalSize = const Size(320, 568);
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byKey(const Key('home-quest-frame'))).width, 272);
    expect(find.byType(Scrollable), findsNothing);
    await tester.drag(find.text('Amanhã'), const Offset(120, 0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.getCenter(find.text('Hoje')).dx, lessThan(160));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    final restored = await RpgendaRepository(storage, 'test').load();
    expect(restored.quests.single.name, 'Peito A');
  });
}
