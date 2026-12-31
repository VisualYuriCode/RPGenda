import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wger/features/routines/models/day.dart';
import 'package:wger/features/rpgenda/account/account_api.dart';
import 'package:wger/features/rpgenda/account/account_session.dart';
import 'package:wger/features/rpgenda/account/account_sync.dart';
import 'package:wger/features/rpgenda/models/rpgenda_data.dart';
import 'package:wger/features/rpgenda/providers/rpgenda_controller.dart';
import 'package:wger/features/rpgenda/providers/rpgenda_repository.dart';
import 'package:wger/features/rpgenda/rpgenda_app.dart';
import 'package:wger/features/rpgenda/theme.dart';
import 'package:wger/features/rpgenda/widgets/pixel_button.dart';

import 'quiet.dart';

/// The accounts API (rpgenda-api/app.py) in memory, with the same routes and answers.
class FakeServer {
  final users = <String, ({int id, String username, String password})>{};
  final tokens = <String, int>{};
  final records = <int, Map<String, String>>{};
  final revs = <int, int>{};
  final requests = <http.Request>[];
  bool offline = false;
  int _lastId = 0;

  late final http.Client client = MockClient(_handle);

  Map<String, String> of(String username) => records[users[username.toLowerCase()]!.id]!;

  http.Response _json(Object body, [int status = 200]) => http.Response.bytes(
    utf8.encode(jsonEncode(body)),
    status,
    headers: {'content-type': 'application/json'},
  );

  http.Response _login(({int id, String username, String password}) user, int status) {
    final token = 'token-${tokens.length + 1}';
    tokens[token] = user.id;
    return _json({
      'token': token,
      'user': {'id': user.id, 'username': user.username},
    }, status);
  }

  Future<http.Response> _handle(http.Request request) async {
    if (offline) {
      throw http.ClientException('offline');
    }
    requests.add(request);
    final body = request.body.isEmpty
        ? const <String, dynamic>{}
        : jsonDecode(request.body) as Map<String, dynamic>;
    switch ((request.method, request.url.path)) {
      case ('POST', '/api/auth/register'):
        final name = body['username'] as String;
        if (users.containsKey(name.toLowerCase())) {
          return _json({'error': 'usuario_existe', 'message': 'Este usuário já existe.'}, 409);
        }
        final user = (id: ++_lastId, username: name, password: body['password'] as String);
        users[name.toLowerCase()] = user;
        records[user.id] = {};
        revs[user.id] = 0;
        return _login(user, 201);
      case ('POST', '/api/auth/login'):
        final user = users[(body['username'] as String).toLowerCase()];
        if (user == null || user.password != body['password']) {
          return _json({'error': 'credenciais', 'message': 'Usuário ou senha incorretos.'}, 401);
        }
        return _login(user, 200);
    }
    final id = tokens[request.headers['Authorization']?.replaceFirst('Bearer ', '')];
    if (id == null) {
      return _json({'error': 'sessao_invalida', 'message': 'Entre na sua conta de novo.'}, 401);
    }
    switch ((request.method, request.url.path)) {
      case ('POST', '/api/auth/logout'):
        tokens.removeWhere((token, _) => 'Bearer $token' == request.headers['Authorization']);
        return http.Response('', 204);
      case ('GET', '/api/data'):
        final known = request.url.queryParameters['if_rev'];
        return _json({
          'rev': revs[id],
          'records': known == '${revs[id]}' ? null : records[id],
        });
      case ('POST', '/api/data'):
        if (body['base_rev'] != revs[id]) {
          return _json({'error': 'conflito', 'message': 'Dados mudaram.', 'rev': revs[id]}, 409);
        }
        final set = (body['set'] as Map<String, dynamic>).cast<String, String>();
        final delete = (body['delete'] as List).cast<String>();
        delete.forEach(records[id]!.remove);
        records[id]!.addAll(set);
        if (set.isNotEmpty || delete.isNotEmpty) {
          revs[id] = revs[id]! + 1;
        }
        return _json({'rev': revs[id]});
    }
    return _json({'error': 'http', 'message': 'Requisição inválida.'}, 404);
  }
}

