import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:whotook/core/audio/sound_effect.dart';
import 'package:whotook/core/diagnostics/bug_report_service.dart';
import 'package:whotook/core/media/photo_memory_cache.dart';
import 'package:whotook/core/media/photo_service.dart';
import 'package:whotook/core/models/models.dart';
import 'package:whotook/core/qr/invite_codec.dart';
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
  test('SoundboardGate enforces one room-wide 5s cooldown including remote triggers', () {
    var now = DateTime.utc(2026, 1, 1, 12, 0, 0);
    final gate = SoundboardGate(clock: () => now);

    expect(gate.cooldown, const Duration(seconds: 5));
    expect(gate.canPlay(), isTrue);
    expect(gate.tryPlay(), isTrue);
    expect(gate.canPlay(), isFalse);
    expect(gate.remaining(), const Duration(seconds: 5));

    now = now.add(const Duration(seconds: 5));
    expect(gate.canPlay(), isTrue);

    gate.record();
    expect(gate.canPlay(), isFalse);
    expect(gate.tryPlay(), isFalse);
    now = now.add(const Duration(seconds: 3));
    expect(gate.remaining(), const Duration(seconds: 2));
    now = now.add(const Duration(seconds: 2));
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

  test('temporary unhide overrides blocked MemeCard/MemeEntry and hidePhoto clears it', () {
    const card = MemeCard(
      id: 'card-1',
      photoId: 'photo-9',
      photoBase64: '',
      template: MemeTemplate.classic,
      topText: 'top',
      bottomText: 'bottom',
      snapY: 48,
      authorId: 'p-blocked',
      authorName: 'Bad',
      photoOwnerId: 'p-ok',
      photoOwnerName: 'Ok',
    );
    const entry = MemeEntry(
      id: 'card-1',
      authorId: 'p-blocked',
      authorName: 'Bad',
      photoId: 'photo-9',
      photoOwnerId: 'p-ok',
      photoOwnerName: 'Ok',
      template: MemeTemplate.classic,
      topText: 'top',
      bottomText: 'bottom',
      snapY: 48,
      upVotes: 1,
      mehVotes: 0,
      downVotes: 0,
      points: 100,
    );
    final blocked = const MatchUiState().copyWith(
      blockedPlayerIds: const <String>{'p-blocked'},
    );
    expect(blocked.isCardBlocked(card), isTrue);
    expect(blocked.isEntryBlocked(entry), isTrue);

    final tempShown = blocked.copyWith(
      temporarilyShownPhotoIds: const <String>{'card-1'},
    );
    expect(tempShown.isCardBlocked(card), isFalse);
    expect(tempShown.isEntryBlocked(entry), isFalse);

    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final coordinator = MatchCoordinator(
      photos: DevicePhotoLibraryService(),
      platformServices: false,
      includeOnlineTransport: false,
    );
    coordinator.showPhotoTemporarily('photo-9', cardId: 'card-1');
    expect(coordinator.state.isTemporarilyShown('photo-9'), isTrue);
    expect(coordinator.state.isTemporarilyShown('card-1'), isTrue);
    coordinator.hidePhoto('photo-9');
    expect(coordinator.state.isTemporarilyShown('photo-9'), isFalse);
    expect(coordinator.state.isPhotoHidden('photo-9'), isTrue);
    coordinator.dispose();
  });

  test('second extendGame after cancelExtension does not auto-commit on first submit', () {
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

    engine.extendGame(extraRounds: 2, extraPhotos: 2, windowMs: 15000);
    engine.submitExtensionPhotos('p0', _photos('p0', 2).map((p) => p.copyWith(photoId: 'ext1-${p.photoId}')).toList());
    expect(engine.phase, RoundPhase.extendPrompt);
    engine.cancelExtension();
    expect(engine.phase, RoundPhase.podium);
    expect(engine.player('p0')!.ready, isFalse);

    engine.extendGame(extraRounds: 2, extraPhotos: 2, windowMs: 15000);
    engine.submitExtensionPhotos('p0', _photos('p0', 2).map((p) => p.copyWith(photoId: 'ext2-${p.photoId}')).toList());
    expect(engine.phase, RoundPhase.extendPrompt);
    engine.submitExtensionPhotos('p1', _photos('p1', 2).map((p) => p.copyWith(photoId: 'ext2-${p.photoId}')).toList());
    expect(engine.phase, RoundPhase.extendPrompt);
    engine.submitExtensionPhotos('p2', _photos('p2', 2).map((p) => p.copyWith(photoId: 'ext2-${p.photoId}')).toList());
    expect(engine.phase, RoundPhase.countdown);
  });

  test('forceStartGame rolls back ready flags if startGame throws', () {
    final engine = HostGameEngine(
      config: MatchConfig(roundsK: 2, roundSeconds: 8),
      random: Random(11),
    );
    engine.addPlayer(id: 'p0', name: 'Host', isHost: true);
    engine.startPrepare();
    expect(engine.player('p0')!.ready, isFalse);

    expect(() => engine.forceStartGame(), throwsA(isA<EngineException>()));
    expect(engine.phase, RoundPhase.preparing);
    expect(engine.player('p0')!.ready, isFalse);
  });

  test('leaderboard tie-breaker matches buildPodiumAwards champion selection', () {
    final engine = _readyEngine(players: 2, roundsK: 2);
    final p0 = engine.player('p0')!
      ..score = 300
      ..correctCount = 1
      ..longestStreak = 1;
    final p1 = engine.player('p1')!
      ..score = 300
      ..correctCount = 2
      ..longestStreak = 2;

    final champion = engine
        .buildPodiumAwards()
        .firstWhere((a) => a.kind == MatchAwardKind.champion);
    expect(champion.playerId, 'p1');
    expect(engine.leaderboard.first.id, 'p1');

    final uiState = MatchUiState(players: <Player>[p0, p1]);
    expect(uiState.leaderboard.first.id, 'p1');
  });

  test('AppSettings.musicEnabled defaults to false', () {
    expect(const AppSettings().musicEnabled, isFalse);
    expect(AppSettings.fromJson(const <String, dynamic>{}).musicEnabled, isFalse);
  });

  test('ensureMemeAssignment unblocks a player reconnecting mid-round', () {
    final engine = HostGameEngine(
      config: const MatchConfig(
        mode: GameMode.makeItMeme,
        roundsK: 2,
        roundSeconds: 8,
      ),
      random: Random(7),
    );
    engine.addPlayer(id: 'p0', name: 'A', isHost: true);
    engine.addPlayer(id: 'p1', name: 'B');
    engine.addPlayer(id: 'p2', name: 'C');
    engine.startPrepare();
    final needed = engine.photosNeeded;
    for (final id in <String>['p0', 'p1', 'p2']) {
      engine.submitInitialPhotos(id, _photos(id, needed));
      engine.markReady(id);
    }
    engine.startGame();
    engine.player('p2')!.connected = false;
    engine.startRound();
    expect(engine.memeAssignmentFor('p2'), isNull);

    engine.player('p2')!.connected = true;
    final assigned = engine.ensureMemeAssignment('p2');
    expect(assigned, isNotNull);
    expect(engine.memeAssignmentFor('p2'), isNotNull);
  });

  test('submitMeme preserves promptIndex for Foto-Sabotage', () {
    final engine = HostGameEngine(
      config: const MatchConfig(
        mode: GameMode.photoSabotage,
        roundsK: 1,
        roundSeconds: 8,
      ),
      random: Random(19),
    );
    engine.addPlayer(id: 'p0', name: 'A', isHost: true);
    engine.addPlayer(id: 'p1', name: 'B');
    engine.startPrepare();
    final needed = engine.photosNeeded;
    for (final id in <String>['p0', 'p1']) {
      engine.submitInitialPhotos(id, _photos(id, needed));
      engine.markReady(id);
    }
    engine.startGame();
    engine.startRound();
    final assigned = engine.memeAssignmentFor('p0')!;
    expect(assigned.promptIndex, isNotNull);

    engine.submitMeme(
      playerId: 'p0',
      template: MemeTemplate.classic,
      topText: '',
      bottomText: '',
      snapY: 50,
      strokes: const <SabotageStroke>[
        SabotageStroke(
          colorIndex: 1,
          width: 0.01,
          points: <Offset>[Offset(0.2, 0.2), Offset(0.5, 0.5)],
        ),
      ],
    );
    engine.beginMemeVoting();
    final options = engine.memeOptions;
    expect(options, hasLength(1));
    expect(options.first.promptIndex, assigned.promptIndex);
  });

  test('PhotoMemoryCache evicts oldest entries past maxEntries', () {
    final cache = PhotoMemoryCache.instance;
    cache.clear();
    final bytes = Uint8List.fromList(<int>[1, 2, 3, 4]);
    for (var i = 0; i < PhotoMemoryCache.maxEntries + 10; i++) {
      cache.put('lru-$i', bytes);
    }
    expect(cache.hasPhoto('lru-0'), isFalse);
    expect(cache.hasPhoto('lru-9'), isFalse);
    expect(
      cache.hasPhoto('lru-${PhotoMemoryCache.maxEntries + 9}'),
      isTrue,
    );
    cache.clear();
  });

  test('compact v2 invite stays under 90 chars and parses legacy v1', () {
    const invite = InvitePayload(
      roomId: '6HTRHM',
      hostId: 'host',
      secret: 'SFRS0MrK3jKRnarB',
      signalingUrl: 'https://signal.whotook.party',
      hostName: 'laptop',
    );
    final v2Url = encodeInviteUrl(invite);
    expect(v2Url.length, lessThan(90));
    final parsedV2 = tryParseInvite(v2Url);
    expect(parsedV2.roomId, '6HTRHM');
    expect(parsedV2.secret, 'SFRS0MrK3jKRnarB');
    expect(parsedV2.hostName, 'laptop');

    final parsedV1 = tryParseInvite(encodeInviteUrlV1(invite));
    expect(parsedV1.roomId, '6HTRHM');
    expect(parsedV1.version, 1);
  });

  test('submitInitialPhotos allows overwrite before ready and plant targets drawn slice', () {
    final engine = HostGameEngine(
      config: const MatchConfig(roundsK: 4, roundSeconds: 8),
      random: Random(23),
      planterOverride: 'p0',
    );
    engine.addPlayer(id: 'p0', name: 'A', isHost: true);
    engine.addPlayer(id: 'p1', name: 'B');
    engine.startPrepare();
    final needed = engine.photosNeeded;
    final firstSet = _photos('p0', needed);
    final rerolledSet = List<PhotoCandidate>.generate(
      needed,
      (i) => PhotoCandidate(
        photoId: 'reroll-p0-$i',
        localAssetId: 'reroll-asset-$i',
        ownerId: 'p0',
      ),
    );
    engine.submitInitialPhotos('p0', firstSet);
    engine.submitInitialPhotos('p0', rerolledSet);
    engine.markReady('p0');
    engine.plantSecretPhoto(
      'p0',
      const PhotoCandidate(
        photoId: 'secret-99',
        localAssetId: 'secret-asset-99',
        ownerId: 'p0',
      ),
    );
    engine.submitInitialPhotos('p1', _photos('p1', needed));
    engine.markReady('p1');
    engine.startGame();

    final p0Rounds = <String>[];
    for (var i = 0; i < 4; i++) {
      final entry = engine.startRound();
      if (entry.ownerId == 'p0') p0Rounds.add(entry.photo.photoId);
      engine.finishRound();
      if (i < 3) engine.advanceAfterReveal();
    }
    expect(p0Rounds.any((id) => id.startsWith('planted-secret-99-')), isTrue);
  });

  test('commitExtension recycles used photos so deck length matches total rounds', () {
    final engine = _readyEngine(players: 2, roundsK: 2);
    engine.startGame();
    for (var i = 0; i < 2; i++) {
      engine.startRound();
      engine.finishRound();
      engine.advanceAfterReveal();
    }
    engine.extendGame(extraRounds: 5, extraPhotos: 1);
    engine.submitExtensionPhotos('p0', <PhotoCandidate>[
      const PhotoCandidate(
        photoId: 'ext-p0-0',
        localAssetId: 'ext-a-p0-0',
        ownerId: 'p0',
      ),
    ]);
    engine.submitExtensionPhotos('p1', <PhotoCandidate>[
      const PhotoCandidate(
        photoId: 'ext-p1-0',
        localAssetId: 'ext-a-p1-0',
        ownerId: 'p1',
      ),
    ]);
    expect(engine.phase, RoundPhase.countdown);
    expect(engine.totalRounds, 7);
    var played = 0;
    while (engine.phase == RoundPhase.countdown) {
      engine.startRound();
      engine.finishRound();
      played += 1;
      if (engine.currentRound < engine.totalRounds) {
        engine.advanceAfterReveal();
      } else {
        break;
      }
    }
    expect(played, 5);
  });

  test('PhotoMemoryCache.providerFor refreshes LRU recency', () {
    final cache = PhotoMemoryCache.instance;
    cache.clear();
    final bytes = Uint8List.fromList(<int>[5, 6, 7, 8]);
    for (var i = 0; i < PhotoMemoryCache.maxEntries; i++) {
      cache.put('p-$i', bytes);
    }
    // Touch oldest entry via providerFor so it moves to MRU.
    expect(cache.providerFor('p-0'), isNotNull);
    cache.put('p-new', bytes);
    expect(cache.hasPhoto('p-0'), isTrue);
    expect(cache.hasPhoto('p-1'), isFalse);
    cache.clear();
  });
}
