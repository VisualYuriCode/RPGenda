import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wger/core/local_mode.dart';
import 'package:wger/core/network/auth_notifier.dart';
import 'package:wger/features/rpgenda/models/rpgenda_data.dart';

abstract interface class RpgendaStorage {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
}

class PreferencesRpgendaStorage implements RpgendaStorage {
  final _preferences = SharedPreferencesAsync();
  @override
  Future<String?> read(String key) => _preferences.getString(key);
  @override
  Future<void> write(String key, String value) => _preferences.setString(key, value);
}

final rpgendaStorageProvider = Provider<RpgendaStorage>((ref) => PreferencesRpgendaStorage());
final rpgendaRepositoryProvider = Provider<RpgendaRepository>((ref) {
  // Local development data never leaks into another server/user session.
  var key = 'rpgenda.local.v1';
  if (!localMode) {
    final auth = ref.watch(authProvider).value;
    final identity = '${auth?.serverUrl}|${auth?.credential?.userId}';
    key = 'rpgenda.server.${base64Url.encode(utf8.encode(identity))}.v1';
  }
  return RpgendaRepository(ref.read(rpgendaStorageProvider), key);
});

class RpgendaRepository {
  RpgendaRepository(this.storage, this.key);
  final RpgendaStorage storage;
  final String key;
  Future<RpgendaData> load({bool includeCatalogue = false}) async {
    final raw = await storage.read(key);
    final saved = raw == null
        ? const RpgendaData()
        : RpgendaData.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    if (!includeCatalogue) {
      return saved;
    }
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
