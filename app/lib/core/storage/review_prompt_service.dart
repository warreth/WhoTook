import 'package:shared_preferences/shared_preferences.dart';

import '../constants.dart';
import '../distribution.dart';

/// Tracks completed matches and decides whether to show a gentle, one-per-
/// version App Store / Play Store review prompt on the Podium.
/// Strictly disabled on FFOSS/direct builds and never shown during active play.
class ReviewPromptService {
  ReviewPromptService._();

  static final ReviewPromptService instance = ReviewPromptService._();

  static const String _kMatchesCompletedKey = 'review_prompt.completed_matches';
  static const String _kLastPromptedVersionKey = 'review_prompt.last_version';
  static const int minMatchesBeforePrompt = 3;

  Future<int> recordCompletedMatch() async {
    try {
      final prefs = SharedPreferencesAsync();
      final current = await prefs.getInt(_kMatchesCompletedKey) ?? 0;
      final next = current + 1;
      await prefs.setInt(_kMatchesCompletedKey, next);
      return next;
    } on Object {
      return 0;
    }
  }

  Future<bool> shouldShowPrompt({required bool isDemo}) async {
    if (isDemo || !isStoreEnvironment) return false;
    try {
      final prefs = SharedPreferencesAsync();
      final lastVersion = await prefs.getString(_kLastPromptedVersionKey);
      if (lastVersion == kAppVersion) return false;
      final completed = await prefs.getInt(_kMatchesCompletedKey) ?? 0;
      return completed >= minMatchesBeforePrompt;
    } on Object {
      return false;
    }
  }

  Future<void> markPrompted() async {
    try {
      final prefs = SharedPreferencesAsync();
      await prefs.setString(_kLastPromptedVersionKey, kAppVersion);
    } on Object {
      // Optional UX nicety; never fail the podium.
    }
  }
}
