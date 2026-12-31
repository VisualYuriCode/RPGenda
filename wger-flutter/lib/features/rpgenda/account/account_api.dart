import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:wger/core/local_mode.dart';

/// The published accounts API. An installed app (APK, iOS, desktop) has no site of its own
/// to reach the API through, so it is built knowing this address.
const rpgPublishedApiUrl = 'https://rpgenda.177.7.39.108.sslip.io/api';

/// Address of the RPGenda accounts API (`rpgenda-api`). Empty keeps the app as it was
/// before accounts: no login, everything on the device only.
///
/// `--dart-define=RPGENDA_API=<address>` sets it at build time, and then it wins. The site
/// is built with `/api`, relative, because it shares an origin with the API. Without the
/// define, an installed app uses [rpgPublishedApiUrl], so every APK asks for an account no
/// matter who builds it, and a web build has no accounts.
final rpgApiUrlProvider = Provider<String>((ref) {
  const fromBuild = String.fromEnvironment('RPGENDA_API');
  if (fromBuild.isNotEmpty) {
    return fromBuild;
  }
  return kIsWeb ? '' : rpgPublishedApiUrl;
});

/// Accounts belong to the local-first app. In the Wger connected mode the Wger login owns
/// the identity.
final rpgAccountsEnabledProvider = Provider<bool>(
  (ref) => localMode && ref.watch(rpgApiUrlProvider).isNotEmpty,
);

final rpgHttpClientProvider = Provider<http.Client>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});

final rpgAccountApiProvider = Provider<RpgAccountApi>(
  (ref) => RpgAccountApi(ref.watch(rpgHttpClientProvider), ref.watch(rpgApiUrlProvider)),
);

/// The server answered and refused: wrong password, name taken, expired session.
/// [message] comes from the server in Portuguese and is shown as is.
class RpgApiException implements Exception {
  const RpgApiException(this.status, this.code, this.message, {this.rev});
  final int status;
  final String code;
  final String message;

  /// On a 409 from the data endpoint, the revision the server is at.
  final int? rev;
  bool get unauthorized => status == 401;
  bool get conflict => status == 409 && rev != null;
  @override
  String toString() => message;
}

/// The server could not be reached, or did not answer like the API. Unlike
/// [RpgApiException] this is worth retrying later.
class RpgOfflineException implements Exception {
  const RpgOfflineException();
  @override
  String toString() => 'Sem conexão com o servidor. Tente de novo em instantes.';
}

typedef RpgLogin = ({String token, int userId, String username});
typedef RpgRemoteData = ({int rev, Map<String, String> records});

class RpgAccountApi {
  RpgAccountApi(this._client, this._base);
  final http.Client _client;
  final String _base;

  static const _timeout = Duration(seconds: 15);

  Uri _uri(String path, [Map<String, String>? query]) {
    final base = Uri.parse(_base);
    final root = base.hasScheme ? base : Uri.base.resolveUri(base);
    return root.replace(path: '${root.path}$path', queryParameters: query);
  }

  Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? query,
    String? token,
  }) async {
    final http.Response response;
    try {
      final request = http.Request(method, _uri(path, query));
      if (token != null) {
        request.headers['Authorization'] = 'Bearer $token';
      }
      if (body != null) {
        request.headers['Content-Type'] = 'application/json';
        request.body = jsonEncode(body);
      }
      response = await _client.send(request).then(http.Response.fromStream).timeout(_timeout);
    } on Exception {
      // ClientException, a socket error or the timeout: all mean "not now".
      throw const RpgOfflineException();
    }
    Map<String, dynamic>? json;
    try {
      if (response.bodyBytes.isNotEmpty) {
        json = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      }
    } on Object {
      json = null;
    }
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return json ?? const {};
    }
    final message = json?['message'];
    if (message is! String || response.statusCode >= 500) {
      // The nginx in front of the API answers these two itself, with an HTML page: an
      // upload over its body limit, and too many login attempts from one address.
      if (response.statusCode == 413) {
        throw const RpgApiException(413, 'grande', 'Envio grande demais.');
      }
      if (response.statusCode == 429) {
        throw const RpgApiException(
          429,
          'muitas_tentativas',
          'Muitas tentativas. Espere um minuto e tente de novo.',
        );
      }
      // A gateway error page instead of the API's JSON: the service is down or restarting.
      throw const RpgOfflineException();
    }
    throw RpgApiException(
      response.statusCode,
      json?['error'] as String? ?? '',
      message,
      rev: json?['rev'] as int?,
    );
  }

  RpgLogin _login(Map<String, dynamic> json) {
    final user = json['user'] as Map<String, dynamic>;
    return (
      token: json['token'] as String,
      userId: user['id'] as int,
      username: user['username'] as String,
    );
  }

  Future<RpgLogin> register(String username, String password) async => _login(
    await _send('POST', '/auth/register', body: {'username': username, 'password': password}),
  );

  Future<RpgLogin> login(String username, String password) async => _login(
    await _send('POST', '/auth/login', body: {'username': username, 'password': password}),
  );

  Future<void> logout(String token) => _send('POST', '/auth/logout', token: token, body: const {});

  /// Reads the account. With [ifRev], the records come only when the server has moved on
  /// from that revision; otherwise they are null.
  Future<({int rev, Map<String, String>? records})> read(String token, {int? ifRev}) async {
    final json = await _send(
      'GET',
      '/data',
      token: token,
      query: ifRev == null ? null : {'if_rev': '$ifRev'},
    );
    return (
      rev: json['rev'] as int,
      records: (json['records'] as Map<String, dynamic>?)?.cast<String, String>(),
    );
  }

  /// Applies [set] and [delete] if the server is still at [baseRev] and returns the new
  /// revision. Throws an [RpgApiException] with `conflict` when another device wrote first.
  Future<int> write(
    String token, {
    required int baseRev,
    Map<String, String> set = const {},
    List<String> delete = const [],
  }) async {
    final json = await _send(
      'POST',
      '/data',
      token: token,
      body: {'base_rev': baseRev, 'set': set, 'delete': delete},
    );
    return json['rev'] as int;
  }
}
