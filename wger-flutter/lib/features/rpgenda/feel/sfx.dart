import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wger/features/rpgenda/feel/prefs.dart';

/// The sound effects, one file each in `assets/rpgenda/sfx/`, written by
/// `tool/rpgenda_sfx/gen.mjs`.
enum RpgSound {
  /// Any button.
  tap(0.5),

  /// Saving, accepting: the blue button.
  confirm(0.55),

  /// Cancelling and going back.
  cancel(0.5),

  /// Changing tab, picking a chip.
  tab(0.45),

  /// A set or an exercise marked as done.
  set(0.6),
  unset(0.45),

  /// A quest started, an account entered.
  start(0.6),

  /// A quest completed.
  victory(0.7),

  /// Something was refused.
  error(0.55),

  /// The hero hops.
  hop(0.5);

  const RpgSound(this.volume);
  final double volume;
}

/// Plays a sound. Tests replace it to hear what the app would have played.
typedef RpgSoundOutput = void Function(RpgSound sound);

final rpgSoundOutputProvider = Provider<RpgSoundOutput>((ref) {
  final speakers = _Speakers();
  ref.onDispose(speakers.dispose);
  return speakers.play;
});

final rpgSfxProvider = Provider<RpgSfx>(RpgSfx.new);

class RpgSfx {
  RpgSfx(this._ref);
  final Ref _ref;

  /// Never throws and never waits: a sound that fails to play is not worth interrupting
  /// what the user was doing.
  void play(RpgSound sound) {
    if (_ref.read(rpgPrefsProvider).sound) {
      _ref.read(rpgSoundOutputProvider)(sound);
    }
  }
}

/// A few players taken in turn, so a sound does not cut the one before it.
class _Speakers {
  static const _voices = 4;
  final _players = <AudioPlayer>[];
  var _next = 0;
  var _disposed = false;
  Future<void>? _ready;

  /// The effects play over whatever the user is listening to, and stay quiet when the
  /// phone is on silent: nobody wants a button to pause their workout playlist.
  Future<void> _prepare() => AudioPlayer.global.setAudioContext(
    AudioContextConfig(
      focus: AudioContextConfigFocus.mixWithOthers,
      respectSilence: true,
    ).build(),
  );

  void play(RpgSound sound) => unawaited(_play(sound));

  Future<void> _play(RpgSound sound) async {
    try {
      // A platform that refuses the audio context still gets its sounds.
      await (_ready ??= _prepare().catchError((Object _) {}));
      if (_disposed) {
        return;
      }
      if (_players.length < _voices) {
        _players.add(AudioPlayer());
      }
      final player = _players[_next++ % _players.length];
      await player.play(
        AssetSource('rpgenda/sfx/${sound.name}.wav'),
        volume: sound.volume,
        mode: PlayerMode.lowLatency,
      );
    } on Object {
      // No audio device, a browser that has not been touched yet, a missing plugin.
    }
  }

  void dispose() {
    _disposed = true;
    for (final player in _players) {
      unawaited(player.dispose().catchError((Object _) {}));
    }
  }
}
