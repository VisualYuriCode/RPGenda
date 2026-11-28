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
    for (final font in ['GrapeSoda', 'Mokgech', 'Inter']) {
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
        await precacheImage(AssetImage(f.path), key.currentContext!);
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
    await tap('Adicionar');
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
    await tester.enterText(find.byType(TextField).last, '22.5');
    await tester.tap(find.byTooltip('Concluir série 1 de Supino reto'));
    await tester.pumpAndSettle();
    await tap('Acabei');
    expect(c.read(rpgendaProvider).requireValue.history.length, 1);
    expect(c.read(rpgendaProvider).requireValue.history.single.sets.single.weight, 22.5);
    expect(c.read(rpgendaProvider).requireValue.active, isNull);
    expect(jsonDecode(storage.value!)['history'], hasLength(1));
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    final restored = await RpgendaRepository(storage, 'test').load();
    expect(restored.quests.single.name, 'Peito A');
  });
}
