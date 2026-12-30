import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wger/features/rpgenda/controller.dart';
import 'package:wger/features/rpgenda/models.dart';
import 'package:wger/features/rpgenda/repository.dart';
import 'package:wger/features/rpgenda/screens/app.dart';
import 'package:wger/features/rpgenda/theme.dart';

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
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  ProviderContainer container(MemoryStorage storage) =>
      ProviderContainer(overrides: [rpgendaStorageProvider.overrideWithValue(storage)]);

  test('quest is a day; prescriptions, active session and history survive restart', () async {
    final storage = MemoryStorage();
    var c = container(storage);
    await c.read(rpgendaProvider.future);
    var controller = c.read(rpgendaProvider.notifier);
    await controller.saveQuest(
      name: 'Treino A',
      exercises: [const RpgPrescription(exerciseId: -1, sets: 2, reps: 12, weight: 20)],
    );
    final q = c.read(rpgendaProvider).requireValue.quests.single;
    expect(q.day.routineId, -1);
    expect(q.id, isNegative);
    expect(c.read(rpgendaProvider).requireValue.exercise(-1)!.reps, 8);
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
    const exercise = RpgPrescription(exerciseId: -1, sets: 3, reps: 8, weight: 0);
    await controller.saveQuest(name: 'Treino A', exercises: [exercise]);
    await controller.saveQuest(
      name: 'Treino B',
      exercises: [exercise, starterExercises[1].prescription()],
    );
    final quests = c.read(rpgendaProvider).requireValue.quests;
    await controller.startQuest(quests.first.id);
    await expectLater(
      controller.completeExercise(-1),
      throwsA(
        isA<StateError>().having(
          (e) => e.message,
          'message',
          'Preencha pelo menos uma linha do exercício',
        ),
      ),
    );
    await controller.editSet(1, reps: 12, weight: 22.5);
    await controller.completeExercise(-1);
    final first = c.read(rpgendaProvider).requireValue.active!.sets;
    expect(first.every((set) => set.done && set.reps == 12 && set.weight == 22.5), isTrue);
    await controller.editSet(0, reps: 10, weight: 25);
    await controller.editSet(1, done: false);
    await controller.finishQuest(allowIncomplete: true);

    await controller.startQuest(quests.last.id);
    await controller.editSet(2, weight: 30);
    await controller.completeExercise(-1);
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
        const RpgPrescription(exerciseId: -1, sets: 3, reps: 12, weight: 20),
        starterExercises[2].prescription(),
      ],
    );
    final quest = c.read(rpgendaProvider).requireValue.quests.single;
    await controller.startQuest(quest.id);
    await controller.editSet(1, done: true, weight: 22.5);
    await expectLater(controller.replaceExercise(-1, -3), throwsArgumentError);
    await controller.replaceExercise(-1, -2);

    final saved = await RpgendaRepository(storage, 'test').load();
    expect(saved.quests.single.exercises.map((p) => p.exerciseId), [-1, -3]);
    final active = saved.active!;
    expect(active.quest.exercises.map((p) => p.exerciseId), [-1, -2, -3]);
    expect(active.quest.exercises.take(2).map((p) => p.sets), [1, 2]);
    expect(active.sets.take(3).map((set) => set.exerciseId), [-2, -1, -2]);
    expect(active.sets[1].weight, 22.5);
    expect(active.sets[1].done, isTrue);
    expect(active.sets[0].weight, starterExercises[1].weight);
    expect(active.sets[0].reps, starterExercises[1].reps);
    expect(active.sets[0].done, isFalse);
    expect(active.sets[2].done, isFalse);
    await expectLater(controller.replaceExercise(-1, -4), throwsStateError);
  });

  test('failed persistence keeps previous state and subsequent writes recover', () async {
    final storage = MemoryStorage();
    final c = container(storage);
    addTearDown(c.dispose);
    await c.read(rpgendaProvider.future);
    final controller = c.read(rpgendaProvider.notifier);
    storage.fail = true;
    await expectLater(
      controller.saveQuest(name: 'Treino A', exercises: [starterExercises.first.prescription()]),
      throwsA(isA<FileSystemException>()),
    );
    expect(c.read(rpgendaProvider).requireValue.quests, isEmpty);
    storage.fail = false;
    await controller.saveQuest(
      name: 'Treino B',
      exercises: [starterExercises.first.prescription()],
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
    await tester.tap(find.bySemanticsLabel('Nova quest'));
    await tester.pumpAndSettle();
    await capture('06-create-quest');
    await tester.enterText(find.byType(TextField).first, 'Treino A');
    await tap('+ Adicionar');
    await capture('08-catalogue');
    tester.view.physicalSize = const Size(320, 568);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    tester.view.physicalSize = const Size(402, 900);
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Criar exercício'));
    await tester.pumpAndSettle();
    await capture('07-create-exercise');
    await tester.enterText(find.byType(TextFormField).first, 'Flexão');
    await tap('Peito');
    await tap('Criar exercício');
    expect(
      c.read(rpgendaProvider).requireValue.exercises.where((e) => e.name == 'Flexão'),
      hasLength(1),
    );
    await tap('Supino reto');
    await tap('Adicionar selecionados');
    await tap('Supino reto');
    await capture('10-edit-exercise');
    await tester.enterText(find.byKey(const ValueKey('Séries')), '1');
    await tap('Salvar');
    await tap('Criar quest');
    expect(c.read(rpgendaProvider).requireValue.quests.single.exercises.single.sets, 1);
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
    expect(find.text('Supino reto'), findsNothing);
    await tap('Agachamento');
    await tap('Confirmar troca');
    expect(find.text('Agachamento'), findsOneWidget);
    await tap('Trocar exercício');
    await tap('Supino reto');
    await tap('Confirmar troca');
    await tap('Cabei');
    expect(find.text('Preencha pelo menos uma linha do exercício'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, '22.5');
    await tap('Cabei');
    expect(find.byType(TextField), findsNothing);
    expect(find.text('Supino reto'), findsOneWidget);
    await tap('Cabado');
    expect(find.byType(TextField), findsNWidgets(2));
    await tester.enterText(find.byType(TextField).last, '24.5');
    await tap('Acabei');
    expect(c.read(rpgendaProvider).requireValue.history.length, 1);
    expect(c.read(rpgendaProvider).requireValue.history.single.sets.single.weight, 24.5);
    expect(c.read(rpgendaProvider).requireValue.active, isNull);
    expect(jsonDecode(storage.value!)['history'], hasLength(1));
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    final restored = await RpgendaRepository(storage, 'test').load();
    expect(restored.quests.single.name, 'Peito A');
  });
}
