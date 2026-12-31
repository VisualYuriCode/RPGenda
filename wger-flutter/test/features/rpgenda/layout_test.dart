import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wger/features/rpgenda/account/account_api.dart';
import 'package:wger/features/rpgenda/providers/rpgenda_controller.dart';
import 'package:wger/features/rpgenda/providers/rpgenda_repository.dart';
import 'package:wger/features/rpgenda/rpgenda_app.dart';
import 'package:wger/features/rpgenda/theme.dart';
import 'package:wger/features/rpgenda/widgets/pixel_button.dart';

import 'quiet.dart';

class _MemoryStorage implements RpgendaStorage {
  String? value;
  @override
  Future<String?> read(String key) async => value;
  @override
  Future<void> write(String key, String value) async => this.value = value;
  @override
  Future<void> remove(String key) async => value = null;
}

void main() {
  Future<void> openApp(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // The real fonts: the test font is far wider and would wrap every label.
    for (final font in ['GrapeSoda', 'Mokgech', 'Inter', 'PixelifySans']) {
      final file = font == 'Mokgech' ? 'Mokgech-Regular' : font;
      await (FontLoader(font)..addFont(rootBundle.load('assets/fonts/rpgenda/$file.ttf'))).load();
    }
    final container = ProviderContainer(
      // The screens are measured without accounts, straight into the app.
      overrides: [
        rpgendaStorageProvider.overrideWithValue(_MemoryStorage()),
        rpgApiUrlProvider.overrideWithValue(''),
        quietPrefs,
      ],
    );
    addTearDown(container.dispose);
    // The exercise catalogue is a large asset, decoded off the test's fake clock.
    await tester.runAsync(() => container.read(rpgendaProvider.future));
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(theme: rpgendaTheme(ThemeData.dark()), home: const RpgendaApp()),
      ),
    );
    await tester.pumpAndSettle(const Duration(seconds: 2));
  }

  testWidgets('the wide slot of the bottom bar follows the selected tab', (tester) async {
    await openApp(tester, const Size(402, 900));
    const tabs = ['Mochila', 'Início', 'Minhas quests', 'Configurações'];
    double width(String tab) => tester.getSize(find.byTooltip(tab)).width;

    void expectWide(String selected) {
      for (final other in tabs.where((tab) => tab != selected)) {
        expect(width(selected), greaterThan(width(other)), reason: '$selected vs $other');
      }
    }

    expectWide('Início');
    for (final tab in tabs) {
      await tester.tap(find.byTooltip(tab));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expectWide(tab);
    }
  });

  testWidgets('confirm and cancel share one height, also on a narrow phone', (tester) async {
    await openApp(tester, const Size(402, 900));
    await tester.tap(find.text('Criar minha quest'));
    await tester.pumpAndSettle();

    double height(String label) =>
        tester.getSize(find.widgetWithText(OutlinedButton, label).last).height;
    expect(height('Criar quest'), height('x'));

    // The measures of the footer in the Figma frames, which are 402 wide: a 259 px confirm
    // button with a 44 px face, the 56 px "x" at the far end, and a 43.42 px glyph in it.
    final confirm = tester.getRect(find.widgetWithText(OutlinedButton, 'Criar quest').last);
    final close = tester.getRect(find.widgetWithText(OutlinedButton, 'x').last);
    expect(confirm.size, const Size(259, 44));
    expect(close.size, const Size(56, 44));
    expect(confirm.left, 24);
    expect(close.right, 402 - 24);
    expect(tester.widget<Text>(find.text('x')).style!.fontSize, 43.42);
    expect(tester.getSize(find.byType(PixelCloseButton)).height, 56);

    await tester.tap(find.text('+ Adicionar'));
    await tester.pumpAndSettle();
    expect(height('Adicionar selecionados'), height('x'));

    // Here the label no longer fits at full size and used to wrap onto a second line.
    tester.view.physicalSize = const Size(320, 568);
    await tester.pumpAndSettle();
    expect(height('Adicionar selecionados'), height('x'));
    expect(tester.takeException(), isNull);
  });

  test('checkboxes use the square RPGenda style', () {
    final theme = rpgendaTheme(ThemeData.dark()).checkboxTheme;
    expect(theme.shape, const RoundedRectangleBorder());
    expect(theme.fillColor!.resolve({WidgetState.selected}), rpgendaOrange);
    expect(theme.fillColor!.resolve({}), rpgendaBackground);
  });
}
