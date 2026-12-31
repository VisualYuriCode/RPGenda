import 'package:wger/features/rpgenda/feel/prefs.dart';

/// The app without sound and without the animations that never end (the hero breathing,
/// the torches, the bats), so that `pumpAndSettle` settles. Add it to the overrides of a
/// test that puts RPGenda screens on screen.
final quietPrefs = rpgPrefsProvider.overrideWith(
  () => RpgPrefsNotifier(const RpgPrefs(sound: false, motion: false)),
);
