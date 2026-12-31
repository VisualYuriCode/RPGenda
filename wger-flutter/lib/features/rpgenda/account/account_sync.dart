import 'dart:async';
import 'dart:convert';

import 'package:wger/features/rpgenda/account/account_api.dart';
import 'package:wger/features/rpgenda/account/account_session.dart';
import 'package:wger/features/rpgenda/models/rpgenda_data.dart';
import 'package:wger/features/rpgenda/providers/rpgenda_repository.dart';

/// Splits the data of an account into the named records the server keeps: one per quest,
/// workout and created exercise, plus the settings and the workout in progress.
///
/// Small records, instead of the single document saved on the device, let two devices of
/// one account change different things without one undoing the other, and keep each
/// upload a few kilobytes however long the history grows.
Map<String, String> rpgRecords(RpgendaData data) {
  final json = data.toJson();
  return {
    'meta': jsonEncode({
      'routineId': json['routineId'],
      'selectedQuestId': json['selectedQuestId'],
      'agendaEnabled': json['agendaEnabled'],
      'restWeekdays': json['restWeekdays'],
      'hero': json['hero'],
    }),
    if (json['active'] != null) 'active': jsonEncode(json['active']),
    for (final Map<String, dynamic> exercise in json['exercises'] as List)
      'exercise:${exercise['id']}': jsonEncode(exercise),
    for (final Map<String, dynamic> quest in json['quests'] as List)
      'quest:${(quest['day'] as Map<String, dynamic>)['id']}': jsonEncode(quest),
    for (final Map<String, dynamic> workout in json['history'] as List)
      'workout:${workout['started']}': jsonEncode(workout),
  };
}

/// The inverse of [rpgRecords], without the built-in exercise catalogue. Throws a
/// [FormatException] or a [TypeError] when a record is not what this version writes.
RpgendaData rpgDataFromRecords(Map<String, String> records) {
  List<Map<String, dynamic>> all(String kind) => [
    for (final entry in records.entries)
      if (entry.key.startsWith('$kind:')) jsonDecode(entry.value) as Map<String, dynamic>,
  ];
  final meta = switch (records['meta']) {
    final raw? => jsonDecode(raw) as Map<String, dynamic>,
    // An account whose first upload stopped halfway has records but no settings yet.
    null => const <String, dynamic>{},
  };
  int id(Map<String, dynamic> quest) => (quest['day'] as Map<String, dynamic>)['id'] as int;
  num order(Map<String, dynamic> quest) => (quest['day'] as Map<String, dynamic>)['order'] as num;
  return RpgendaData.fromJson({
    'version': 1,
    'routineId': meta['routineId'] ?? -1,
    'selectedQuestId': meta['selectedQuestId'],
    'agendaEnabled': meta['agendaEnabled'],
    'restWeekdays': meta['restWeekdays'],
    'hero': meta['hero'],
    'active': switch (records['active']) {
      final raw? => jsonDecode(raw),
      null => null,
    },
    'exercises': all('exercise'),
    // The order the user created them in; ids only break a tie between two devices.
    'quests': all('quest')
      ..sort((a, b) {
        final byOrder = order(a).compareTo(order(b));
        return byOrder != 0 ? byOrder : id(b).compareTo(id(a));
      }),
    'history': all('workout')
      ..sort(
        (a, b) => DateTime.parse(
          a['started'] as String,
        ).compareTo(DateTime.parse(b['started'] as String)),
      ),
  });
}

enum RpgSyncStatus {
  /// The server has everything this device has.
  synced,

  /// Changes are on the device and on their way.
  pending,

  /// Changes are waiting for the network; the app keeps working.
  offline,

  /// The server refused what was sent, and retrying the same thing will not help.
  failed,
}

