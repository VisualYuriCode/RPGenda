import 'package:material_ui/material_ui.dart';

// Values from the RPGENDA semantic tokens and the Telas front-end page.
const rpgendaBackground = Color(0xFF171717);
const rpgendaSurface = Color(0xFF28251C);
const rpgendaSurfaceBorder = Color(0xFF453F30);
const rpgendaOrange = Color(0xFFF54400);
const rpgendaBlue = Color(0xFF3A63E1);
const rpgendaText = Color(0xFFE2E8F0);

ThemeData rpgendaTheme(ThemeData base) {
  final text = base.textTheme.apply(fontFamily: 'Inter', bodyColor: rpgendaText);
  return base.copyWith(
    brightness: Brightness.dark,
    scaffoldBackgroundColor: rpgendaBackground,
    iconTheme: const IconThemeData(color: rpgendaText),
    colorScheme: const ColorScheme.dark(
      primary: rpgendaBlue,
      secondary: rpgendaOrange,
      surface: rpgendaSurface,
      onSurface: rpgendaText,
    ),
    textTheme: text.copyWith(
      headlineSmall: const TextStyle(
        fontFamily: 'GrapeSoda',
        fontSize: 40,
        fontWeight: FontWeight.bold,
        color: Colors.white,
      ),
    ),
  );
}
