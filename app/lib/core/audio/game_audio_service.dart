import 'dart:async';
import 'dart:io' show Platform;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../diagnostics/bug_report_service.dart';
import 'audio_contexts.dart';
import 'soundboard_service.dart';

/// Layered party audio: one preloaded low-latency player per active SFX asset
/// (avoiding Android SoundPool URL-swap corruption) plus one looping music bed
/// with panic ducking and lifecycle pause/resume.
///
/// The music policy is room-aware: the host is the room speaker by default,
/// while guests start silent and can opt into their own soundtrack without
/// overwriting their persisted preference. On iOS, `AVAudioSession` is
/// configured once globally at startup so playback never cuts out mid-match.
class GameAudioService {
  GameAudioService._();

  static final GameAudioService instance = GameAudioService._();

  static const List<String> _sfxAssets = <String>[
    'click_down',
    'click_up',
    'whoosh',
    'pop',
    'ding',
    'tick_hard',
    'heartbeat',
    'vote_up',
    'vote_meh',
    'vote_down',
    'fanfare_win',
  ];

  final Map<String, List<AudioPlayer>> _sfxPools =
      <String, List<AudioPlayer>>{};
  final Map<String, int> _sfxPoolCursor = <String, int>{};
  final Map<AudioPlayer, Future<void>> _playQueue =
      <AudioPlayer, Future<void>>{};
  final List<AudioPlayer> _webSfxPool = <AudioPlayer>[];
  int _webPoolCursor = 0;
  Future<void>? _webPoolInit;
  bool _initialized = false;
  Future<void>? _initializing;

  static const Set<String> _hotSfxAssets = <String>{
    'click_down',
    'click_up',
    'pop',
  };
  static const int _hotPoolSize = 2;
  static const int _webPoolSize = 3;

  /// SFX switch. Also keeps [SoundboardService.enabled] in sync immediately.
  bool _enabled = true;
  bool get enabled => _enabled;
  set enabled(bool value) {
    _enabled = value;
    SoundboardService.instance.enabled = value;
  }

  bool get isSfxMuted => !_enabled;
  set isSfxMuted(bool muted) => enabled = !muted;

  AudioPlayer? _music;
  AudioPlayer? _panic;
  bool _panicActive = false;
  Timer? _duckTimer;
  DateTime? _duckUntil;
  bool _ducking = false;
  int _fadeGeneration = 0;
  bool _musicStarting = false;
  bool _musicStarted = false;
  bool _pausedByLifecycle = false;
  int _musicGeneration = 0;
  double _musicLevel = _musicVolume;

  bool _inRoom = false;
  bool get inRoom => _inRoom;
  bool _roleIsHost = false;
  bool get isRoomHost => _roleIsHost;
  bool _userMusic = false;
  bool _hostMusicChoice = false;
  bool _guestMusicChoice = false;

  /// Effective music state: the host follows their preference when entering a
  /// room, while guests default to silent until they opt in for that room.
  bool get musicEnabled => _inRoom
      ? (_roleIsHost ? _hostMusicChoice : _guestMusicChoice)
      : _userMusic;

  /// Emits whenever [musicEnabled] changes so UI switches stay in sync with
  /// room-role changes.
  final ValueNotifier<bool> musicEnabledNotifier = ValueNotifier<bool>(false);

  void _syncMusicNotifier() {
    final effective = musicEnabled;
    if (musicEnabledNotifier.value != effective) {
      musicEnabledNotifier.value = effective;
    }
  }

  static final bool _isTest =
      !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');
  static final bool _isAndroid = !kIsWeb && Platform.isAndroid;

  static const double _musicVolume = 0.60;
  static const double _duckedVolume = 0.25;

  /// Configure the global session and allocate/preload every player once.
  /// Safe to call more than once; concurrent callers share the same future.
  Future<void> initialize() {
    if (_initialized) return Future<void>.value();
    return _initializing ??= _initialize();
  }

  Future<void> _ensureWebSfxPool() {
    if (_webSfxPool.length >= _webPoolSize) return Future<void>.value();
    return _webPoolInit ??= () async {
      try {
        while (_webSfxPool.length < _webPoolSize) {
          final idx = _webSfxPool.length;
          final player = AudioPlayer(playerId: 'whotook-sfx-web-$idx');
          await player.setPlayerMode(PlayerMode.mediaPlayer);
          await player.setReleaseMode(ReleaseMode.stop);
          _webSfxPool.add(player);
        }
      } finally {
        _webPoolInit = null;
      }
    }();
  }