/// Keeps the server copy of an account in step with the copy on the device.
///
/// The device copy is what the app reads and writes; nothing waits for the network. Each
/// change marks the records it touched as owed to the server, and that list survives a
/// restart. Reading the server takes everything from it except those records: what this
/// device has not sent yet is newer than what the server knows.
class RpgSync {
  RpgSync({
    required this.api,
    required this.account,
    required this.storage,
    required this.mergeRemote,
    required this.onExpired,
    required this.onStatus,
  });

  final RpgAccountApi api;
  final RpgAccount account;
  final RpgendaStorage storage;

  /// Applies what was read from the server to the data on screen. Runs in the controller's queue, so
  /// it sees the changes made while the request was in flight.
  final Future<void> Function(RpgRemoteData remote) mergeRemote;
  final void Function() onExpired;
  final void Function(RpgSyncStatus status) onStatus;

  /// The request body the nginx in front of the site accepts is 16 KiB.
  static const batchBytes = 14000;
  static const _debounce = Duration(milliseconds: 800);
  static const _retry = Duration(seconds: 30);

  /// The server revision whose content the device has taken in.
  int _rev = 0;
  final Set<String> _pending = {};

  /// The records of the data the device shows now.
  Map<String, String> _records = const {};

  /// Whether another device may have written since the last read.
  bool _stale = true;
  Future<bool>? _running;
  bool _again = false;
  Timer? _timer;
  bool _disposed = false;
  Future<void> _writes = Future.value();

  Map<String, String> get records => _records;
  bool get clean => _pending.isEmpty;

