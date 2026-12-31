import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wger/features/rpgenda/account/account_api.dart';
import 'package:wger/features/rpgenda/providers/rpgenda_repository.dart';

/// The account signed in on this device.
class RpgAccount {
  const RpgAccount({required this.token, required this.userId, required this.username});
  final String token;
  final int userId;
  final String username;

  /// The copy of this account's data on the device.
  String get dataKey => 'rpgenda.account.$userId.v1';

  /// Which of that data the server has not received yet.
  String get syncKey => 'rpgenda.account.$userId.sync';

  Map<String, dynamic> toJson() => {'token': token, 'userId': userId, 'username': username};
  factory RpgAccount.fromJson(Map<String, dynamic> j) => RpgAccount(
    token: j['token'] as String,
    userId: j['userId'] as int,
    username: j['username'] as String,
  );
}

const rpgSessionKey = 'rpgenda.account.session';

/// Null while nobody is signed in, and always null when the app is built without accounts.
final rpgAccountProvider = AsyncNotifierProvider<RpgAccountNotifier, RpgAccount?>(
  RpgAccountNotifier.new,
);

class RpgAccountNotifier extends AsyncNotifier<RpgAccount?> {
  /// True after the server refused the saved session, so the login screen can say why the
  /// user is back there.
  bool expired = false;

  @override
  Future<RpgAccount?> build() async {
    if (!ref.watch(rpgAccountsEnabledProvider)) {
      return null;
    }
    final raw = await ref.read(rpgendaStorageProvider).read(rpgSessionKey);
    if (raw == null) {
      return null;
    }
    try {
      return RpgAccount.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } on Object {
      return null;
    }
  }

  Future<void> login(String username, String password) =>
      _enter(ref.read(rpgAccountApiProvider).login(username, password));

  Future<void> register(String username, String password) =>
      _enter(ref.read(rpgAccountApiProvider).register(username, password));

  Future<void> _enter(Future<RpgLogin> request) async {
    final login = await request;
    final account = RpgAccount(token: login.token, userId: login.userId, username: login.username);
    await ref.read(rpgendaStorageProvider).write(rpgSessionKey, jsonEncode(account.toJson()));
    expired = false;
    state = AsyncData(account);
  }

  /// Ends the session on this device and, when the network allows, on the server. What
  /// the account saved on the device is the caller's to keep or remove.
  Future<void> logout() async {
    final account = state.value;
    await _forget();
    if (account != null) {
      unawaited(
        ref.read(rpgAccountApiProvider).logout(account.token).then((_) {}, onError: (Object _) {}),
      );
    }
  }

  /// The server no longer accepts the saved session (expired, or the password was reset).
  /// The data on the device stays, with whatever was still to be sent, for the next login.
  Future<void> expire() async {
    expired = true;
    await _forget();
  }

  Future<void> _forget() async {
    await ref.read(rpgendaStorageProvider).remove(rpgSessionKey);
    state = const AsyncData(null);
  }
}