class DeviceStorage implements RpgendaStorage {
  final values = <String, String>{};
  @override
  Future<String?> read(String key) async => values[key];
  @override
  Future<void> write(String key, String value) async => values[key] = value;
  @override
  Future<void> remove(String key) async => values.remove(key);
}

/// One phone or browser: its own storage, talking to [server]. [open] again is the app
/// being closed and reopened.
class Device {
  Device(this.server);
  final FakeServer server;
  final storage = DeviceStorage();
  late ProviderContainer container;

  void open() {
    container = ProviderContainer(
      // Riverpod's automatic retry would hide the failures these tests look at.
      retry: (_, _) => null,
      overrides: [
        rpgendaStorageProvider.overrideWithValue(storage),
        rpgApiUrlProvider.overrideWithValue('https://rpgenda.test/api'),
        rpgHttpClientProvider.overrideWithValue(server.client),
        quietPrefs,
      ],
    );
    addTearDown(container.dispose);
  }

  RpgAccountNotifier get accounts => container.read(rpgAccountProvider.notifier);
  RpgendaController get app => container.read(rpgendaProvider.notifier);
  Future<RpgendaData> data() => container.read(rpgendaProvider.future);
  Future<RpgAccount?> account() => container.read(rpgAccountProvider.future);

  Future<void> quest(String name) =>
      app.saveQuest(name: name, exercises: [const RpgPrescription(exerciseId: 100044)]);

  /// Other devices may have written: read the server, then send what is owed.
  Future<bool> catchUp() {
    app.refresh();
    return app.flush();
  }

  Future<List<String>> questNames() async => [
    for (final quest in (await data()).quests) quest.name,
  ];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<Device> signedUp(FakeServer server, [String name = 'Gab']) async {
    final device = Device(server)..open();
    await device.account();
    await device.accounts.register(name, 'senha-secreta');
    await device.data();
    return device;
  }

  Future<Device> signedIn(FakeServer server, [String name = 'Gab']) async {
    final device = Device(server)..open();
    await device.account();
    await device.accounts.login(name, 'senha-secreta');
    await device.data();
    return device;
  }

  test('records hold the whole account and rebuild it in order', () {
    RpgQuest quest(int id, String name, int order) => RpgQuest(
      day: Day(id: id, routineId: -1, name: name, order: order),
      exercises: const [RpgPrescription(exerciseId: 100044, sets: 2, reps: 12, weight: 22.5)],
    );
    RpgWorkout workout(RpgQuest quest, DateTime started, {bool ended = true}) => RpgWorkout(
      quest: quest,
      started: started,
      ended: ended ? started.add(const Duration(hours: 1)) : null,
      sets: const [RpgSet(exerciseId: 100044, reps: 12, weight: 22.5, done: true)],
    );
    final a = quest(-7, 'Treino A', 1), b = quest(-3, 'Treino B', 2);
    final data = RpgendaData(
      exercises: const [RpgExercise(id: -2, name: 'Remada do Gab', group: 'Costas', custom: true)],
      quests: [a, b],
      history: [workout(a, DateTime(2026, 12, 1, 7)), workout(b, DateTime(2026, 12, 2, 7))],
      active: workout(a, DateTime(2026, 12, 3, 7), ended: false),
      selectedQuestId: -3,
      agendaEnabled: true,
      restWeekdays: const {6, 7},
    );
    final records = rpgRecords(data);
    expect(
      records.keys,
      unorderedEquals([
        'meta',
        'active',
        'exercise:-2',
        'quest:-7',
        'quest:-3',
        'workout:2026-12-01T07:00:00.000',
        'workout:2026-12-02T07:00:00.000',
      ]),
    );
    // Whatever order the server returns them in.
    final shuffled = Map.fromEntries(records.entries.toList().reversed);
    expect(jsonEncode(rpgDataFromRecords(shuffled).toJson()), jsonEncode(data.toJson()));
  });

