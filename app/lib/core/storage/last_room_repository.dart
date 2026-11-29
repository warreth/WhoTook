import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../party_pass/room_theme.dart';

const String kLastRoomStorageKey = 'whotook.last_room.v1';

/// The last room this phone joined or hosted, kept across restarts so the
/// player or host can step back in without scanning the same QR again.
class LastRoom {
  const LastRoom({
    required this.inviteUrl,
    required this.roomId,
    required this.playerId,
    required this.playerToken,
    required this.joinedAtUtc,
    this.isHost = false,
    this.roomSecret = '',
    this.configJson,
    this.savedScores = const <String, int>{},
    this.roomThemeId = RoomThemeIds.classicParty,
  });

  final String inviteUrl;
  final String roomId;
  final String playerId;
  final String playerToken;
  final DateTime joinedAtUtc;
  final bool isHost;
  final String roomSecret;
  final Map<String, dynamic>? configJson;
  final Map<String, int> savedScores;
  final String roomThemeId;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'inviteUrl': inviteUrl,
    'roomId': roomId,
    'playerId': playerId,
    'playerToken': playerToken,
    'joinedAtUtc': joinedAtUtc.toIso8601String(),
    if (isHost) 'isHost': true,
    if (roomSecret.isNotEmpty) 'roomSecret': roomSecret,
    if (configJson != null) 'configJson': configJson,
    if (savedScores.isNotEmpty) 'savedScores': savedScores,
    if (roomThemeId != RoomThemeIds.classicParty) 'roomThemeId': roomThemeId,
  };

  factory LastRoom.fromJson(Map<String, dynamic> json) {
    final rawScores = json['savedScores'];
    final scores = <String, int>{
      if (rawScores is Map<String, dynamic>)
        for (final entry in rawScores.entries)
          if (entry.value is num) entry.key: (entry.value as num).toInt(),
    };
    return LastRoom(
      inviteUrl: json['inviteUrl'] as String,
      roomId: json['roomId'] as String,
      playerId: (json['playerId'] as String?) ?? '',
      playerToken: (json['playerToken'] as String?) ?? '',
      joinedAtUtc:
          DateTime.tryParse(json['joinedAtUtc'] as String? ?? '')?.toUtc() ??
          DateTime.now().toUtc(),
      isHost: json['isHost'] as bool? ?? false,
      roomSecret: (json['roomSecret'] as String?) ?? '',
      configJson: json['configJson'] is Map<String, dynamic>
          ? Map<String, dynamic>.from(json['configJson'] as Map<String, dynamic>)
          : null,
      savedScores: scores,
      roomThemeId:
          RoomThemeId.fromWire(json['roomThemeId'] as String?).wireId,
    );
  }
}

class LastRoomRepository {
  LastRoomRepository({
    SharedPreferencesAsync? preferences,
    this.storageKey = kLastRoomStorageKey,
  }) : _prefs = preferences ?? SharedPreferencesAsync();

  /// The offline demo keeps its rooms in memory and never touches the
  /// platform preferences channel.
  LastRoomRepository.memory({this.storageKey = kLastRoomStorageKey})
    : _prefs = null;

  final SharedPreferencesAsync? _prefs;
  final String storageKey;
  LastRoom? _memory;

  Future<LastRoom?> load() async {
    final prefs = _prefs;
    if (prefs == null) return _memory;
    final raw = await prefs.getString(storageKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final parsed = jsonDecode(raw);
      if (parsed is! Map<String, dynamic>) return null;
      final room = LastRoom.fromJson(parsed);
      if (room.inviteUrl.isEmpty || room.roomId.isEmpty) return null;
      return room;
    } on Object {
      return null;
    }
  }

  Future<void> remember(LastRoom room) async {
    _memory = room;
    final prefs = _prefs;
    if (prefs != null) {
      await prefs.setString(storageKey, jsonEncode(room.toJson()));
    }
  }

  Future<void> forget() async {
    _memory = null;
    final prefs = _prefs;
    if (prefs != null) await prefs.remove(storageKey);
  }
}
