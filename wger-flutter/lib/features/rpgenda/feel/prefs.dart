import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wger/features/rpgenda/providers/rpgenda_repository.dart';

const rpgPrefsKey = 'rpgenda.prefs.v1';

/// How the app feels on this device: it belongs to the phone in the hand, not to the
/// account, so it is not synchronised.
class RpgPrefs {
  const RpgPrefs({this.sound = true, this.motion = true});

  /// Sound effects on buttons and events.
  final bool sound;

  /// The animations that never end: the hero breathing, torches, bats.
  final bool motion;

  RpgPrefs copyWith({bool? sound, bool? motion}) =>
      RpgPrefs(sound: sound ?? this.sound, motion: motion ?? this.motion);
}

final rpgPrefsProvider = NotifierProvider<RpgPrefsNotifier, RpgPrefs>(RpgPrefsNotifier.new);

class RpgPrefsNotifier extends Notifier<RpgPrefs> {
  /// With [fixed], nothing is read or saved. Tests use it to switch off sound and the
  /// endless animations, which would keep `pumpAndSettle` from ever settling.
  RpgPrefsNotifier([this.fixed]);
  final RpgPrefs? fixed;

  @override
  RpgPrefs build() {
    if (fixed case final fixed?) {
      return fixed;
    }
    unawaited(_load());
    return const RpgPrefs();
  }

  Future<void> _load() async {
    try {
      final raw = await ref.read(rpgendaStorageProvider).read(rpgPrefsKey);
      if (raw == null || !ref.mounted) {
        return;
      }
      final json = jsonDecode(raw) as Map<String, dynamic>;
      state = RpgPrefs(
        sound: json['sound'] as bool? ?? true,
        motion: json['motion'] as bool? ?? true,
      );
    } on Object {
      // Unreadable preferences are not worth an error screen: the defaults stay.
    }
  }

  Future<void> _save(RpgPrefs prefs) async {
    state = prefs;
    if (fixed != null) {
      return;
    }
    await ref
        .read(rpgendaStorageProvider)
        .write(rpgPrefsKey, jsonEncode({'sound': prefs.sound, 'motion': prefs.motion}));
  }

  Future<void> setSound(bool on) => _save(state.copyWith(sound: on));
  Future<void> setMotion(bool on) => _save(state.copyWith(motion: on));
}