  test('an installed app asks for an account without any build setting', () {
    // No override: this is what an APK built with a plain `flutter build apk` gets.
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(container.read(rpgApiUrlProvider), rpgPublishedApiUrl);
    expect(container.read(rpgAccountsEnabledProvider), isTrue);
    expect(Uri.parse(rpgPublishedApiUrl).scheme, 'https');
  });

  test('a new account starts empty and nothing loads before someone signs in', () async {
    final server = FakeServer();
    final device = Device(server)..open();
    expect(await device.account(), isNull);
    expect((await device.data()).quests, isEmpty);
    expect(server.requests, isEmpty);

    await device.accounts.register('Gab', 'senha-secreta');
    expect((await device.account())!.username, 'Gab');
    expect((await device.data()).quests, isEmpty);
    // The catalogue is there to build the first quest with.
    expect((await device.data()).exercise(100044), isNotNull);
  });

  test('what one device saves is there when the account signs in on another', () async {
    final server = FakeServer();
    final phone = await signedUp(server);
    await phone.quest('Treino A');
    await phone.app.startQuest((await phone.data()).quests.single.id);
    await phone.app.editSet(0, done: true, weight: 40);
    expect(await phone.app.flush(), isTrue);
    expect(phone.container.read(rpgSyncStatusProvider), RpgSyncStatus.synced);

    final browser = await signedIn(server);
    final seen = await browser.data();
    expect(seen.quests.single.name, 'Treino A');
    expect(seen.active!.sets.first.weight, 40);
    expect(seen.exercise(100044), isNotNull);

    // And it stays after the app is closed and reopened, without asking to log in again.
    browser.open();
    expect((await browser.account())!.username, 'Gab');
    expect(await browser.questNames(), ['Treino A']);
  });

  test('accounts on the same device do not see each other', () async {
    final server = FakeServer();
    final device = await signedUp(server, 'Gab');
    await device.quest('Treino do Gab');
    expect(await device.app.flush(), isTrue);
    await device.app.signOut();
    expect(await device.account(), isNull);
    // Everything reached the server, so nothing of the account stays on the device.
    expect(device.storage.values.keys.where((key) => key.startsWith('rpgenda.account.')), isEmpty);

    await device.accounts.register('Yuri', 'senha-secreta');
    expect(await device.questNames(), isEmpty);
    await device.quest('Treino do Yuri');
    expect(await device.app.flush(), isTrue);
    await device.app.signOut();

    await device.accounts.login('gab', 'senha-secreta');
    expect(await device.questNames(), ['Treino do Gab']);
    expect(server.of('Yuri').keys.where((key) => key.startsWith('quest:')), hasLength(1));
  });

  test('wrong password and taken name are refused with the server message', () async {
    final server = FakeServer();
    final device = await signedUp(server);
    await device.app.signOut();
    await expectLater(
      device.accounts.login('Gab', 'outra-senha'),
      throwsA(
        isA<RpgApiException>().having((e) => e.message, 'message', 'Usuário ou senha incorretos.'),
      ),
    );
    await expectLater(
      device.accounts.register('gab', 'senha-secreta'),
      throwsA(isA<RpgApiException>().having((e) => e.code, 'code', 'usuario_existe')),
    );
    expect(await device.account(), isNull);
    server.offline = true;
    await expectLater(
      device.accounts.login('Gab', 'senha-secreta'),
      throwsA(isA<RpgOfflineException>()),
    );
  });