  Future<AudioPlayer?> _createNativeSfxPlayer(
    String asset, {
    int slot = 0,
  }) async {
    try {
      final player = AudioPlayer(playerId: 'whotook-sfx-$asset-$slot');
      if (_isAndroid) {
        await player.setAudioContext(gameSfxContext());
      }
      await player.setPlayerMode(PlayerMode.lowLatency);
      await player.setReleaseMode(ReleaseMode.stop);
      await player.setSource(AssetSource('audio/$asset.wav'));
      return player;
    } on Object {
      // Isolate per-asset failures so SoundboardService and other SFX survive.
      return null;
    }
  }

  Future<void> _enqueue(AudioPlayer player, Future<void> Function() op) {
    final prev = _playQueue[player] ?? Future<void>.value();
    final next = prev.then((_) => op()).catchError((Object _) {});
    _playQueue[player] = next;
    return next;
  }

  Future<void> _initialize() async {
    try {
      // Configure AVAudioSession once globally on iOS in its own guard so a
      // platform error never skips creating SFX or soundboard players.
      try {
        await AudioPlayer.global.setAudioContext(gameMusicContext());
      } on Object {
        BugReportService.instance.record('AUDIO', 'audio context setup failed');
      }
      if (!_isTest) {
        if (!kIsWeb) {
          // Preload in parallel so cold start stays under main.dart's 4s budget.
          await Future.wait(<Future<void>>[
            for (final asset in _sfxAssets)
              () async {
                final count = _hotSfxAssets.contains(asset) ? _hotPoolSize : 1;
                final pool = _sfxPools.putIfAbsent(
                  asset,
                  () => <AudioPlayer>[],
                );
                for (var slot = pool.length; slot < count; slot++) {
                  final player = await _createNativeSfxPlayer(
                    asset,
                    slot: slot,
                  );
                  if (player != null) pool.add(player);
                }
              }(),
          ]);
        }
        try {
          _music = AudioPlayer(playerId: 'whotook-music');
          await _music!.setReleaseMode(ReleaseMode.loop);
          if (_isAndroid) {
            await _music!.setAudioContext(gameMusicContext());
          }
          await _music!.setPlayerMode(PlayerMode.mediaPlayer);
        } on Object {
          _music = null;
        }
        try {
          _panic = AudioPlayer(playerId: 'whotook-panic');
          await _panic!.setReleaseMode(ReleaseMode.loop);
          if (_isAndroid) {
            await _panic!.setAudioContext(gameSfxContext());
          }
          await _panic!.setPlayerMode(PlayerMode.mediaPlayer);
        } on Object {
          _panic = null;
        }
        try {
          await AudioPlayer.global.ensureInitialized();
        } on Object {
          // Continue even if global init reports an error.
        }
        await SoundboardService.instance.initialize();
      }
      _initialized = true;
    } on Object {
      BugReportService.instance.record('AUDIO', 'initialize failed');
      _initialized = true;
    } finally {
      _initializing = null;
    }
  }

  Future<void> _play(String asset, {double volume = 1}) async {
    if (!_enabled || _isTest) return;
    await initialize();
    if (kIsWeb) {
      try {
        await _ensureWebSfxPool();
        if (_webSfxPool.isEmpty) return;
        final idx = _webPoolCursor++ % _webSfxPool.length;
        final player = _webSfxPool[idx];
        await _enqueue(player, () async {
          await player.stop();
          await player.play(AssetSource('audio/$asset.wav'), volume: volume);
        });
      } on Object {
        // A missing platform plugin must never break a match.
      }
      return;
    }
    final pool = _sfxPools.putIfAbsent(asset, () => <AudioPlayer>[]);
    if (pool.isEmpty) {
      final created = await _createNativeSfxPlayer(asset, slot: 0);
      if (created != null) pool.add(created);
    }
    if (pool.isEmpty) return;
    final cursor = _sfxPoolCursor[asset] ?? 0;
    final player = pool[cursor % pool.length];
    _sfxPoolCursor[asset] = cursor + 1;
    await _enqueue(player, () async {
      // Dedicated low-latency pooled players keep their preloaded source intact;
      // serialization prevents desiredState stop/resume races on rapid taps.
      await player.stop();
      await player.setVolume(volume);
      await player.resume();
    });
  }

  // Tactile controls -------------------------------------------------------
  Future<void> tapDown() => _play('click_down');
  Future<void> tapUp() => _play('click_up');
  Future<void> tap() => tapUp();

  Future<void> swap() async {
    await Future.wait(<Future<void>>[
      _play('whoosh'),
      _play('click_up', volume: 0.55),
    ]);
  }

  Future<void> pop() => _play('pop');

  Future<void> ding() async {
    unawaited(duckFor(const Duration(milliseconds: 900)));
    await _play('ding');
  }

