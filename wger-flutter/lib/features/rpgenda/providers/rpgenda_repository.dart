import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wger/core/local_mode.dart';
import 'package:wger/core/network/auth_notifier.dart';
import 'package:wger/features/rpgenda/account/account_api.dart';
import 'package:wger/features/rpgenda/account/account_session.dart';
import 'package:wger/features/rpgenda/models/rpgenda_data.dart';

abstract interface class RpgendaStorage {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> remove(String key);
}

class PreferencesRpgendaStorage implements RpgendaStorage {
  final _preferences = SharedPreferencesAsync();
  @override
  Future<String?> read(String key) => _preferences.getString(key);
  @override
  Future<void> write(String key, String value) => _preferences.setString(key, value);
  @override
  Future<void> remove(String key) => _preferences.remove(key);
}

/// Where the app kept its data before accounts existed, and still does when it is built
/// without them.
const rpgDeviceDataKey = 'rpgenda.local.v1';

/// Set once that data has gone into an account, so the next person to sign up on the same
/// device does not receive a copy of it.
const rpgDeviceDataClaimedKey = '$rpgDeviceDataKey.claimed';

final rpgendaStorageProvider = Provider<RpgendaStorage>((ref) => PreferencesRpgendaStorage());
final rpgendaRepositoryProvider = Provider<RpgendaRepository>((ref) {
  // Local development data never leaks into another server/user session.
  var key = rpgDeviceDataKey;
  if (!localMode) {
    final auth = ref.watch(authProvider).value;
    final identity = '${auth?.serverUrl}|${auth?.credential?.userId}';
    key = 'rpgenda.server.${base64Url.encode(utf8.encode(identity))}.v1';
  } else if (ref.watch(rpgAccountsEnabledProvider)) {
    // Each account has its own copy on the device, so two people sharing a phone or a
    // browser never see each other's quests.
    final account = ref.watch(rpgAccountProvider).value;
    if (account == null) {
      throw StateError('Entre na sua conta para ver seus treinos.');
    }
    key = account.dataKey;
  }
  return RpgendaRepository(ref.read(rpgendaStorageProvider), key);
});

class RpgendaRepository {
  RpgendaRepository(this.storage, this.key);
  final RpgendaStorage storage;
  final String key;

  /// What was saved under [key], or null when nothing ever was.
  Future<RpgendaData?> read() async {
    final raw = await storage.read(key);
    return raw == null ? null : RpgendaData.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<RpgendaData> load({bool includeCatalogue = false}) async {
    final saved = await read() ?? const RpgendaData();
    return includeCatalogue ? withCatalogue(saved) : saved;
  }

  /// Puts the built-in catalogue in front of the exercises the user created. Of those, only
  /// the ones a quest or a workout still uses are kept.
  Future<RpgendaData> withCatalogue(RpgendaData saved) async {
    final asset = await rootBundle.loadString('assets/rpgenda/exercises-ptbr.json');
    final referenced = {
      for (final quest in saved.quests)
        for (final exercise in quest.exercises) exercise.exerciseId,
      if (saved.active case final workout?)
        for (final exercise in workout.quest.exercises) exercise.exerciseId,
      for (final workout in saved.history)
        for (final exercise in workout.quest.exercises) exercise.exerciseId,
    };
    return saved.copyWith(
      exercises: [
        for (final row in jsonDecode(asset) as List<dynamic>)
          RpgExercise.fromJson(row as Map<String, dynamic>),
        for (final exercise in saved.exercises)
          if (referenced.contains(exercise.id)) exercise,
      ],
    );
  }

  Future<void> save(RpgendaData data) => storage.write(key, jsonEncode(data.toJson()));
}
