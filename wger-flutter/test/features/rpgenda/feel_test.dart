import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wger/features/rpgenda/account/account_api.dart';
import 'package:wger/features/rpgenda/account/account_sync.dart';
import 'package:wger/features/rpgenda/feel/prefs.dart';
import 'package:wger/features/rpgenda/feel/sfx.dart';
import 'package:wger/features/rpgenda/hero/hero_art.dart';
import 'package:wger/features/rpgenda/hero/hero_look.dart';
import 'package:wger/features/rpgenda/hero/hero_sprite.dart';
import 'package:wger/features/rpgenda/hero/screens/hero_screen.dart';
import 'package:wger/features/rpgenda/models/rpgenda_data.dart';
import 'package:wger/features/rpgenda/providers/rpgenda_controller.dart';
import 'package:wger/features/rpgenda/providers/rpgenda_repository.dart';
import 'package:wger/features/rpgenda/rpgenda_app.dart';
import 'package:wger/features/rpgenda/theme.dart';
import 'package:wger/features/rpgenda/widgets/background.dart';
import 'package:wger/features/rpgenda/widgets/design.dart';
import 'package:wger/features/rpgenda/widgets/pixel_button.dart';

class _Storage implements RpgendaStorage {
  final values = <String, String>{};
  @override
  Future<String?> read(String key) async => values[key];
  @override
  Future<void> write(String key, String value) async => values[key] = value;
  @override
  Future<void> remove(String key) async => values.remove(key);
}