  Future<void> tick() => _play('tick_hard');
  Future<void> heartbeat() => _play('heartbeat');

  Future<void> voteUp() async {
    await Future.wait(<Future<void>>[
      _play('vote_up'),
      _play('ding', volume: 0.30),
    ]);
  }

  Future<void> voteMeh() => _play('vote_meh');
  Future<void> voteDown() => _play('vote_down');

  Future<void> fanfare() async {
    unawaited(duckFor(const Duration(seconds: 2)));
    await Future.wait(<Future<void>>[
      _play('fanfare_win'),
      _play('pop', volume: 0.55),
    ]);
  }

  // Music bed --------------------------------------------------------------
  /// Apply persisted preferences. Outside a room this decides whether music
  /// plays; inside a room the room role wins while SFX applies everywhere.
  Future<void> configure({required bool sfx, required bool music}) async {
    enabled = sfx;
    _userMusic = music;
    if (!_inRoom) {
      _guestMusicChoice = music;
    } else if (_roleIsHost) {
      _hostMusicChoice = music;
    }
    _syncMusicNotifier();
    await _applyMusic();
  }

  /// Called when the local phone enters or leaves a room. The host keeps
  /// their music preference. On the same Wi-Fi/hotspot guests default to
  /// silent so phones in one room do not echo; online guests follow their own
  /// music preference automatically because they are in separate locations.
  Future<void> applyRoomRole({
    required bool isHost,
    required bool inRoom,
    bool isOnline = false,
  }) async {
    final enteringRoom = inRoom && (!_inRoom || _roleIsHost != isHost);
    _inRoom = inRoom;
    _roleIsHost = isHost;
    if (enteringRoom) {
      _hostMusicChoice = _userMusic;
      _guestMusicChoice = isOnline ? _userMusic : false;
    } else if (inRoom && !isHost && isOnline && !_guestMusicChoice && _userMusic) {
      _guestMusicChoice = _userMusic;
    }
    _syncMusicNotifier();
    await _applyMusic();
  }

  /// Top-bar and settings music switch. Guests toggle only their in-room
  /// speaker without overwriting [_userMusic].
  Future<void> setMusicEnabled(bool music) async {
    if (_inRoom) {
      if (_roleIsHost) {
        _userMusic = music;
        _hostMusicChoice = music;
      } else {
        _guestMusicChoice = music;
      }
    } else {
      _userMusic = music;
    }
    _syncMusicNotifier();
    await _applyMusic();
  }

  Future<void> _applyMusic() async {
    if (musicEnabled) {
      await startMusic();
    } else {
      await stopMusic();
    }
  }

  Future<void> startMusic() async {
    if (!musicEnabled || _isTest || _musicStarting || _musicStarted) return;
    _musicStarting = true;
    final generation = ++_musicGeneration;
    try {
      await initialize();
      if (generation != _musicGeneration || !musicEnabled || _musicStarted) {
        return;
      }
      final player = _music;
      if (player == null) return;
      _musicLevel = _ducking ? _duckedVolume : _musicVolume;
      await player.setVolume(_musicLevel);
      await player.play(AssetSource('audio/party_loop.mp3'));
      if (generation != _musicGeneration || !musicEnabled) {
        await player.stop();
        return;
      }
      _musicStarted = true;
      _pausedByLifecycle = false;
    } on Object {
      // Music is optional; the game must play without audio.
    } finally {
      _musicStarting = false;
    }
  }

  Future<void> stopMusic() async {
    _musicGeneration++;
    _musicStarting = false;
    _musicStarted = false;
    _pausedByLifecycle = false;
    _panicActive = false;
    _resetDuckState();
    try {
      await _panic?.stop();
      await _music?.stop();
    } on Object {
      // Ignore a missing plugin.
    }
  }

  void _resetDuckState() {
    _duckTimer?.cancel();
    _duckTimer = null;
    _duckUntil = null;
    _fadeGeneration++;
    _ducking = false;
    _musicLevel = _musicVolume;
  }

  /// Pauses music and panic loop when the app moves to background.
  Future<void> onAppPaused() async {
    if (_isTest) return;
    if (!_musicStarted && !_panicActive) return;
    _pausedByLifecycle = true;
    try {
      await _panic?.pause();
      await _music?.pause();
    } on Object {
      // Best-effort pause.
    }
  }

