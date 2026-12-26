import 'dart:async';
import 'dart:io' show Platform;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import 'audio_contexts.dart';
import 'game_audio_service.dart';
import 'sound_effect.dart';

/// Shared soundboard playback. Preloads one dedicated low-latency player per
/// clip at startup so Android SoundPool never unloads or swaps URLs mid-match
/// and iOS AVAudioSession is never reconfigured after boot.
class SoundboardService {
  SoundboardService._();

  static final SoundboardService instance = SoundboardService._();
  final Map<PartySound, AudioPlayer> _players = <PartySound, AudioPlayer>{};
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

  Future<void> _initialize() async {
    try {
      for (final sound in PartySound.values) {
        final player = AudioPlayer(playerId: 'whotook-${sound.wireId}');
        if (_isAndroid) {
          await player.setAudioContext(gameSfxContext());
        }
        await player.setPlayerMode(PlayerMode.lowLatency);
        await player.setReleaseMode(ReleaseMode.stop);
        await player.setSource(AssetSource('audio/${sound.asset}.wav'));
        _players[sound] = player;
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
      final player = _players[sound];
      if (player == null) return;
      await player.stop();
      await player.setVolume(1.0);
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
    _initialized = false;
    _initializing = null;
  }
}