void main() {
  /// The app without accounts, with its sounds collected in [played] instead of played.
  ProviderContainer container({
    _Storage? storage,
    List<RpgSound>? played,
    RpgPrefs prefs = const RpgPrefs(motion: false),
  }) {
    final container = ProviderContainer(
      overrides: [
        rpgendaStorageProvider.overrideWithValue(storage ?? _Storage()),
        rpgApiUrlProvider.overrideWithValue(''),
        rpgPrefsProvider.overrideWith(() => RpgPrefsNotifier(prefs)),
        rpgSoundOutputProvider.overrideWithValue((sound) => played?.add(sound)),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  Future<void> show(WidgetTester tester, ProviderContainer container, Widget home) async {
    tester.view.physicalSize = const Size(402, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(theme: rpgendaTheme(ThemeData.dark()), home: home),
      ),
    );
  }

  /// The data was loaded off the test's fake clock (the catalogue is a large asset), so a
  /// save started by a tap finishes there too.
  Future<void> settleSave(WidgetTester tester) async {
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
    }
    await tester.pumpAndSettle();
  }

  group('hero art', () {
    test('every part is a rectangle inside the canvas and every pixel has a colour', () {
      const dynamic = '1234sdHhEG';
      void check(RpgSpritePart part, String where) {
        final width = part.rows.first.length;
        expect(part.rows.every((row) => row.length == width), isTrue, reason: where);
        expect(part.x, isNonNegative, reason: where);
        expect(part.y, isNonNegative, reason: where);
        expect(part.x + width, lessThanOrEqualTo(rpgSpriteSize), reason: where);
        expect(part.y + part.rows.length, lessThanOrEqualTo(rpgSpriteSize), reason: where);
        for (final char in part.rows.join().split('')) {
          expect(
            char == '.' || dynamic.contains(char) || rpgHeroFixedColors.containsKey(char),
            isTrue,
            reason: '$where: "$char"',
          );
        }
      }

      for (final kind in rpgHeroKinds) {
        for (final part in kind.parts) {
          check(part, kind.id);
        }
        // Every class has something of its own to do, in whole ticks of the sprite's clock.
        expect(kind.act, isNotEmpty, reason: kind.id);
        expect(kind.actTick % 100, 0, reason: kind.id);
        for (final (index, frame) in kind.act.indexed) {
          for (final part in frame.parts) {
            check(part, '${kind.id}, frame $index');
          }
          expect(frame.dx.abs(), lessThanOrEqualTo(1), reason: kind.id);
        }
        expect(kind.color, lessThan(rpgHeroColors.length));
        expect(kind.skin, lessThan(rpgHeroSkins.length));
        expect(kind.hair, lessThan(rpgHeroHairs.length));
      }
      expect(rpgHeroColors.every((c) => c.tones.length == 4), isTrue);
      expect(rpgHeroKinds.map((k) => k.id).toSet(), hasLength(rpgHeroKinds.length));
    });
  });

  group('hero look', () {
    test('survives saving, and what this version does not know becomes the default', () {
      const look = RpgHeroLook(kind: 'mago', color: 4, skin: 3, hair: 5);
      final mage = rpgHeroKinds.firstWhere((k) => k.id == 'mago');
      expect(RpgHeroLook.fromJson(jsonDecode(jsonEncode(look.toJson()))), look);
      expect(RpgHeroLook.fromJson(null), const RpgHeroLook());
      expect(RpgHeroLook.fromJson('ladino'), const RpgHeroLook());
      // A class from a newer app, a colour past the end of the list.
      final odd = RpgHeroLook.fromJson(const {'kind': 'dragao', 'color': 99});
      expect(odd.kind, rpgHeroKinds.first.id);
      expect(odd.color, rpgHeroKinds.first.color);
      expect(RpgHeroLook.fromJson(const {'kind': 'mago', 'color': -1}), RpgHeroLook.of(mage));
      // A hero saved before the skin and the hair could be chosen keeps those of its class.
      expect(
        RpgHeroLook.fromJson(const {'kind': 'mago', 'color': 6}),
        RpgHeroLook.of(mage).copyWith(color: 6),
      );
    });

    test('data saved before heroes existed opens with the default hero', () {
      final old = const RpgendaData().toJson()..remove('hero');
      expect(RpgendaData.fromJson(old).hero, const RpgHeroLook());
    });

    test('is saved on the device and travels with the account records', () async {
      final storage = _Storage();
      final first = container(storage: storage);
      await first.read(rpgendaProvider.future);
      const look = RpgHeroLook(kind: 'cleriga', color: 9, skin: 2, hair: 1);
      await first.read(rpgendaProvider.notifier).setHero(look);

      final reopened = container(storage: storage);
      final data = await reopened.read(rpgendaProvider.future);
      expect(data.hero, look);
      expect(rpgDataFromRecords(rpgRecords(data)).hero, look);
    });
  });

  group('preferences', () {
    test('are remembered on the device', () async {
      final storage = _Storage();
      ProviderContainer open() {
        final container = ProviderContainer(
          overrides: [rpgendaStorageProvider.overrideWithValue(storage)],
        );
        addTearDown(container.dispose);
        return container;
      }

      final first = open();
      expect(first.read(rpgPrefsProvider).sound, isTrue);
      expect(first.read(rpgPrefsProvider).motion, isTrue);
      await first.read(rpgPrefsProvider.notifier).setSound(false);
      await first.read(rpgPrefsProvider.notifier).setMotion(false);

      final second = open();
      second.read(rpgPrefsProvider);
      await Future<void>.delayed(Duration.zero);
      expect(second.read(rpgPrefsProvider).sound, isFalse);
      expect(second.read(rpgPrefsProvider).motion, isFalse);
    });
  });

  group('sound', () {
    testWidgets('a button sounds like what it does, and is silent with sounds off', (
      tester,
    ) async {
      final played = <RpgSound>[];
      var presses = 0;
      final app = container(played: played);
      Widget buttons() => Scaffold(
        body: Column(
          children: [
            PixelButton(onPressed: () => presses++, child: const Text('Salvar')),
            PixelButton(
              tone: PixelButtonTone.neutral,
              onPressed: () => presses++,
              child: const Text('Outro'),
            ),
            PixelCloseButton(semanticLabel: 'Fechar', onPressed: () => presses++),
            const PixelButton(onPressed: null, child: Text('Parado')),
          ],
        ),
      );
      await show(tester, app, buttons());
      await tester.tap(find.text('Salvar'));
      await tester.tap(find.text('Outro'));
      await tester.tap(find.text('x'));
      await tester.tap(find.text('Parado'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(presses, 3);
      expect(played, [RpgSound.confirm, RpgSound.tap, RpgSound.cancel]);

      played.clear();
      await app.read(rpgPrefsProvider.notifier).setSound(false);
      await tester.tap(find.text('Salvar'));
      await tester.pumpAndSettle();
      expect(presses, 4);
      expect(played, isEmpty);
    });

    testWidgets('a pressed button sinks into its base and comes back', (tester) async {
      final app = container();
      await show(
        tester,
        app,
        Scaffold(
          body: Center(
            child: PixelButton(onPressed: () {}, child: const Text('Salvar')),
          ),
        ),
      );
      final rest = tester.getTopLeft(find.byType(OutlinedButton));
      final outside = tester.getRect(find.byType(PixelButton));
      final gesture = await tester.startGesture(tester.getCenter(find.text('Salvar')));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.byType(OutlinedButton)).dy, rest.dy + PixelButton.travel);
      // The button as a whole does not move or change size: the layout around it is still.
      expect(tester.getRect(find.byType(PixelButton)), outside);
      await gesture.up();
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.byType(OutlinedButton)), rest);
    });
  });

  group('hero screen', () {
    testWidgets('the header opens it, and the class and colours chosen are saved', (
      tester,
    ) async {
      final played = <RpgSound>[];
      final app = container(played: played);
      await tester.runAsync(() => app.read(rpgendaProvider.future));
      await show(tester, app, const Scaffold(body: RpgPlayerHeader()));
      expect(find.byType(RpgHeroSprite), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Personagem'));
      await tester.pumpAndSettle();
      expect(find.byType(RpgHeroScreen), findsOneWidget);
      expect(played, [RpgSound.hop]);
      // Every class is on offer, each drawn alive.
      for (final kind in rpgHeroKinds) {
        expect(find.text(kind.name), findsWidgets, reason: kind.id);
      }
      expect(find.byType(RpgHeroSprite), findsNWidgets(rpgHeroKinds.length + 1));
      final page = find
          .descendant(of: find.byType(RpgHeroScreen), matching: find.byType(Scrollable))
          .first;

      // The warrior wears a helmet: there is a skin to choose, but no hair.
      await tester.tap(find.text('Guerreiro'));
      await tester.pumpAndSettle();
      // The colours are further down the page than a phone shows at once.
      await tester.scrollUntilVisible(find.bySemanticsLabel('Roupa Rosa'), 120, scrollable: page);
      expect(find.bySemanticsLabel(RegExp('^Pele ')), findsNWidgets(rpgHeroSkins.length));
      expect(find.bySemanticsLabel(RegExp('^Cabelo ')), findsNothing);

      await tester.ensureVisible(find.text('Arqueira'));
      await tester.tap(find.text('Arqueira'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.bySemanticsLabel('Roupa Rosa'), 120, scrollable: page);
      expect(find.bySemanticsLabel(RegExp('^Cabelo ')), findsNWidgets(rpgHeroHairs.length));
      expect(find.bySemanticsLabel(RegExp('^Roupa ')), findsNWidgets(rpgHeroColors.length));
      for (final label in ['Pele Retinta', 'Cabelo Azul', 'Roupa Rosa']) {
        await tester.ensureVisible(find.bySemanticsLabel(label));
        await tester.tap(find.bySemanticsLabel(label));
        await tester.pumpAndSettle();
      }
      // Nothing is saved until the user says so.
      expect(app.read(rpgendaProvider).requireValue.hero, const RpgHeroLook());

      await tester.tap(find.text('Salvar'));
      await settleSave(tester);
      expect(find.byType(RpgHeroScreen), findsNothing);
      expect(
        app.read(rpgendaProvider).requireValue.hero,
        RpgHeroLook(
          kind: 'arqueira',
          color: rpgHeroColors.indexWhere((c) => c.name == 'Rosa'),
          skin: rpgHeroSkins.indexWhere((c) => c.name == 'Retinta'),
          hair: rpgHeroHairs.indexWhere((c) => c.name == 'Azul'),
        ),
      );
    });

    testWidgets('cancelling keeps the hero as it was', (tester) async {
      final app = container();
      await tester.runAsync(() => app.read(rpgendaProvider.future));
      await show(tester, app, const RpgHeroScreen());
      await tester.tap(find.text('Mago'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('x'));
      await tester.pumpAndSettle();
      expect(app.read(rpgendaProvider).requireValue.hero, const RpgHeroLook());
    });
  });

  group('motion', () {
    testWidgets('every backdrop animates without error, and stops when switched off', (
      tester,
    ) async {
      final app = container(prefs: const RpgPrefs(sound: false));
      for (final backdrop in RpgBackdrop.values) {
        await show(
          tester,
          app,
          RpgBackground(
            backdrop,
            child: const Scaffold(
              backgroundColor: Colors.transparent,
              body: RpgHeroSprite(RpgHeroLook(), hops: 1),
            ),
          ),
        );
        // Long enough for flames to flicker, the hero to blink and a swarm of bats to leave.
        for (var frame = 0; frame < 40; frame++) {
          await tester.pump(const Duration(milliseconds: 250));
        }
        expect(tester.takeException(), isNull, reason: backdrop.name);
        expect(tester.hasRunningAnimations, isTrue, reason: backdrop.name);
      }

      await app.read(rpgPrefsProvider.notifier).setMotion(false);
      // With nothing left moving, this returns instead of timing out.
      await tester.pumpAndSettle();
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('each class does something of its own now and then', (tester) async {
      final app = container(prefs: const RpgPrefs(sound: false));
      final key = GlobalKey();
      Widget sprite(RpgHeroKind kind) => Scaffold(
        body: Center(
          child: RepaintBoundary(
            key: key,
            child: RpgHeroSprite(RpgHeroLook.of(kind), size: 56),
          ),
        ),
      );
      for (final kind in rpgHeroKinds) {
        await show(tester, app, sprite(kind));
        final seen = <String>{};
        // Ten seconds, a frame of the sprite's clock at a time.
        for (var tick = 0; tick < 100; tick++) {
          await tester.pump(const Duration(milliseconds: 100));
          final bytes = await tester.runAsync(() async {
            final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
            final image = await boundary.toImage();
            final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
            image.dispose();
            return data!.buffer.asUint8List();
          });
          seen.add(base64Encode(bytes!));
        }
        expect(tester.takeException(), isNull, reason: kind.id);
        // Breathing and blinking give four pictures, and three times as many when a part
        // of the portrait glows; any other is a frame of what the class does (the roar
        // of the barbarian has only three different ones).
        final glows = kind.parts.any((part) => part.rows.join().contains('G'));
        expect(
          seen.length,
          greaterThanOrEqualTo((glows ? 12 : 4) + 3),
          reason: '${kind.id}: ${seen.length} pictures',
        );
      }
    });

    testWidgets('the system setting for reduced motion is respected', (tester) async {
      final app = container(prefs: const RpgPrefs(sound: false));
      await show(
        tester,
        app,
        const MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: RpgBackground(
            RpgBackdrop.splash,
            child: Scaffold(
              backgroundColor: Colors.transparent,
              body: RpgHeroSprite(RpgHeroLook()),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('the whole app settles with animations off and runs with them on', (
      tester,
    ) async {
      final app = container(prefs: const RpgPrefs(sound: false, motion: false));
      await tester.runAsync(() => app.read(rpgendaProvider.future));
      await show(tester, app, const RpgendaApp());
      await tester.pumpAndSettle(const Duration(seconds: 2));
      expect(find.byType(RpgPlayerHeader), findsOneWidget);

      await app.read(rpgPrefsProvider.notifier).setMotion(true);
      for (var frame = 0; frame < 20; frame++) {
        await tester.pump(const Duration(milliseconds: 250));
      }
      expect(tester.takeException(), isNull);
      expect(tester.hasRunningAnimations, isTrue);
      await app.read(rpgPrefsProvider.notifier).setMotion(false);
      await tester.pumpAndSettle();
    });
  });
}
