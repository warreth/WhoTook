import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:whotook/core/audio/sound_effect.dart';
import 'package:whotook/core/diagnostics/bug_report_service.dart';
import 'package:whotook/core/models/models.dart';
import 'package:whotook/core/storage/profile_stats_service.dart';
import 'package:whotook/engine/host_game_engine.dart';
import 'package:whotook/state/match_coordinator.dart';

List<PhotoCandidate> _photos(String ownerId, int count) =>
    List<PhotoCandidate>.generate(
      count,
      (i) => PhotoCandidate(
        photoId: 'p-$ownerId-$i',
        localAssetId: 'asset-$ownerId-$i',
        ownerId: ownerId,
      ),
    );

HostGameEngine _readyEngine({int players = 3, int roundsK = 2}) {
  final engine = HostGameEngine(
    config: MatchConfig(roundsK: roundsK, roundSeconds: 8),
    random: Random(11),
  );
  for (var i = 0; i < players; i++) {
    engine.addPlayer(id: 'p$i', name: 'Player $i', isHost: i == 0);
  }
  engine.startPrepare();
  final needed = engine.photosNeeded;
  for (var i = 0; i < players; i++) {
    engine.submitInitialPhotos('p$i', _photos('p$i', needed));
    engine.markReady('p$i');
  }
  return engine;
}

void main() {
  test('SoundboardGate enforces one room-wide 3s cooldown including remote triggers', () {
    var now = DateTime.utc(2026, 1, 1, 12, 0, 0);
    final gate = SoundboardGate(
      cooldown: const Duration(seconds: 3),
      clock: () => now,
    );

    expect(gate.canPlay(), isTrue);
    expect(gate.tryPlay(), isTrue);
    expect(gate.canPlay(), isFalse);
    expect(gate.remaining(), const Duration(seconds: 3));

    now = now.add(const Duration(seconds: 3));
    expect(gate.canPlay(), isTrue);

    gate.record();
    expect(gate.canPlay(), isFalse);
    expect(gate.tryPlay(), isFalse);
    now = now.add(const Duration(seconds: 2));
    expect(gate.remaining(), const Duration(seconds: 1));
    now = now.add(const Duration(seconds: 1));
    expect(gate.canPlay(), isTrue);
  });

  test('nobodyGuessed is false when the owner guesses their own photo correctly', () {
    final engine = _readyEngine(players: 3, roundsK: 2);
    engine.startGame();
    final entry = engine.startRound();
    final others = engine.players
        .map((p) => p.id)
        .where((id) => id != entry.ownerId)
        .toList();

    engine.submitGuess(entry.ownerId, entry.ownerId, 500);
    engine.submitGuess(others[0], others[1], 700);
    engine.submitGuess(others[1], others[0], 800);

    final reveal = engine.finishRound();
    expect(reveal.nobodyGuessed, isFalse);
  });

  test('cancelExtension restores roundsK and returns phase to podium', () {
    final engine = _readyEngine(players: 3, roundsK: 2);
    engine.startGame();
    while (engine.phase == RoundPhase.countdown) {
      final entry = engine.startRound();
      for (final player in engine.players) {
        engine.submitGuess(player.id, entry.ownerId, 1000);
      }
      engine.finishRound();
      engine.advanceAfterReveal();
    }
    expect(engine.phase, RoundPhase.podium);
    final originalRounds = engine.config.roundsK;

    engine.extendGame(extraRounds: 5);
    expect(engine.phase, RoundPhase.extendPrompt);
    expect(engine.roundsK, originalRounds + 5);

    engine.cancelExtension();
    expect(engine.phase, RoundPhase.podium);
    expect(engine.roundsK, originalRounds);
    expect(engine.totalRounds, originalRounds);
  });

  test('BugReportService.hasLoggedIssues reacts only to logged errors or warnings', () {
    final service = BugReportService.instance;
    service.clearForTest();
    expect(service.hasLoggedIssues, isFalse);

    service.record('UI', 'opened settings screen');
    expect(service.hasLoggedIssues, isFalse);

    service.record('ERROR', 'connection dropped unexpectedly');
    expect(service.hasLoggedIssues, isTrue);

    service.clearForTest();
    expect(service.hasLoggedIssues, isFalse);
  });

  test('ProfileStats.toJson/fromJson round-trips stats and unlocked badges', () {
    const stats = ProfileStats(
      gamesPlayed: 4,
      wins: 2,
      bestScore: 1520,
      fastestGuessMs: 1180,
      longestStreak: 5,
      mostFooled: 3,
      crowdFavoriteWins: 1,
      unlockedBadges: <String>{'champion', 'quickestDraw', 'unstoppable'},
    );
    final restored = ProfileStats.fromJson(stats.toJson());
    expect(restored.gamesPlayed, 4);
    expect(restored.wins, 2);
    expect(restored.bestScore, 1520);
    expect(restored.fastestGuessMs, 1180);
    expect(restored.longestStreak, 5);
    expect(restored.mostFooled, 3);
    expect(restored.crowdFavoriteWins, 1);
    expect(
      restored.unlockedBadges,
      equals(<String>{'champion', 'quickestDraw', 'unstoppable'}),
    );
  });

  test('temporarilyShownPhotoIds overrides hidden state without unblocking globally', () {
    final hidden = const MatchUiState().copyWith(
      hiddenPhotoIds: const <String>{'photo-1'},
    );
    expect(hidden.isPhotoHidden('photo-1'), isTrue);

    final shown = hidden.copyWith(
      temporarilyShownPhotoIds: const <String>{'photo-1'},
    );
    expect(shown.isPhotoHidden('photo-1'), isFalse);
    expect(shown.hiddenPhotoIds, contains('photo-1'));
  });
}