  test('changes made offline are kept and sent once the network is back', () async {
    final server = FakeServer();
    final device = await signedUp(server);
    await device.quest('Treino A');
    expect(await device.app.flush(), isTrue);

    server.offline = true;
    await device.quest('Treino B');
    expect(await device.app.flush(), isFalse);
    expect(device.container.read(rpgSyncStatusProvider), RpgSyncStatus.offline);
    expect(await device.questNames(), ['Treino A', 'Treino B']);

    // Closed and reopened while still offline: the app opens with what is on the device.
    device.open();
    expect(await device.questNames(), ['Treino A', 'Treino B']);
    expect(server.of('Gab').keys.where((key) => key.startsWith('quest:')), hasLength(1));

    server.offline = false;
    expect(await device.catchUp(), isTrue);
    expect(server.of('Gab').keys.where((key) => key.startsWith('quest:')), hasLength(2));
  });

  test('signing out with unsent changes keeps them for the next login', () async {
    final server = FakeServer();
    final device = await signedUp(server);
    server.offline = true;
    await device.quest('Treino A');
    expect(await device.app.flush(), isFalse);
    await device.app.signOut();
    expect(await device.account(), isNull);

    server.offline = false;
    await device.accounts.login('Gab', 'senha-secreta');
    expect(await device.questNames(), ['Treino A']);
    expect(await device.catchUp(), isTrue);
    expect(server.of('Gab').keys, contains(startsWith('quest:')));
  });

  test('two devices of one account keep what each of them changed', () async {
    final server = FakeServer();
    final phone = await signedUp(server);
    await phone.quest('Treino A');
    expect(await phone.app.flush(), isTrue);
    final browser = await signedIn(server);

    // Both add a quest without having seen the other's.
    await phone.quest('Treino B');
    expect(await phone.app.flush(), isTrue);
    await browser.quest('Treino C');
    expect(await browser.app.flush(), isTrue);

    expect(await browser.questNames(), unorderedEquals(['Treino A', 'Treino B', 'Treino C']));
    expect(await phone.catchUp(), isTrue);
    expect(await phone.questNames(), unorderedEquals(['Treino A', 'Treino B', 'Treino C']));
    expect(server.of('Gab').keys.where((key) => key.startsWith('quest:')), hasLength(3));

    // A workout finished on the phone leaves "in progress" on the browser too.
    final id = (await phone.data()).quests.first.id;
    await phone.app.startQuest(id);
    await phone.app.editSet(0, done: true);
    expect(await phone.app.flush(), isTrue);
    expect(await browser.catchUp(), isTrue);
    expect((await browser.data()).active, isNotNull);
    await phone.app.finishQuest(allowIncomplete: true);
    expect(await phone.app.flush(), isTrue);
    expect(await browser.catchUp(), isTrue);
    expect((await browser.data()).active, isNull);
    expect((await browser.data()).history, hasLength(1));
  });

  test('quests kept on the device before accounts go into the first account created', () async {
    final server = FakeServer();
    // The app as it was: no accounts, everything under the device key.
    final before = ProviderContainer(
      overrides: [
        rpgendaStorageProvider.overrideWithValue(DeviceStorage()),
        rpgApiUrlProvider.overrideWithValue(''),
      ],
    );
    addTearDown(before.dispose);
    await before.read(rpgendaProvider.future);
    await before
        .read(rpgendaProvider.notifier)
        .saveQuest(name: 'Treino antigo', exercises: [const RpgPrescription(exerciseId: 100044)]);
    final saved = (before.read(rpgendaStorageProvider) as DeviceStorage).values[rpgDeviceDataKey]!;

    final device = Device(server)..open();
    device.storage.values[rpgDeviceDataKey] = saved;
    await device.account();
    await device.accounts.register('Gab', 'senha-secreta');
    expect(await device.questNames(), ['Treino antigo']);
    expect(await device.app.flush(), isTrue);
    expect(await (await signedIn(server)).questNames(), ['Treino antigo']);

    // The next person to create an account on the same device starts empty.
    await device.app.signOut();
    await device.accounts.register('Yuri', 'senha-secreta');
    expect(await device.questNames(), isEmpty);
    // And the old copy is still on the device, untouched.
    expect(device.storage.values[rpgDeviceDataKey], saved);
  });

