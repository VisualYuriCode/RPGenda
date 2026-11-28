import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wger/core/local_mode.dart';
import 'package:wger/core/network/auth_notifier.dart';
import 'package:wger/features/rpgenda/models.dart';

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
  Future<RpgendaData> load() async {
    final raw = await storage.read(key);
    if (raw == null) {
      return const RpgendaData(exercises: starterExercises);
    }
    // Never replace corrupt user data with an empty state: surface a retryable error.
    return RpgendaData.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<void> save(RpgendaData data) => storage.write(key, jsonEncode(data.toJson()));
}

// A small offline catalogue, not mock workout history or fabricated user progress.
const starterExercises = [
  RpgExercise(id: -1, name: 'Supino reto', group: 'Peito'),
  RpgExercise(id: -2, name: 'Supino inclinado com halteres', group: 'Peito'),
  RpgExercise(id: -3, name: 'Agachamento', group: 'Pernas'),
  RpgExercise(id: -4, name: 'Rosca direta', group: 'Bíceps'),
  RpgExercise(id: -5, name: 'Tríceps testa', group: 'Tríceps'),
  RpgExercise(id: -6, name: 'Remada', group: 'Costas'),
  RpgExercise(id: -7, name: 'Desenvolvimento', group: 'Ombros'),
  RpgExercise(id: -8, name: 'Prancha', group: 'Core'),
];