  /// Loads what a previous run left to send. [data] is the device copy as loaded.
  Future<void> start(RpgendaData data) async {
    _records = rpgRecords(data);
    final raw = await storage.read(account.syncKey);
    if (raw == null) {
      return;
    }
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      _rev = json['rev'] as int;
      _pending.addAll((json['pending'] as List).cast<String>());
    } on Object {
      // Unreadable bookkeeping: read the server from scratch.
      _rev = 0;
      _pending.clear();
    }
  }

  void dispose() {
    _disposed = true;
    _timer?.cancel();
  }

  Future<void> _persist() {
    final raw = jsonEncode({'rev': _rev, 'pending': _pending.toList()});
    // One at a time and in order, so an older list never lands over a newer one.
    return _writes = _writes
        .then((_) => storage.write(account.syncKey, raw))
        .then((_) {}, onError: (Object _) {});
  }

  /// Call before [next] is saved: the records it changes are owed to the server from this
  /// point, even if the app closes right after. Returns the records of [next] for
  /// [didSave].
  Future<Map<String, String>> willSave(RpgendaData next) async {
    final records = rpgRecords(next);
    final changed = {
      for (final entry in records.entries)
        if (_records[entry.key] != entry.value) entry.key,
      for (final key in _records.keys)
        if (!records.containsKey(key)) key,
    };
    if (!_pending.containsAll(changed)) {
      _pending.addAll(changed);
      await _persist();
    }
    return records;
  }

  void didSave(Map<String, String> records) {
    _records = records;
    if (!clean) {
      onStatus(RpgSyncStatus.pending);
      _schedule(_debounce);
    }
  }

  /// Everything on the device is owed to the server: data adopted from before the
  /// account existed.
  Future<void> owesEverything() {
    _pending.addAll(_records.keys);
    return _persist();
  }

  /// What the device shows after reading [remote]: its unsent changes over the server's.
  Map<String, String> merge(RpgRemoteData remote) {
    // A server that went back in time lost data (restored from a backup, or rebuilt).
    // The device's copy is then the one to keep, so all of it is sent again.
    if (remote.rev < _rev) {
      _pending.addAll(_records.keys);
    }
    return {
      for (final entry in remote.records.entries)
        if (!_pending.contains(entry.key)) entry.key: entry.value,
      for (final key in _pending) key: ?_records[key],
    };
  }

  /// The device now shows [records], which include all of server revision [rev].
  Future<void> adopted(Map<String, String> records, int rev) {
    _records = records;
    _rev = rev;
    _stale = false;
    return _persist();
  }

  /// Reads the whole account from the server, for a device that has no copy yet.
  Future<RpgRemoteData> fetch() async {
    final remote = await api.read(account.token);
    return (rev: remote.rev, records: remote.records ?? const {});
  }

  /// The app came back to the foreground: another device may have written meanwhile.
  void refresh() {
    _stale = true;
    _schedule(Duration.zero);
  }

  void _schedule(Duration delay) {
    if (_disposed) {
      return;
    }
    _timer?.cancel();
    _timer = Timer(delay, () => unawaited(sync()));
  }

  /// Reads and sends until both sides agree. Returns whether they do.
  Future<bool> sync() {
    _timer?.cancel();
    if (_running != null) {
      _again = true;
      return _running!;
    }
    return _running = _run().whenComplete(() {
      _running = null;
      if (_again && !_disposed) {
        _again = false;
        _schedule(Duration.zero);
      }
    });
  }

  Future<bool> _run() async {
    // A conflict means another device wrote between this one's read and write; reading
    // again settles it, unless the two keep interleaving.
    for (var attempt = 0; attempt < 4 && !_disposed; attempt++) {
      try {
        if (_stale) {
          final remote = await api.read(account.token, ifRev: _rev);
          if (_disposed) {
            return false;
          }
          if (remote.records == null) {
            _stale = false;
          } else {
            await mergeRemote((rev: remote.rev, records: remote.records!));
          }
        }
        await _push();
        onStatus(clean ? RpgSyncStatus.synced : RpgSyncStatus.pending);
        return clean;
      } on RpgApiException catch (error) {
        if (error.unauthorized) {
          onExpired();
          return false;
        }
        if (!error.conflict) {
          onStatus(RpgSyncStatus.failed);
          return false;
        }
        _stale = true;
      } on RpgOfflineException {
        onStatus(clean ? RpgSyncStatus.synced : RpgSyncStatus.offline);
        if (!clean || _stale) {
          _schedule(_retry);
        }
        return false;
      } on Object {
        // A record from the server this version cannot read.
        onStatus(RpgSyncStatus.failed);
        return false;
      }
    }
    _schedule(_retry);
    return false;
  }

  Future<void> _push() async {
    while (_pending.isNotEmpty && !_disposed) {
      final batch = _nextBatch();
      _rev = await api.write(
        account.token,
        baseRev: _rev,
        set: batch.set,
        delete: batch.delete,
      );
      // Settled only if still what was sent: a record edited again during the request
      // stays owed.
      for (final entry in batch.set.entries) {
        if (_records[entry.key] == entry.value) {
          _pending.remove(entry.key);
        }
      }
      for (final key in batch.delete) {
        if (!_records.containsKey(key)) {
          _pending.remove(key);
        }
      }
      await _persist();
    }
  }

  /// The next records to send, as many as fit in one request. What others refer to goes
  /// first (an exercise before the quest that uses it), so an upload that stops halfway
  /// leaves the server with data that still makes sense.
  ({Map<String, String> set, List<String> delete}) _nextBatch() {
    int rank(String key) => _records.containsKey(key)
        ? const ['exercise', 'quest', 'workout', 'active', 'meta'].indexOf(key.split(':').first)
        : 9;
    final keys = _pending.toList()
      ..sort((a, b) {
        final byRank = rank(a).compareTo(rank(b));
        return byRank != 0 ? byRank : a.compareTo(b);
      });
    final set = <String, String>{};
    final delete = <String>[];
    var bytes = 0;
    for (final key in keys) {
      final value = _records[key];
      final size =
          utf8.encode(jsonEncode(key)).length +
          (value == null ? 0 : utf8.encode(jsonEncode(value)).length) +
          2;
      if (bytes + size > batchBytes && (set.isNotEmpty || delete.isNotEmpty)) {
        break;
      }
      bytes += size;
      if (value == null) {
        delete.add(key);
      } else {
        set[key] = value;
      }
    }
    return (set: set, delete: delete);
  }
}