  test('a long history is uploaded in requests the site proxy accepts', () async {
    final server = FakeServer();
    final quest = RpgQuest(
      day: Day(id: -1, routineId: -1, name: 'Treino longo', order: 1),
      exercises: [for (var i = 0; i < 8; i++) RpgPrescription(exerciseId: 100001 + i, sets: 4)],
    );
    final data = RpgendaData(
      quests: [quest],
      history: [
        for (var day = 0; day < 90; day++)
          RpgWorkout(
            quest: quest,
            started: DateTime(2026, 1, 1, 7).add(Duration(days: day)),
            ended: DateTime(2026, 1, 1, 8).add(Duration(days: day)),
            sets: [
              for (final p in quest.exercises)
                for (var i = 0; i < p.sets; i++)
                  RpgSet(exerciseId: p.exerciseId, reps: 10, weight: 42.5, done: true),
            ],
          ),
      ],
    );
    final device = Device(server)..open();
    device.storage.values[rpgDeviceDataKey] = jsonEncode(data.toJson());
    await device.account();
    await device.accounts.register('Gab', 'senha-secreta');
    await device.data();
    expect(await device.app.flush(), isTrue);

    final uploads = server.requests.where((r) => r.method == 'POST' && r.url.path == '/api/data');
    expect(uploads.length, greaterThan(1));
    for (final upload in uploads) {
      expect(upload.bodyBytes.length, lessThan(16 * 1024));
    }
    final other = await signedIn(server);
    expect(jsonEncode((await other.data()).toJson()), jsonEncode(data.toJson()));
  });

  test('a session the server no longer accepts sends the user back to the login', () async {
    final server = FakeServer();
    final device = await signedUp(server);
    await device.quest('Treino A');
    expect(await device.app.flush(), isTrue);
    server.offline = true;
    await device.quest('Treino B');
    await device.app.flush();
    server.offline = false;

    server.tokens.clear();
    expect(await device.catchUp(), isFalse);
    await pumpEventQueue();
    expect(await device.account(), isNull);
    expect(device.accounts.expired, isTrue);

    // What had not been sent is still on the device and goes up after the new login.
    await device.accounts.login('Gab', 'senha-secreta');
    expect(device.accounts.expired, isFalse);
    expect(await device.questNames(), ['Treino A', 'Treino B']);
    expect(await device.catchUp(), isTrue);
    expect(server.of('Gab').keys.where((key) => key.startsWith('quest:')), hasLength(2));
  });

  test('a server that lost its data is filled again from the device', () async {
    final server = FakeServer();
    final device = await signedUp(server);
    await device.quest('Treino A');
    await device.quest('Treino B');
    expect(await device.app.flush(), isTrue);

    final id = server.users['gab']!.id;
    server.records[id] = {};
    server.revs[id] = 0;
    expect(await device.catchUp(), isTrue);
    expect(await device.questNames(), ['Treino A', 'Treino B']);
    expect(server.of('Gab').keys.where((key) => key.startsWith('quest:')), hasLength(2));
  });

  test('the first time on a device waits for the server instead of showing nothing', () async {
    final server = FakeServer();
    final phone = await signedUp(server);
    await phone.quest('Treino A');
    expect(await phone.app.flush(), isTrue);

    final browser = Device(server)..open();
    await browser.account();
    await browser.accounts.login('Gab', 'senha-secreta');
    server.offline = true;
    await expectLater(browser.data(), throwsA(isA<RpgOfflineException>()));
    server.offline = false;
    browser.container.invalidate(rpgendaProvider);
    expect(await browser.questNames(), ['Treino A']);
  });

