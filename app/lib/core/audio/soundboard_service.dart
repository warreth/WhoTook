import 'dart:async';
import 'dart:io' show Platform;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import 'audio_contexts.dart';
import 'game_audio_service.dart';
import 'sound_effect.dart';

/// Shared soundboard playback.
///
/// On native platforms, preloads one dedicated `mediaPlayer`-mode player per
/// clip (avoiding SoundPool truncation on 1.8-2.9s WAVs) with per-clip error
/// isolation and lazy retry. On web, uses a single shared lazy `AudioPlayer`
/// to avoid exhausting the browser's concurrent `AudioContext` limit.
class SoundboardService {
  SoundboardService._();

  static final SoundboardService instance = SoundboardService._();
  final Map<PartySound, AudioPlayer> _players = <PartySound, AudioPlayer>{};
  AudioPlayer? _webPlayer;
  Future<AudioPlayer>? _webPlayerInit;
  Future<void> _webPlayChain = Future<void>.value();
  bool _initialized = false;
  Future<void>? _initializing;
  bool enabled = true;

  static final bool _isTest =
      !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');
  static final bool _isAndroid = !kIsWeb && Platform.isAndroid;

  Future<void> initialize() {
    if (_initialized || _isTest) return Future<void>.value();
    return _initializing ??= _initialize();
  }

  Future<AudioPlayer?> _createNativePlayer(PartySound sound) async {
    try {
      final player = AudioPlayer(playerId: 'whotook-${sound.wireId}');
      if (_isAndroid) {
        await player.setAudioContext(gameSfxContext());
      }
      await player.setPlayerMode(PlayerMode.mediaPlayer);
      await player.setReleaseMode(ReleaseMode.stop);
      await player.setSource(AssetSource('audio/${sound.asset}.wav'));
      _players[sound] = player;
      return player;
    } on Object {
      // One failed clip must never block the rest of the soundboard.
      return null;
    }
  }

  Future<AudioPlayer> _ensureWebPlayer() {
    final existing = _webPlayer;
    if (existing != null) return Future<AudioPlayer>.value(existing);
    return _webPlayerInit ??= () async {
      try {
        final player = AudioPlayer(playerId: 'whotook-soundboard-web');
        await player.setPlayerMode(PlayerMode.mediaPlayer);
        await player.setReleaseMode(ReleaseMode.stop);
        _webPlayer = player;
        return player;
      } finally {
        _webPlayerInit = null;
      }
    }();
  }

  Future<void> _initialize() async {
    try {
      if (!kIsWeb) {
        for (final sound in PartySound.values) {
          if (_players.containsKey(sound)) continue;
          await _createNativePlayer(sound);
        }
      }
      _initialized = true;
    } on Object {
      // Soundboard audio is optional; never break startup or a match.
      _initialized = true;
    } finally {
      _initializing = null;
    }
  }

  Future<void> play(PartySound sound) async {
    if (!enabled || !GameAudioService.instance.enabled || _isTest) return;
    unawaited(
      GameAudioService.instance.duckFor(const Duration(milliseconds: 1400)),
    );
    unawaited(GameHaptics.instance.light());
    try {
      await initialize();
      if (kIsWeb) {
        final op = _webPlayChain.then((_) async {
          final player = await _ensureWebPlayer();
          await player.stop();
          await player.play(
            AssetSource('audio/${sound.asset}.wav'),
            volume: 1.0,
          );
        }).catchError((Object _) {});
        _webPlayChain = op;
        await op;
        return;
      }
      final player = _players[sound] ?? await _createNativePlayer(sound);
      if (player == null) return;
      await player.stop();
      await player.setVolume(1.0);
      await player.seek(Duration.zero);
      await player.resume();
    } on Object {
      // A missing platform plugin must never break the round.
    }
  }

  Future<void> dispose() async {
    for (final player in _players.values) {
      await player.dispose();
    }
    _players.clear();
    await _webPlayer?.dispose();
    _webPlayer = null;
    _initialized = false;
    _initializing = null;
  }
}
