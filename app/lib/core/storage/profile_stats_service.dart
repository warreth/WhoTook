import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Persisted local personal bests and trophy badges (stored strictly on this
/// device, zero server profile or account).
class ProfileStats {
  const ProfileStats({
    this.gamesPlayed = 0,
    this.wins = 0,
    this.bestScore = 0,
    this.fastestGuessMs,
    this.longestStreak = 0,
    this.mostFooled = 0,
    this.crowdFavoriteWins = 0,
    this.unlockedBadges = const <String>{},
  });

  final int gamesPlayed;
  final int wins;
  final int bestScore;
  final int? fastestGuessMs;
  final int longestStreak;
  final int mostFooled;
  final int crowdFavoriteWins;
  final Set<String> unlockedBadges;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'gamesPlayed': gamesPlayed,
    'wins': wins,
    'bestScore': bestScore,
    'fastestGuessMs': fastestGuessMs,
    'longestStreak': longestStreak,
    'mostFooled': mostFooled,
    'crowdFavoriteWins': crowdFavoriteWins,
    'unlockedBadges': unlockedBadges.toList()..sort(),
  };

  factory ProfileStats.fromJson(Map<String, dynamic> json) => ProfileStats(
    gamesPlayed: (json['gamesPlayed'] as int?) ?? 0,
    wins: (json['wins'] as int?) ?? 0,
    bestScore: (json['bestScore'] as int?) ?? 0,
    fastestGuessMs: json['fastestGuessMs'] as int?,
    longestStreak: (json['longestStreak'] as int?) ?? 0,
    mostFooled: (json['mostFooled'] as int?) ?? 0,
    crowdFavoriteWins: (json['crowdFavoriteWins'] as int?) ?? 0,
    unlockedBadges:
        ((json['unlockedBadges'] as List<dynamic>?) ?? const <dynamic>[])
            .cast<String>()
            .toSet(),
  );
}

class ProfileStatsService {
  ProfileStatsService({SharedPreferencesAsync? prefs})
    : _prefs = prefs ?? SharedPreferencesAsync();

  static final ProfileStatsService instance = ProfileStatsService();
  static const String _storageKey = 'whotook.profile_stats.v1';

  final SharedPreferencesAsync _prefs;

  Future<ProfileStats> load() async {
    try {
      final raw = await _prefs.getString(_storageKey);
      if (raw == null || raw.isEmpty) return const ProfileStats();
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return const ProfileStats();
      return ProfileStats.fromJson(decoded);
    } on Object {
      return const ProfileStats();
    }
  }

  Future<ProfileStats> recordMatch({
    required bool won,
    required int score,
    int? fastestGuessMs,
    int longestStreak = 0,
    int fooled = 0,
    bool crowdFavorite = false,
    Iterable<String> earnedBadges = const <String>[],
  }) async {
    final current = await load();
    final nextFastest = switch ((current.fastestGuessMs, fastestGuessMs)) {
      (null, final int ms) => ms > 0 ? ms : null,
      (final int prev, final int ms) => ms > 0 && ms < prev ? ms : prev,
      (final int prev, null) => prev,
      (null, null) => null,
    };
    final badges = <String>{...current.unlockedBadges, ...earnedBadges};
    if (won) badges.add('champion');
    if (crowdFavorite) badges.add('crowdFavorite');
    if (longestStreak >= 3) badges.add('unstoppable');
    if (fooled >= 2) badges.add('masterOfMystery');
    if (nextFastest != null && nextFastest <= 2500) badges.add('quickestDraw');

    final updated = ProfileStats(
      gamesPlayed: current.gamesPlayed + 1,
      wins: current.wins + (won ? 1 : 0),
      bestScore: score > current.bestScore ? score : current.bestScore,
      fastestGuessMs: nextFastest,
      longestStreak: longestStreak > current.longestStreak
          ? longestStreak
          : current.longestStreak,
      mostFooled: fooled > current.mostFooled ? fooled : current.mostFooled,
      crowdFavoriteWins:
          current.crowdFavoriteWins + (crowdFavorite ? 1 : 0),
      unlockedBadges: badges,
    );
    try {
      await _prefs.setString(_storageKey, jsonEncode(updated.toJson()));
    } on Object {
      // Ignore storage errors on restricted test harnesses.
    }
    return updated;
  }
}