  group('opening screen', () {
    Future<Device> openApp(WidgetTester tester, FakeServer server, Size size) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      // The real fonts: the test font is far wider and would wrap every label.
      for (final font in ['GrapeSoda', 'Mokgech', 'Inter', 'PixelifySans']) {
        final file = font == 'Mokgech' ? 'Mokgech-Regular' : font;
        await (FontLoader(font)..addFont(rootBundle.load('assets/fonts/rpgenda/$file.ttf'))).load();
      }
      final device = Device(server)..open();
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: device.container,
          child: MaterialApp(theme: rpgendaTheme(ThemeData.dark()), home: const RpgendaApp()),
        ),
      );
      await tester.pumpAndSettle(const Duration(seconds: 2));
      return device;
    }

    /// Signing in reads the account from the server and then the exercise catalogue before
    /// the home appears. The requests need the test's fake clock to move; the catalogue is
    /// a large asset that only arrives in real time.
    Future<void> settleSignedIn(WidgetTester tester) async {
      for (var i = 0; i < 100 && find.byTooltip('Início').evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
      }
      await tester.pumpAndSettle();
    }

    Finder field(String placeholder) => find.widgetWithText(TextField, placeholder);
    Finder button(String label) => find.widgetWithText(PixelButton, label);

    testWidgets('creating an account opens the app, and signing out returns here', (tester) async {
      final server = FakeServer();
      final device = await openApp(tester, server, const Size(402, 900));
      expect(button('Entrar'), findsOneWidget);
      expect(find.byTooltip('Início'), findsNothing);

      await tester.tap(button('Criar conta nova'));
      await tester.pumpAndSettle();
      await tester.enterText(field('Usuário'), 'Gab');
      await tester.enterText(field('Senha'), 'senha-secreta');
      await tester.enterText(field('Repita a senha'), 'senha-secret');
      await tester.tap(button('Criar conta'));
      await tester.pumpAndSettle();
      expect(find.text('As senhas não são iguais.'), findsOneWidget);
      expect(server.users, isEmpty);

      await tester.enterText(field('Repita a senha'), 'senha-secreta');
      await tester.tap(button('Criar conta'));
      await settleSignedIn(tester);
      expect(server.users.keys, ['gab']);
      expect(find.byTooltip('Início'), findsOneWidget);
      // The player header carries the account name.
      expect(find.text('Gab'), findsOneWidget);

      await tester.tap(find.byTooltip('Configurações'));
      await tester.pumpAndSettle();
      expect(find.text('Treinos salvos na sua conta.'), findsOneWidget);
      await tester.tap(button('Sair da conta'));
      await tester.pumpAndSettle();
      expect(button('Entrar'), findsOneWidget);
      expect(server.tokens, isEmpty);

      await tester.pumpWidget(const SizedBox());
      device.container.dispose();
    });

    testWidgets('signing in on a small phone shows the server refusal, then the quests', (
      tester,
    ) async {
      final server = FakeServer();
      final other = await tester.runAsync(() async {
        final device = await signedUp(server);
        await device.quest('Treino A');
        await device.app.flush();
        return device;
      });
      final device = await openApp(tester, server, const Size(320, 568));
      expect(tester.takeException(), isNull);

      await tester.enterText(field('Usuário'), 'Gab');
      await tester.enterText(field('Senha'), 'senha-errada');
      await tester.tap(button('Entrar'));
      await tester.pumpAndSettle();
      expect(find.text('Usuário ou senha incorretos.'), findsOneWidget);

      await tester.enterText(field('Senha'), 'senha-secreta');
      await tester.ensureVisible(button('Entrar'));
      await tester.tap(button('Entrar'));
      await settleSignedIn(tester);
      expect(find.byTooltip('Início'), findsOneWidget);
      await tester.tap(find.byTooltip('Minhas quests'));
      await tester.pumpAndSettle();
      // On the card and in the quest selected for today.
      expect(find.text('Treino A'), findsWidgets);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox());
      device.container.dispose();
      other!.container.dispose();
    });
  });
}
