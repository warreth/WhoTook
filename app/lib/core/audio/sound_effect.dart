import '../../l10n/l10n.dart';

/// The six shared soundboard sounds. The wire only carries [wireId], never audio.
enum PartySound {
  vineBoom(wireId: 'vine_boom', asset: 'soundboard_vine_boom'),
  airhorn(wireId: 'airhorn', asset: 'soundboard_airhorn'),
  crickets(wireId: 'crickets', asset: 'soundboard_crickets'),
  sadTrombone(wireId: 'sad_trombone', asset: 'soundboard_sad_trombone'),
  drumroll(wireId: 'drumroll', asset: 'soundboard_drumroll'),
  laughTrack(wireId: 'laugh_track', asset: 'soundboard_ba_dum_tss');

  const PartySound({required this.wireId, required this.asset});

  final String wireId;

  /// File name without `.wav` under `assets/audio/`.
  final String asset;

  static PartySound? fromWire(String? id) {
    if (id == 'ba_dum_tss') return PartySound.laughTrack;
    for (final sound in PartySound.values) {
      if (sound.wireId == id) return sound;
    }
    return null;
  }
}

String partySoundLabel(AppLocalizations l10n, PartySound sound) =>
    switch (sound) {
      PartySound.vineBoom => l10n.soundVineBoom,
      PartySound.airhorn => l10n.soundAirhorn,
      PartySound.crickets => l10n.soundCrickets,
      PartySound.sadTrombone => l10n.soundSadTrombone,
      PartySound.drumroll => l10n.soundDrumroll,
      PartySound.laughTrack => l10n.soundLaughTrack,
    };

/// One broadcast sound event. [atMs] is local wall-clock time and only keys the
/// toast animation; it never leaves the device.
class SoundEffectEvent {
  const SoundEffectEvent({
    required this.playerId,
    required this.playerName,
    required this.sound,
    required this.atMs,
  });

  final String playerId;
  final String playerName;
  final PartySound sound;
  final int atMs;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': sound.wireId,
    'playerId': playerId,
    'playerName': playerName,
  };

  factory SoundEffectEvent.fromJson(
    Map<String, dynamic> json, {
    required int atMs,
  }) => SoundEffectEvent(
    playerId: json['playerId'] as String? ?? '',
    playerName: json['playerName'] as String? ?? '',
    sound: PartySound.fromWire(json['id'] as String?) ?? PartySound.vineBoom,
    atMs: atMs,
  );

  SoundEffectEvent copyWith({int? atMs}) => SoundEffectEvent(
    playerId: playerId,
    playerName: playerName,
    sound: sound,
    atMs: atMs ?? this.atMs,
  );
}

/// Shared room-wide 5 second anti-spam gate. Every phone locks the soundboard
/// for the same cooldown window after any player triggers a clip.
class SoundboardGate {
  SoundboardGate({
    this.cooldown = const Duration(seconds: 5),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  static const String globalKey = 'room';

  final Duration cooldown;
  final DateTime Function() _clock;
  final Map<String, DateTime> _lastPlayed = <String, DateTime>{};

  bool canPlay([String key = globalKey]) {
    final last = _lastPlayed[key];
    if (last == null) return true;
    return _clock().difference(last) >= cooldown;
  }

  bool tryPlay([String key = globalKey]) {
    if (!canPlay(key)) return false;
    _lastPlayed[key] = _clock();
    return true;
  }

  /// Records a remote sound trigger so this phone shares the room cooldown.
  void record([String key = globalKey, DateTime? at]) {
    _lastPlayed[key] = at ?? _clock();
  }

  Duration remaining([String key = globalKey]) {
    final last = _lastPlayed[key];
    if (last == null) return Duration.zero;
    final elapsed = _clock().difference(last);
    if (elapsed >= cooldown) return Duration.zero;
    return cooldown - elapsed;
  }

  void clear() => _lastPlayed.clear();
}