  /// Resumes music and panic loop after returning from background.
  Future<void> onAppResumed() async {
    if (_isTest) return;
    if (!_pausedByLifecycle) return;
    _pausedByLifecycle = false;
    if (!musicEnabled) {
      await stopMusic();
      return;
    }
    try {
      final music = _music;
      if (music != null) {
        if (music.state == PlayerState.paused) {
          await music.resume();
        } else if (music.state != PlayerState.playing) {
          _musicStarted = false;
          await startMusic();
        }
      }
      final panic = _panic;
      if (_panicActive && panic != null) {
        if (panic.state == PlayerState.paused) {
          await panic.resume();
        } else if (panic.state != PlayerState.playing) {
          await panic.setVolume(0.38);
          await panic.play(AssetSource('audio/panic_loop.mp3'));
        }
      }
    } on Object {
      _musicStarted = false;
      await startMusic();
    }
  }

  /// Final-five-second layer: a faster percussion loop under the ducked party
  /// track, then back to the normal groove.
  Future<void> setPanic(bool active) async {
    if (_panicActive == active) return;
    if (active && (!musicEnabled || _isTest)) return;
    _panicActive = active;
    if (!musicEnabled || _isTest) {
      if (!active) await setDucking(false);
      return;
    }
    await initialize();
    final player = _panic;
    if (player == null) return;
    try {
      if (active) {
        await player.setVolume(0.38);
        await player.play(AssetSource('audio/panic_loop.mp3'));
      } else {
        await player.stop();
      }
    } on Object {
      // The panic layer is optional.
    }
    await setDucking(active);
  }

  /// Duck the music while the panic timer or a reveal effect needs the stage.
  Future<void> setDucking(bool ducked) async {
    if (!ducked && _panicActive) return;
    if (_ducking == ducked) return;
    _ducking = ducked;
    if (!ducked) {
      _duckTimer?.cancel();
      _duckTimer = null;
      _duckUntil = null;
    }
    if (!musicEnabled || _isTest) return;
    final target = ducked ? _duckedVolume : _musicVolume;
    final generation = ++_fadeGeneration;
    final player = _music;
    if (player == null) return;
    const steps = 10;
    final from = _musicLevel;
    for (var i = 1; i <= steps; i++) {
      if (generation != _fadeGeneration) return;
      final value = from + (target - from) * (i / steps);
      _musicLevel = value;
      try {
        await player.setVolume(value.clamp(0, 1));
      } on Object {
        return;
      }
      await Future<void>.delayed(const Duration(milliseconds: 45));
    }
  }

  Future<void> duckFor(Duration duration) async {
    if (_isTest) return;
    final candidate = DateTime.now().add(duration);
    if (_duckUntil == null || candidate.isAfter(_duckUntil!)) {
      _duckUntil = candidate;
      _duckTimer?.cancel();
      _duckTimer = Timer(duration, () {
        _duckUntil = null;
        unawaited(setDucking(false));
      });
    }
    await setDucking(true);
  }

  @visibleForTesting
  bool get isDuckingForTest => _ducking;

  @visibleForTesting
  bool get isPanicActiveForTest => _panicActive;

  @visibleForTesting
  bool get userMusicForTest => _userMusic;

  @visibleForTesting
  void resetForTest() {
    _resetDuckState();
    _panicActive = false;
    _musicStarting = false;
    _musicStarted = false;
    _pausedByLifecycle = false;
    _inRoom = false;
    _roleIsHost = false;
    _userMusic = false;
    _hostMusicChoice = false;
    _guestMusicChoice = false;
    enabled = true;
    _syncMusicNotifier();
  }

  Future<void> dispose() async {
    _resetDuckState();
    _musicStarted = false;
    for (final pool in _sfxPools.values) {
      for (final player in pool) {
        await player.dispose();
      }
    }
    _sfxPools.clear();
    _sfxPoolCursor.clear();
    for (final player in _webSfxPool) {
      await player.dispose();
    }
    _webSfxPool.clear();
    _playQueue.clear();
    await _panic?.dispose();
    _panic = null;
    await _music?.dispose();
    _music = null;
    await SoundboardService.instance.dispose();
    _initialized = false;
  }
}

/// Haptics with one switch for the whole game.
class GameHaptics {
  GameHaptics._();

  static final GameHaptics instance = GameHaptics._();
  bool enabled = true;

  Future<void> selection() async {
    if (!enabled) return;
    try {
      await HapticFeedback.selectionClick();
    } on Object {
      // Haptics are best-effort.
    }
  }

  Future<void> light() async {
    if (!enabled) return;
    try {
      await HapticFeedback.lightImpact();
    } on Object {
      // Haptics are best-effort.
    }
  }

  Future<void> heavy() async {
    if (!enabled) return;
    try {
      await HapticFeedback.heavyImpact();
    } on Object {
      // Haptics are best-effort.
    }
  }
}
