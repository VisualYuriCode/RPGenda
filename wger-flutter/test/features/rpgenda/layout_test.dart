import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wger/features/rpgenda/repository.dart';
import 'package:wger/features/rpgenda/screens/app.dart';
import 'package:wger/features/rpgenda/theme.dart';

class _MemoryStorage implements RpgendaStorage {
  String? value;
  @override
  Future<String?> read(String key) async => value;
  @override
  Future<void> write(String key, String value) async => this.value = value;
}

void main() {
  Future<void> openApp(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // The real fonts: the test font is far wider and would wrap every label.
    for (final font in ['GrapeSoda', 'Mokgech', 'Inter']) {
      final file = font == 'Mokgech' ? 'Mokgech-Regular' : font;
      await (FontLoader(font)..addFont(rootBundle.load('assets/fonts/rpgenda/$file.ttf'))).load();
    }
    final container = ProviderContainer(
      overrides: [rpgendaStorageProvider.overrideWithValue(_MemoryStorage())],
    );
    addTearDown(container.dispose);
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
    const tabs = ['Mochila: histórico', 'Início', 'Minhas quests', 'Configurações'];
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
    await tester.tap(find.bySemanticsLabel('Nova quest'));
    await tester.pumpAndSettle();

    double height(String label) =>
        tester.getSize(find.widgetWithText(OutlinedButton, label).last).height;
    expect(height('Criar quest'), height('x'));

    await tester.tap(find.text('Adicionar'));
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
