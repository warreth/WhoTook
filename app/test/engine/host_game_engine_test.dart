import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:whotook/core/models/models.dart';
import 'package:whotook/engine/host_game_engine.dart';
import 'package:whotook/features/caption_match/caption_prompts.dart';

class _FakeClock {
  DateTime now = DateTime.utc(2026, 1, 1, 20);
  DateTime call() => now;
  void advance(int ms) => now = now.add(Duration(milliseconds: ms));
}

List<PhotoCandidate> photos(
  String ownerId,
  int count, {
  String prefix = 'p',
  bool dated = false,
}) => List<PhotoCandidate>.generate(
  count,
  (i) => PhotoCandidate(
    photoId: '$prefix-$ownerId-$i',
    localAssetId: 'asset-$ownerId-$i',
    ownerId: ownerId,
    capturedYear: dated ? 2015 + (i % 6) : null,
    capturedMonth: dated ? 1 + ((i * 3) % 12) : null,
  ),
);

/// Lobby with [count] players and a config, all prepped and ready.
HostGameEngine readyEngine({
  int players = 4,
  int roundsK = 10,
  int roundSeconds = 8,
  int seed = 7,
  int? photosPerPlayer,
  GameMode mode = GameMode.classic,
  bool datedPhotos = false,
  Set<GameMode> enabledMixedModes = MatchConfig.coreMixedModes,
  CaptionSpice captionSpice = CaptionSpice.party,
}) {
  final engine = HostGameEngine(
    config: MatchConfig(
      roundsK: roundsK,
      roundSeconds: roundSeconds,
      mode: mode,
      enabledMixedModes: enabledMixedModes,
      captionSpice: captionSpice,
    ),
    random: Random(seed),
    planterOverride: 'p0',
  );
  for (var i = 0; i < players; i++) {
    engine.addPlayer(id: 'p$i', name: 'Player $i', isHost: i == 0);
  }
  engine.startPrepare();
  final perPlayer = photosPerPlayer ?? engine.photosNeeded;
  for (var i = 0; i < players; i++) {
    engine.submitInitialPhotos(
      'p$i',
      photos('p$i', perPlayer, dated: datedPhotos),
    );
    engine.markReady('p$i');
  }
  return engine;
}

/// Plays every round of the current deck with correct opponent guesses at
/// [elapsedMs] and own-photo taps by the owner.
void playAllCorrect(HostGameEngine engine, {int elapsedMs = 2000}) {
  while (engine.phase == RoundPhase.countdown) {
    final entry = engine.startRound();
    for (final player in engine.players) {
      final guess = player.id == entry.ownerId ? entry.ownerId : entry.ownerId;
      engine.submitGuess(player.id, guess, elapsedMs);
    }
    engine.finishRound();
    engine.advanceAfterReveal();
  }
}

void main() {
  group('lobby and preparation', () {
    test('photosNeeded keeps a six-photo floor and a twelve-photo cap', () {
      expect(HostGameEngine.computePhotosNeeded(10, 4), 6);
      expect(HostGameEngine.computePhotosNeeded(10, 3), 6);
      expect(HostGameEngine.computePhotosNeeded(2, 6), 6);
      expect(HostGameEngine.computePhotosNeeded(20, 2), 10);
      expect(HostGameEngine.computePhotosNeeded(10, 0), 6);
      expect(
        HostGameEngine.computePhotosNeeded(10, 4, mode: GameMode.mixedParty),
        12,
      );
      expect(
        HostGameEngine.computePhotosNeeded(15, 4, mode: GameMode.mixedParty),
        12,
      );
      expect(
        HostGameEngine.computePhotosNeeded(
          10,
          4,
          mode: GameMode.mixedParty,
          enabledMixedModes: <GameMode>{GameMode.classic, GameMode.makeItMeme},
        ),
        12,
      );
      expect(
        HostGameEngine.computePhotosNeeded(5, 4, mode: GameMode.makeItMeme),
        12,
      );
    });

    test('forceStartGame bypasses a lost ready packet', () {
      final engine = HostGameEngine(
        config: const MatchConfig(roundsK: 3),
        random: Random(7),
      );
      engine.addPlayer(id: 'p0', name: 'P0', isHost: true);
      engine.addPlayer(id: 'p1', name: 'P1');
      engine.startPrepare();
      engine.submitInitialPhotos('p0', photos('p0', 6));
      engine.submitInitialPhotos('p1', photos('p1', 6));
      engine.markReady('p0');
      expect(engine.startGame, throwsA(isA<EngineException>()));
      engine.forceStartGame();
      expect(engine.phase, RoundPhase.countdown);
      expect(engine.deck, isNotEmpty);
    });

    test('startPrepare exposes photosNeeded to the clients', () {
      final engine = HostGameEngine(config: const MatchConfig(roundsK: 10));
      for (var i = 0; i < 4; i++) {
        engine.addPlayer(id: 'p$i', name: 'P$i');
      }
      engine.startPrepare();
      expect(engine.phase, RoundPhase.preparing);
      expect(engine.photosNeeded, 6);
    });

    test('cannot start the match before every player is ready', () {
      final engine = HostGameEngine();
      engine.addPlayer(id: 'a', name: 'A');
      engine.addPlayer(id: 'b', name: 'B');
      engine.startPrepare();
      engine.submitInitialPhotos('a', photos('a', 3));
      engine.submitInitialPhotos('b', photos('b', 3));
      engine.markReady('a');
      expect(
        () => engine.startGame(),
        throwsA(
          isA<EngineException>().having(
            (e) => e.code,
            'code',
            'players_not_ready',
          ),
        ),
      );
      engine.markReady('b');
      engine.startGame();
      expect(engine.phase, RoundPhase.countdown);
    });

    test('rejects photos owned by someone else', () {
      final engine = HostGameEngine();
      engine.addPlayer(id: 'a', name: 'A');
      engine.addPlayer(id: 'b', name: 'B');
      engine.startPrepare();
      expect(
        () => engine.submitInitialPhotos('a', photos('b', 3)),
        throwsA(
          isA<EngineException>().having((e) => e.code, 'code', 'wrong_owner'),
        ),
      );
    });

    test('seeded engines build identical decks', () {
      final a = readyEngine(seed: 42);
      final b = readyEngine(seed: 42);
      a.startGame();
      b.startGame();
      expect(
        a.deck.map((e) => e.photo.photoId).toList(),
        b.deck.map((e) => e.photo.photoId).toList(),
      );
    });
  });

  group('balanced round-robin deck', () {
    for (final playerCount in <int>[2, 3, 4, 5, 6]) {
      test(
        'no player gets a 2nd photo before everyone has a 1st ($playerCount players)',
        () {
          final engine = readyEngine(
            players: playerCount,
            roundsK: 20,
            seed: 3,
          );
          engine.startGame();
          final deck = engine.deck;
          expect(deck.length, 20);

          final counts = <String, int>{};
          for (final entry in deck) {
            // The invariant: before this entry, every player must have the same
            // number of appearances, or this player must be one behind.
            final minCount = counts.values.isEmpty
                ? 0
                : counts.values.reduce(min);
            final own = counts[entry.ownerId] ?? 0;
            expect(
              own,
              lessThanOrEqualTo(minCount + 1),
              reason: 'round ${entry.roundNumber} broke the round-robin order',
            );
            counts[entry.ownerId] = own + 1;
          }
        },
      );
    }

    test('every player appears exactly once per cycle for K = n * cycles', () {
      final engine = readyEngine(players: 4, roundsK: 12, seed: 11);
      engine.startGame();
      final deck = engine.deck;
      for (var cycle = 0; cycle < 3; cycle++) {
        final owners = deck
            .skip(cycle * 4)
            .take(4)
            .map((e) => e.ownerId)
            .toSet();
        expect(owners, <String>{'p0', 'p1', 'p2', 'p3'});
      }
    });

    test('cycle boundaries never repeat the owner back to back (n > 2)', () {
      for (var seed = 0; seed < 40; seed++) {
        final engine = readyEngine(players: 4, roundsK: 16, seed: seed);
        engine.startGame();
        final deck = engine.deck;
        for (var i = 1; i < deck.length; i++) {
          expect(
            deck[i].ownerId,
            isNot(deck[i - 1].ownerId),
            reason: 'seed $seed repeated ${deck[i].ownerId} at round ${i + 1}',
          );
        }
      }
    });

    test('a player never sees their own photo twice in a row', () {
      final engine = readyEngine(players: 3, roundsK: 9, seed: 5);
      engine.startGame();
      final seen = <String, List<String>>{};
      for (final entry in engine.deck) {
        seen
            .putIfAbsent(entry.ownerId, () => <String>[])
            .add(entry.photo.photoId);
      }
      for (final ids in seen.values) {
        expect(ids.toSet().length, ids.length);
      }
    });

    test('deck draws distinct photos per owner', () {
      final engine = readyEngine(players: 4, roundsK: 12, seed: 9);
      engine.startGame();
      final byOwner = <String, List<String>>{};
      for (final entry in engine.deck) {
        byOwner
            .putIfAbsent(entry.ownerId, () => <String>[])
            .add(entry.photo.photoId);
      }
      for (final ids in byOwner.values) {
        expect(ids.toSet().length, ids.length);
      }
    });
  });

  group('Caption This', () {
    test('keeps captions anonymous and pays the vote winners', () {
      final engine = readyEngine(
        players: 3,
        roundsK: 3,
        photosPerPlayer: 3,
        mode: GameMode.captionThis,
      );
      engine.startGame();
      final entry = engine.startRound();
      expect(entry.mode, GameMode.captionThis);
      expect(engine.phase, RoundPhase.captionWriting);

      engine.submitCaption('p0', 'the first one');
      engine.submitCaption('p1', 'the funny one');
      engine.submitCaption('p2', 'the quiet one');
      expect(engine.allCaptionsSubmitted, isTrue);
      engine.beginCaptionVoting();
      expect(engine.phase, RoundPhase.captionVoting);
      expect(engine.captionOptions, hasLength(3));

      final p0Caption = engine.captionIdFor('p0')!;
      final p1Caption = engine.captionIdFor('p1')!;
      expect(
        () => engine.submitCaptionVote('p0', p0Caption),
        throwsA(
          isA<EngineException>().having((e) => e.code, 'code', 'own_caption'),
        ),
      );
      engine.submitCaptionVote('p0', p1Caption);
      engine.submitCaptionVote('p1', p0Caption);
      engine.submitCaptionVote('p2', p1Caption);
      expect(engine.allCaptionVotesSubmitted, isTrue);

      final reveal = engine.finishCaptionRound();
      expect(engine.phase, RoundPhase.captionReveal);
      expect(reveal.entries.first.authorId, 'p1');
      expect(reveal.entries.first.votes, 2);
      expect(reveal.entries.first.points, 25);
      expect(reveal.winnerIds, <String>[p1Caption]);
      expect(engine.player('p1')!.score, 25);
      expect(engine.player('p0')!.score, 10);
      expect(engine.player('p2')!.score, 0);
      final before = engine.player('p1')!.score;
      engine.advanceAfterReveal();
      expect(engine.phase, RoundPhase.countdown);
      expect(engine.player('p1')!.score, before);
    });
  });

  group('Time Traveler', () {
    test('scores by month distance and crowns the closest and furthest', () {
      final engine = readyEngine(
        players: 3,
        roundsK: 3,
        photosPerPlayer: 3,
        mode: GameMode.timeTraveler,
        datedPhotos: true,
      );
      engine.startGame();
      final entry = engine.startRound();
      expect(entry.mode, GameMode.timeTraveler);
      expect(engine.phase, RoundPhase.timelineGuessing);
      final actualYear = entry.photo.capturedYear!;
      final actualMonth = entry.photo.capturedMonth!;
      final others = engine.players
          .where((player) => player.id != entry.ownerId)
          .toList();
      final exact = others.first;
      final far = others.last;
      if (exact.id == far.id) {
        return;
      }
      engine.submitTimelineGuess(
        playerId: exact.id,
        year: actualYear,
        month: actualMonth,
        elapsedMs: 1000,
      );
      final farDate = DateTime(actualYear - 3, actualMonth, 1);
      engine.submitTimelineGuess(
        playerId: far.id,
        year: farDate.year,
        month: farDate.month,
        elapsedMs: 9000,
      );
      engine.submitTimelineGuess(
        playerId: entry.ownerId,
        year: actualYear,
        month: actualMonth,
        elapsedMs: 2000,
      );
      expect(engine.allTimelineGuessed, isTrue);

      final reveal = engine.finishTimelineRound(durationMs: 30000);
      expect(engine.phase, RoundPhase.timelineReveal);
      expect(reveal.actualYear, actualYear);
      expect(reveal.actualMonth, actualMonth);
      expect(reveal.closestId, exact.id);
      expect(reveal.furthestId, far.id);
      final exactEntry = reveal.entries.firstWhere(
        (item) => item.playerId == exact.id,
      );
      final farEntry = reveal.entries.firstWhere(
        (item) => item.playerId == far.id,
      );
      final ownerEntry = reveal.entries.firstWhere(
        (item) => item.playerId == entry.ownerId,
      );
      expect(exactEntry.monthsOff, 0);
      expect(exactEntry.points, greaterThan(farEntry.points));
      expect(farEntry.monthsOff, 36);
      expect(ownerEntry.isOwner, isTrue);
      // The owner guesses their own photo and scores like everyone else:
      // 20 accuracy + 5 speed - round(5 * 2000 / 30000) = 25 (round = 0).
      expect(ownerEntry.monthsOff, 0);
      expect(ownerEntry.points, 25);
      expect(reveal.scoreDeltas[entry.ownerId], 25);
    });
    test('the owner has to answer before the round closes', () {
      final engine = readyEngine(
        players: 3,
        roundsK: 3,
        photosPerPlayer: 3,
        mode: GameMode.timeTraveler,
        datedPhotos: true,
      );
      engine.startGame();
      final entry = engine.startRound();
      final ownerId = entry.ownerId;
      final actualYear = entry.photo.capturedYear!;
      final actualMonth = entry.photo.capturedMonth!;
      for (final player in engine.players) {
        if (player.id == ownerId) continue;
        engine.submitTimelineGuess(
          playerId: player.id,
          year: actualYear,
          month: actualMonth,
          elapsedMs: 1000,
        );
      }
      expect(engine.allTimelineGuessed, isFalse);
      engine.submitTimelineGuess(
        playerId: ownerId,
        year: actualYear,
        month: actualMonth,
        elapsedMs: 1500,
      );
      expect(engine.allTimelineGuessed, isTrue);
    });
  });

  group('Mixed Party', () {
    test('balances every mode and never repeats a neighbour', () {
      final engine = readyEngine(
        players: 3,
        roundsK: 6,
        mode: GameMode.mixedParty,
        datedPhotos: false,
      );
      engine.startGame();
      final modes = engine.deck.map((entry) => entry.mode).toList();
      expect(modes, hasLength(6));
      expect(modes.toSet(), hasLength(5));
      expect(modes.where((m) => m == GameMode.classic), hasLength(2));
      expect(modes.where((m) => m == GameMode.zoomOut), hasLength(1));
      expect(modes.where((m) => m == GameMode.makeItMeme), hasLength(1));
      expect(modes.where((m) => m == GameMode.photoSabotage), hasLength(1));
      expect(modes.where((m) => m == GameMode.captionMatch), hasLength(1));
      for (var i = 1; i < modes.length; i++) {
        expect(modes[i], isNot(modes[i - 1]));
      }
    });

    test('10 rounds give every core mode two turns', () {
      final engine = readyEngine(
        players: 4,
        roundsK: 10,
        mode: GameMode.mixedParty,
        datedPhotos: false,
      );
      engine.startGame();
      final modes = engine.deck.map((entry) => entry.mode).toList();
      expect(modes, hasLength(10));
      for (final mode in MatchConfig.coreMixedModes) {
        expect(modes.where((m) => m == mode), hasLength(2));
      }
      expect(modes.where((m) => m == GameMode.timeTraveler), isEmpty);
      for (var i = 1; i < modes.length; i++) {
        expect(modes[i], isNot(modes[i - 1]));
      }
    });

    test('only the enabled mixed modes are dealt', () {
      final engine = readyEngine(
        players: 4,
        roundsK: 10,
        mode: GameMode.mixedParty,
        datedPhotos: false,
        enabledMixedModes: <GameMode>{GameMode.classic, GameMode.makeItMeme},
      );
      engine.startGame();
      final modes = engine.deck.map((entry) => entry.mode).toList();
      expect(modes.toSet(), <GameMode>{GameMode.classic, GameMode.makeItMeme});
      expect(modes.where((m) => m == GameMode.classic), hasLength(5));
      expect(modes.where((m) => m == GameMode.makeItMeme), hasLength(5));
      for (var i = 1; i < modes.length; i++) {
        expect(modes[i], isNot(modes[i - 1]));
      }
    });

    test('the host can change the enabled modes only in the lobby', () {
      final engine = HostGameEngine(
        config: const MatchConfig(roundsK: 6, mode: GameMode.mixedParty),
        random: Random(3),
      );
      engine.addPlayer(id: 'p0', name: 'Player 0', isHost: true);
      engine.addPlayer(id: 'p1', name: 'Player 1');
      expect(
        () => engine.setMixedModes(<GameMode>{GameMode.classic}),
        throwsA(
          isA<EngineException>().having(
            (e) => e.code,
            'code',
            'invalid_mixed_modes',
          ),
        ),
      );
      engine.setMixedModes(<GameMode>{GameMode.classic, GameMode.zoomOut});
      expect(engine.config.enabledMixedModes, <GameMode>{
        GameMode.classic,
        GameMode.zoomOut,
      });

      final prepared = readyEngine(
        players: 3,
        roundsK: 6,
        mode: GameMode.mixedParty,
        datedPhotos: false,
        enabledMixedModes: <GameMode>{GameMode.classic, GameMode.zoomOut},
      );
      prepared.startGame();
      final modes = prepared.deck.map((entry) => entry.mode).toSet();
      expect(modes, <GameMode>{GameMode.classic, GameMode.zoomOut});
    });

    test('a match never draws the same photo twice', () {
      final engine = readyEngine(
        players: 4,
        roundsK: 10,
        mode: GameMode.classic,
        datedPhotos: true,
      );
      engine.startGame();
      final ids = engine.deck.map((entry) => entry.photo.photoId).toList();
      expect(ids.toSet(), hasLength(ids.length));
      expect(engine.usedPhotoIds.length, ids.length);
    });
  });

  test('a meme deal is unique and only submitting marks a photo used', () {
    final engine = readyEngine(
      players: 4,
      roundsK: 3,
      mode: GameMode.makeItMeme,
      photosPerPlayer: 8,
    );
    engine.startGame();
    final deckIds = engine.deck.map((entry) => entry.photo.photoId).toSet();
    expect(engine.usedPhotoIds, containsAll(deckIds));
    engine.startRound();
    final assigned = <String>{
      for (final player in engine.players)
        engine.memeAssignmentFor(player.id)!.photoId,
    };
    expect(assigned, hasLength(4));
    expect(assigned.intersection(deckIds), isEmpty);
    expect(engine.usedPhotoIds.intersection(assigned), isEmpty);

    final first = engine.players.first;
    final before = engine.memeAssignmentFor(first.id)!.photoId;
    final swapped = engine.swapMemePhoto(first.id);
    expect(swapped.photoId, isNot(before));
    expect(engine.usedPhotoIds, isNot(contains(before)));
    expect(engine.memeSwapsLeft(first.id), 4);
  });

  test('rapid swaps keep every held photo unique', () {
    final engine = readyEngine(
      players: 6,
      roundsK: 2,
      mode: GameMode.makeItMeme,
      photosPerPlayer: 8,
    );
    engine.startGame();
    engine.startRound();
    for (var swap = 0; swap < 5; swap++) {
      for (final player in engine.players) {
        engine.swapMemePhoto(player.id);
        final held = <String>{
          for (final other in engine.players)
            engine.memeAssignmentFor(other.id)!.photoId,
        };
        expect(held, hasLength(engine.players.length));
      }
    }
    for (final player in engine.players) {
      expect(engine.memeSwapsLeft(player.id), 0);
    }
  });

  test('10+ heavy swap rounds never run out of photos', () {
    final engine = readyEngine(
      players: 4,
      roundsK: 12,
      mode: GameMode.makeItMeme,
      photosPerPlayer: 8,
    );
    engine.startGame();
    for (var round = 0; round < 12; round++) {
      engine.startRound();
      for (var swap = 0; swap < 5; swap++) {
        for (final player in engine.players) {
          engine.swapMemePhoto(player.id);
        }
      }
      final held = <String>{
        for (final player in engine.players)
          engine.memeAssignmentFor(player.id)!.photoId,
      };
      expect(held, hasLength(4));
      for (final player in engine.players) {
        engine.submitMeme(
          playerId: player.id,
          template: MemeTemplate.classic,
          topText: 'round $round ${player.id}',
          bottomText: '',
          snapY: 48,
        );
      }
      engine.finishMemeRound();
      engine.advanceAfterReveal();
    }
    expect(engine.phase, RoundPhase.podium);
  });

  test('swaps reset to five at the start of every meme round', () {
    final engine = readyEngine(
      players: 3,
      roundsK: 2,
      mode: GameMode.makeItMeme,
      photosPerPlayer: 8,
    );
    engine.startGame();
    engine.startRound();
    for (final player in engine.players) {
      engine.swapMemePhoto(player.id);
      engine.submitMeme(
        playerId: player.id,
        template: MemeTemplate.classic,
        topText: 'one',
        bottomText: '',
        snapY: 48,
      );
    }
    engine.finishMemeRound();
    engine.advanceAfterReveal();
    engine.startRound();
    for (final player in engine.players) {
      expect(engine.memeSwapsLeft(player.id), 5);
    }
  });

  group('scoring', () {
    test('opponent correct guess: 10 + floor(5 * remaining / total)', () {
      final engine = readyEngine(players: 2, roundsK: 2, roundSeconds: 8);
      engine.startGame();
      final entry = engine.startRound();
      final guesser = entry.ownerId == 'p0' ? 'p1' : 'p0';
      engine.submitGuess(guesser, entry.ownerId, 2000);
      final reveal = engine.finishRound();
      // remaining 6000 of 8000 -> 10 + floor(5 * 6 / 8) = 10 + 3 = 13
      expect(reveal.scoreDeltas[guesser], 13);
      expect(engine.player(guesser)!.score, 13);
    });

    test('instant correct guess is worth 15', () {
      final engine = readyEngine(players: 2, roundsK: 2);
      engine.startGame();
      final entry = engine.startRound();
      final guesser = entry.ownerId == 'p0' ? 'p1' : 'p0';
      engine.submitGuess(guesser, entry.ownerId, 0);
      final reveal = engine.finishRound();
      expect(reveal.scoreDeltas[guesser], 15);
    });

    test('guess at the buzzer is worth the 10 base', () {
      final engine = readyEngine(players: 2, roundsK: 2);
      engine.startGame();
      final entry = engine.startRound();
      final guesser = entry.ownerId == 'p0' ? 'p1' : 'p0';
      engine.submitGuess(guesser, entry.ownerId, 8000);
      final reveal = engine.finishRound();
      expect(reveal.scoreDeltas[guesser], 10);
    });

    test('elapsed beyond the timer is clamped, never negative', () {
      final engine = readyEngine(players: 2, roundsK: 2);
      engine.startGame();
      final entry = engine.startRound();
      final guesser = entry.ownerId == 'p0' ? 'p1' : 'p0';
      engine.submitGuess(guesser, entry.ownerId, 99999);
      final reveal = engine.finishRound();
      expect(reveal.scoreDeltas[guesser], 10);
    });

    test('streak bonus: +2 per streak step above 1, capped at 6', () {
      final engine = readyEngine(players: 2, roundsK: 8);
      engine.startGame();
      final guesser = 'p1';
      final bonuses = <int>[];
      for (var round = 0; round < 8; round++) {
        final entry = engine.startRound();
        final scoreBefore = engine.player(guesser)!.score;
        final streakBefore = engine.player(guesser)!.streak;
        engine.submitGuess(guesser, entry.ownerId, 2000);
        engine.finishRound();
        final gained = engine.player(guesser)!.score - scoreBefore;
        expect(engine.player(guesser)!.streak, streakBefore + 1);
        final expectedBonus = streakBefore < 2
            ? 0
            : min(6, 2 * (streakBefore - 1));
        final multiplier = round == 7 ? 2 : 1;
        // 2000 ms of 8000 elapsed leaves 6000 ms -> 10 + floor(5 * 6 / 8) = 13.
        expect(gained, (13 + expectedBonus) * multiplier);
        bonuses.add(expectedBonus);
        engine.advanceAfterReveal();
      }
      // Every round is a correct guess now, own photo or not, so the bonus
      // sequence only climbs until it hits the cap.
      expect(bonuses, isNotEmpty);
      for (var i = 1; i < bonuses.length; i++) {
        expect(bonuses[i], greaterThanOrEqualTo(bonuses[i - 1]));
      }
      expect(bonuses.first, 0);
      expect(bonuses.last, 6);
      expect(engine.player(guesser)!.longestStreak, 8);
    });

    test('wrong guess scores 0 and resets the streak', () {
      final engine = readyEngine(players: 3, roundsK: 4);
      engine.startGame();
      final entry = engine.startRound();
      final guesser = entry.ownerId == 'p0' ? 'p1' : 'p0';
      final wrong = <String>[
        'p0',
        'p1',
        'p2',
      ].firstWhere((id) => id != entry.ownerId && id != guesser);
      engine.submitGuess(guesser, wrong, 1000);
      final reveal = engine.finishRound();
      expect(reveal.scoreDeltas[guesser], 0);
      expect(engine.player(guesser)!.streak, 0);
    });

    test('timeout scores 0 and resets the streak', () {
      final engine = readyEngine(players: 2, roundsK: 2);
      engine.startGame();
      final entry = engine.startRound();
      final guesser = entry.ownerId == 'p0' ? 'p1' : 'p0';
      engine.player(guesser)!.streak = 4;
      final reveal = engine.finishRound();
      expect(reveal.scoreDeltas[guesser], 0);
      expect(engine.player(guesser)!.streak, 0);
      final record = reveal.guesses.firstWhere((g) => g.playerId == guesser);
      expect(record.isCorrect, isFalse);
      expect(record.guessedOwnerId, isEmpty);
    });

    test('guesses are locked once submitted', () {
      final engine = readyEngine(players: 2, roundsK: 2);
      engine.startGame();
      final entry = engine.startRound();
      final guesser = entry.ownerId == 'p0' ? 'p1' : 'p0';
      engine.submitGuess(guesser, entry.ownerId, 1000);
      expect(
        () => engine.submitGuess(guesser, 'p0', 500),
        throwsA(
          isA<EngineException>().having(
            (e) => e.code,
            'code',
            'already_guessed',
          ),
        ),
      );
    });

    test('own photo: tapping your own name pays like any correct guess', () {
      final engine = readyEngine(players: 2, roundsK: 2);
      engine.startGame();
      final entry = engine.startRound();
      final owner = engine.player(entry.ownerId)!;
      owner.streak = 3;
      engine.submitGuess(owner.id, owner.id, 100);
      final reveal = engine.finishRound();
      // 10 + floor(5 * 7900 / 8000) (= 4) + streak bonus 4 = 18.
      expect(reveal.scoreDeltas[owner.id], 18);
      expect(owner.streak, 4);
    });

    test('own photo: tapping someone else gives 0 and resets the streak', () {
      final engine = readyEngine(players: 3, roundsK: 3);
      engine.startGame();
      final entry = engine.startRound();
      final owner = engine.player(entry.ownerId)!;
      owner.streak = 2;
      final other = engine.players.firstWhere((p) => p.id != owner.id).id;
      engine.submitGuess(owner.id, other, 100);
      final reveal = engine.finishRound();
      expect(reveal.scoreDeltas[owner.id], 0);
      expect(owner.streak, 0);
    });

    test('mystery bonus: owner earns +3 per opponent who guessed wrong', () {
      final engine = readyEngine(players: 4, roundsK: 4);
      engine.startGame();
      final entry = engine.startRound();
      final ownerId = entry.ownerId;
      final others = engine.players
          .map((p) => p.id)
          .where((id) => id != ownerId)
          .toList();
      // Three opponents fooled, and owner nailed own photo:
      // 10 + floor(5 * 7900 / 8000) (= 4) + 3 * 3 mystery (= 9) = 23.
      engine.submitGuess(ownerId, ownerId, 100);
      engine.submitGuess(others[0], others[1], 500);
      engine.submitGuess(others[1], others[0], 500);
      engine.submitGuess(others[2], others[0], 500);
      final reveal = engine.finishRound();
      final owner = engine.player(ownerId)!;
      expect(reveal.scoreDeltas[ownerId], 14 + 9);
      expect(owner.mysteryPointsEarned, 9);
      expect(owner.score, 23);
    });

    test(
      'mystery bonus still applies when the owner bluffs on their own photo',
      () {
        final engine = readyEngine(players: 3, roundsK: 3);
        engine.startGame();
        final entry = engine.startRound();
        final ownerId = entry.ownerId;
        final others = engine.players
            .map((p) => p.id)
            .where((id) => id != ownerId)
            .toList();
        engine.submitGuess(ownerId, others.first, 100);
        engine.submitGuess(others[0], others[1], 500);
        engine.submitGuess(others[1], others[0], 500);
        final reveal = engine.finishRound();
        expect(reveal.scoreDeltas[ownerId], 6);
        expect(engine.player(ownerId)!.streak, 0);
      },
    );

    test('micro awards: fastest guess, nobody guessed, everyone nailed it', () {
      final engine = readyEngine(players: 3, roundsK: 3);
      engine.startGame();

      var entry = engine.startRound();
      var ownerId = entry.ownerId;
      final others = engine.players
          .map((p) => p.id)
          .where((id) => id != ownerId)
          .toList();
      engine.submitGuess(ownerId, ownerId, 100);
      engine.submitGuess(others[0], ownerId, 900);
      engine.submitGuess(others[1], ownerId, 400);
      var reveal = engine.finishRound();
      expect(reveal.microAward!.kind, MicroAwardKind.fastestGuess);
      expect(reveal.microAward!.playerId, others[1]);
      expect(reveal.microAward!.elapsedMs, 400);
      expect(reveal.everyoneGuessed, isTrue);
      expect(reveal.nobodyGuessed, isFalse);
      engine.advanceAfterReveal();

      entry = engine.startRound();
      ownerId = entry.ownerId;
      final rest = engine.players
          .map((p) => p.id)
          .where((id) => id != ownerId)
          .toList();
      engine.submitGuess(ownerId, ownerId, 100);
      engine.submitGuess(rest[0], rest[1], 300);
      engine.submitGuess(rest[1], rest[0], 300);
      reveal = engine.finishRound();
      expect(reveal.nobodyGuessed, isTrue);
      expect(reveal.microAward!.kind, MicroAwardKind.nobodyGuessed);
    });

    test('round ends once every connected player guessed', () {
      final engine = readyEngine(players: 3, roundsK: 3);
      engine.startGame();
      final entry = engine.startRound();
      expect(engine.allGuessed, isFalse);
      for (final player in engine.players) {
        engine.submitGuess(player.id, entry.ownerId, 1000);
      }
      expect(engine.allGuessed, isTrue);
    });

    test('longest streak tracks the best run', () {
      final engine = readyEngine(players: 2, roundsK: 4);
      engine.startGame();
      final guesser = 'p1';
      for (var round = 0; round < 4; round++) {
        final entry = engine.startRound();
        final target = entry.ownerId == 'p1' ? 'p0' : entry.ownerId;
        final correct = round != 2;
        engine.submitGuess(guesser, correct ? target : 'p0', 1000);
        engine.finishRound();
        engine.advanceAfterReveal();
      }
      final player = engine.player(guesser)!;
      expect(player.longestStreak, greaterThanOrEqualTo(2));
    });
  });

  group('plant a photo', () {
    HostGameEngine preparingEngine({int players = 3}) {
      final engine = HostGameEngine(random: Random(1), planterOverride: 'p0');
      for (var i = 0; i < players; i++) {
        engine.addPlayer(id: 'p$i', name: 'P$i');
      }
      engine.startPrepare();
      for (var i = 0; i < players; i++) {
        engine.submitInitialPhotos('p$i', photos('p$i', 4));
      }
      return engine;
    }

    PhotoCandidate planted(String owner) => PhotoCandidate(
      photoId: 'planted-$owner',
      localAssetId: 'gallery-$owner',
      ownerId: owner,
    );

    test('blocked before the player is Ready', () {
      final engine = preparingEngine();
      engine.markReady('p1');
      expect(engine.player('p0')!.ready, isFalse);
      expect(
        () => engine.plantSecretPhoto('p0', planted('p0')),
        throwsA(
          isA<EngineException>().having((e) => e.code, 'code', 'not_ready'),
        ),
      );
    });

    test('blocked for a player who is not the planter', () {
      final engine = preparingEngine();
      engine.markReady('p1');
      expect(
        () => engine.plantSecretPhoto('p1', planted('p1')),
        throwsA(
          isA<EngineException>().having((e) => e.code, 'code', 'not_planter'),
        ),
      );
    });

    test('blocked once every player is Ready', () {
      final engine = preparingEngine();
      for (var i = 0; i < 3; i++) {
        engine.markReady('p$i');
      }
      expect(engine.plantAvailable, isFalse);
      expect(
        () => engine.plantSecretPhoto('p0', planted('p0')),
        throwsA(
          isA<EngineException>().having((e) => e.code, 'code', 'plant_closed'),
        ),
      );
    });

    test('succeeds while the player is Ready and someone else is not', () {
      final engine = preparingEngine();
      engine.markReady('p0');
      expect(engine.plantAvailable, isTrue);
      engine.plantSecretPhoto('p0', planted('p0'));
      expect(engine.player('p0')!.plantUsed, isTrue);
    });

    test('blocked a second time in the same game', () {
      final engine = preparingEngine();
      engine.markReady('p0');
      engine.plantSecretPhoto('p0', planted('p0'));
      expect(
        () => engine.plantSecretPhoto('p0', planted('p0')),
        throwsA(
          isA<EngineException>().having((e) => e.code, 'code', 'plant_used'),
        ),
      );
    });

    test(
      'the planted photo replaces an approved one and stays secret in the deck',
      () {
        final engine = preparingEngine(players: 2);
        engine.markReady('p0');
        engine.plantSecretPhoto('p0', planted('p0'));
        engine.markReady('p1');
        engine.startGame();
        final ownEntries = engine.deck.where((e) => e.ownerId == 'p0').toList();
        expect(ownEntries.length, 4);
        expect(ownEntries.where((e) => e.photo.isPlanted).length, 1);
        expect(
          ownEntries.firstWhere((e) => e.photo.isPlanted).photo.photoId,
          startsWith('planted-'),
        );
      },
    );

    test('plant window is closed for a single player room', () {
      final engine = preparingEngine(players: 1);
      engine.markReady('p0');
      expect(engine.plantAvailable, isFalse);
    });

    test('smooth planter award only when the planted photo fooled someone', () {
      final engine = preparingEngine(players: 2);
      engine.markReady('p0');
      engine.plantSecretPhoto('p0', planted('p0'));
      engine.markReady('p1');
      engine.startGame();
      while (engine.phase == RoundPhase.countdown) {
        final entry = engine.startRound();
        for (final player in engine.players) {
          if (player.id == entry.ownerId) {
            engine.submitGuess(player.id, player.id, 100);
          } else if (entry.photo.isPlanted) {
            engine.submitGuess(
              player.id,
              'p0' == entry.ownerId ? 'p1' : 'p0',
              100,
            );
          } else {
            engine.submitGuess(player.id, entry.ownerId, 100);
          }
        }
        engine.finishRound();
        engine.advanceAfterReveal();
      }
      final awards = engine.buildPodiumAwards();
      final planter = awards.where(
        (a) => a.kind == MatchAwardKind.smoothPlanter,
      );
      expect(planter.length, 1);
      expect(planter.first.playerId, 'p0');
      expect(planter.first.value, 1);
    });
  });

  group('dynamic K extension', () {
    test('extendGame opens a 10 second window after the podium', () {
      final clock = _FakeClock();
      final engine = HostGameEngine(random: Random(2), clock: clock.call);
      for (var i = 0; i < 3; i++) {
        engine.addPlayer(id: 'p$i', name: 'P$i');
      }
      engine.setRoundsK(3);
      engine.startPrepare();
      for (var i = 0; i < 3; i++) {
        engine.submitInitialPhotos('p$i', photos('p$i', engine.photosNeeded));
        engine.markReady('p$i');
      }
      engine.startGame();
      playAllCorrect(engine);
      expect(engine.phase, RoundPhase.podium);
      expect(engine.totalRounds, 3);

      final deadline = engine.extendGame(extraRounds: 5);
      expect(engine.phase, RoundPhase.extendPrompt);
      expect(engine.roundsK, 8);
      expect(deadline - clock.now.millisecondsSinceEpoch, 10000);
    });

    test(
      'commit appends +5 rounds and continues at K + 1 with scores kept',
      () {
        final clock = _FakeClock();
        final engine = HostGameEngine(random: Random(4), clock: clock.call);
        for (var i = 0; i < 4; i++) {
          engine.addPlayer(id: 'p$i', name: 'P$i');
        }
        engine.setRoundsK(4);
        engine.startPrepare();
        for (var i = 0; i < 4; i++) {
          engine.submitInitialPhotos('p$i', photos('p$i', engine.photosNeeded));
          engine.markReady('p$i');
        }
        engine.startGame();
        playAllCorrect(engine);
        final scoresBefore = engine.players.map((p) => p.score).toList();
        final lastRound = engine.currentRound;
        expect(lastRound, 4);

        engine.extendGame(extraRounds: 5);
        for (final player in engine.players) {
          engine.submitExtensionPhotos(
            player.id,
            photos(player.id, 3, prefix: 'extra'),
          );
        }
        expect(engine.phase, RoundPhase.countdown);
        expect(engine.totalRounds, 9);
        expect(engine.players.map((p) => p.score).toList(), scoresBefore);

        final next = engine.startRound();
        expect(next.roundNumber, 5);
        expect(next.roundNumber, lastRound + 1);
      },
    );

    test('timeout auto-commits so the match never stalls', () {
      final clock = _FakeClock();
      final engine = HostGameEngine(random: Random(6), clock: clock.call);
      for (var i = 0; i < 3; i++) {
        engine.addPlayer(id: 'p$i', name: 'P$i');
      }
      engine.setRoundsK(3);
      engine.startPrepare();
      for (var i = 0; i < 3; i++) {
        engine.submitInitialPhotos('p$i', photos('p$i', engine.photosNeeded));
        engine.markReady('p$i');
      }
      engine.startGame();
      playAllCorrect(engine);
      engine.extendGame(extraRounds: 5);

      engine.handleExtensionTimeout();
      expect(
        engine.phase,
        RoundPhase.extendPrompt,
        reason: 'window still open',
      );

      clock.advance(9999);
      engine.handleExtensionTimeout();
      expect(engine.phase, RoundPhase.extendPrompt);

      clock.advance(1);
      engine.handleExtensionTimeout();
      expect(engine.phase, RoundPhase.countdown);
      expect(engine.totalRounds, 8);
      final next = engine.startRound();
      expect(next.roundNumber, 4);
    });

    test('partial approvals commit once everyone answered', () {
      final engine = HostGameEngine(random: Random(8));
      for (var i = 0; i < 3; i++) {
        engine.addPlayer(id: 'p$i', name: 'P$i');
      }
      engine.setRoundsK(3);
      engine.startPrepare();
      for (var i = 0; i < 3; i++) {
        engine.submitInitialPhotos('p$i', photos('p$i', engine.photosNeeded));
        engine.markReady('p$i');
      }
      engine.startGame();
      playAllCorrect(engine);
      engine.extendGame();
      engine.submitExtensionPhotos('p0', photos('p0', 3, prefix: 'e'));
      expect(engine.phase, RoundPhase.extendPrompt);
      engine.submitExtensionPhotos('p1', photos('p1', 3, prefix: 'e'));
      expect(engine.phase, RoundPhase.extendPrompt);
      engine.submitExtensionPhotos('p2', photos('p2', 3, prefix: 'e'));
      expect(engine.phase, RoundPhase.countdown);
      expect(engine.totalRounds, 8);
    });

    test('extension deck stays balanced and never repeats back to back', () {
      final engine = readyEngine(players: 4, roundsK: 4, seed: 13);
      engine.startGame();
      playAllCorrect(engine);
      engine.extendGame(extraRounds: 5);
      for (final player in engine.players) {
        engine.submitExtensionPhotos(
          player.id,
          photos(player.id, 3, prefix: 'x'),
        );
      }
      final deck = engine.deck;
      expect(deck.length, 9);
      for (var i = 1; i < deck.length; i++) {
        expect(deck[i].ownerId, isNot(deck[i - 1].ownerId));
      }
      final counts = <String, int>{};
      for (final entry in deck.take(8)) {
        counts[entry.ownerId] = (counts[entry.ownerId] ?? 0) + 1;
      }
      expect(counts.values.toSet(), <int>{2});
    });

    test('cannot extend before the podium', () {
      final engine = readyEngine(players: 2, roundsK: 2);
      engine.startGame();
      expect(
        () => engine.extendGame(),
        throwsA(
          isA<EngineException>().having((e) => e.code, 'code', 'wrong_phase'),
        ),
      );
    });
  });

  group('screenshots and podium awards', () {
    test('recordScreenshot counts per player and exposes a banner award', () {
      final engine = readyEngine(players: 3, roundsK: 3);
      engine.startGame();
      engine.startRound();
      engine.recordScreenshot('p1');
      engine.recordScreenshot('p1');
      engine.recordScreenshot('p2');
      expect(engine.player('p1')!.screenshotCount, 2);
      expect(engine.player('p2')!.screenshotCount, 1);
      expect(engine.lastMicroAward!.kind, MicroAwardKind.screenshot);
      expect(engine.lastMicroAward!.playerName, 'Player 2');
    });

    test('full podium awards', () {
      final engine = readyEngine(players: 3, roundsK: 6);
      engine.startGame();
      final first = engine.startRound();
      // One fooled opponent on the first photo earns the owner mystery points.
      final ownerId = first.ownerId;
      final others = engine.players
          .map((p) => p.id)
          .where((id) => id != ownerId)
          .toList();
      engine.submitGuess(ownerId, ownerId, 100);
      engine.submitGuess(others[0], others[1], 200);
      engine.submitGuess(others[1], ownerId, 300);
      engine.finishRound();
      engine.advanceAfterReveal();
      playAllCorrect(engine);
      engine.recordScreenshot('p2');
      final awards = engine.buildPodiumAwards();
      final kinds = awards.map((a) => a.kind).toSet();
      expect(kinds, contains(MatchAwardKind.champion));
      expect(kinds, contains(MatchAwardKind.quickestDraw));
      expect(kinds, contains(MatchAwardKind.unstoppable));
      expect(kinds, contains(MatchAwardKind.masterOfMystery));
      expect(kinds, contains(MatchAwardKind.paparazzi));
      expect(kinds, isNot(contains(MatchAwardKind.smoothPlanter)));

      final mystery = awards.firstWhere(
        (a) => a.kind == MatchAwardKind.masterOfMystery,
      );
      expect(mystery.playerId, ownerId);
      expect(mystery.value, 1);
      expect(engine.player(ownerId)!.wrongGuessCount, 1);

      final champion = awards.firstWhere(
        (a) => a.kind == MatchAwardKind.champion,
      );
      final top = engine.leaderboard.first;
      expect(champion.playerId, top.id);
      expect(champion.value, top.score);

      final paparazzi = awards.firstWhere(
        (a) => a.kind == MatchAwardKind.paparazzi,
      );
      expect(paparazzi.playerId, 'p2');
      expect(paparazzi.value, 1);
    });

    test('paparazzi is omitted when nobody took a screenshot', () {
      final engine = readyEngine(players: 3, roundsK: 3);
      engine.startGame();
      playAllCorrect(engine);
      final awards = engine.buildPodiumAwards();
      expect(awards.where((a) => a.kind == MatchAwardKind.paparazzi), isEmpty);
    });

    test('quickest draw uses the average correct time', () {
      final engine = readyEngine(players: 2, roundsK: 2);
      engine.startGame();
      final entry = engine.startRound();
      final guesser = entry.ownerId == 'p0' ? 'p1' : 'p0';
      engine.submitGuess(guesser, entry.ownerId, 300);
      engine.finishRound();
      engine.advanceAfterReveal();
      final awards = engine.buildPodiumAwards();
      final quick = awards.firstWhere(
        (a) => a.kind == MatchAwardKind.quickestDraw,
      );
      expect(quick.playerId, guesser);
      expect(quick.value, 300);
    });
  });

  group('state snapshot', () {
    test('carries phase, players and the active round for reconnect', () {
      final engine = readyEngine(players: 3, roundsK: 3);
      engine.startGame();
      final entry = engine.startRound();
      engine.submitGuess('p0', entry.ownerId, 500);
      final snapshot = engine.buildStateSnapshot();
      expect(snapshot['phase'], 'guessing');
      expect(snapshot['currentRound'], 1);
      expect(snapshot['totalRounds'], 3);
      expect((snapshot['players'] as List).length, 3);
      final current = snapshot['currentEntry'] as Map<String, dynamic>;
      expect(
        (current['photo'] as Map<String, dynamic>)['photoId'],
        entry.photo.photoId,
      );

      expect((snapshot['guesses'] as List).length, 1);
    });

    test(
      'removing a player mid match keeps their score but marks them offline',
      () {
        final engine = readyEngine(players: 3, roundsK: 3);
        engine.startGame();
        engine.player('p1')!.score = 900;
        engine.removePlayer('p1');
        expect(engine.playerCount, 3);
        expect(engine.player('p1')!.connected, isFalse);
        expect(engine.player('p1')!.score, 900);
      },
    );
  });
  group('Zoom-Out', () {
    test('anchors stay in the inner 60% and the deck is deterministic', () {
      final engine = readyEngine(
        players: 3,
        roundsK: 4,
        mode: GameMode.zoomOut,
      );
      engine.startGame();
      for (final entry in engine.deck) {
        expect(entry.zoomAnchorX, inInclusiveRange(0.25, 0.75));
        expect(entry.zoomAnchorY, inInclusiveRange(0.25, 0.75));
      }
    });

    test('early correct is 20, late correct is 10', () {
      final early = readyEngine(players: 3, roundsK: 2, mode: GameMode.zoomOut);
      early.startGame();
      final first = early.startRound();
      final earlyGuesser = first.ownerId == 'p0' ? 'p1' : 'p0';
      early.submitGuess(earlyGuesser, first.ownerId, 0);
      expect(early.guessFor(earlyGuesser)!.pointsAwarded, 20);

      final late = readyEngine(players: 3, roundsK: 2, mode: GameMode.zoomOut);
      late.startGame();
      final second = late.startRound();
      final lateGuesser = second.ownerId == 'p0' ? 'p1' : 'p0';
      late.submitGuess(lateGuesser, second.ownerId, 15000);
      expect(late.guessFor(lateGuesser)!.pointsAwarded, 10);
    });

    test('a wrong early guess locks the player out for the round', () {
      final engine = readyEngine(
        players: 3,
        roundsK: 2,
        mode: GameMode.zoomOut,
      );
      engine.startGame();
      final entry = engine.startRound();
      final guesser = entry.ownerId == 'p0' ? 'p1' : 'p0';
      final wrong = entry.ownerId == 'p0' ? 'p2' : 'p0';
      expect(wrong, isNot(entry.ownerId));
      engine.submitGuess(guesser, wrong, 1000);
      expect(engine.guessFor(guesser)!.isCorrect, isFalse);
      expect(
        () => engine.submitGuess(guesser, entry.ownerId, 1500),
        throwsA(
          isA<EngineException>().having((e) => e.code, 'code', 'locked_out'),
        ),
      );
    });
  });

  group('Foto-Sabotage', () {
    test('deals one shared deck photo with a sabotage prompt and zero swaps', () {
      final engine = readyEngine(
        players: 6,
        roundsK: 2,
        mode: GameMode.photoSabotage,
        photosPerPlayer: 6,
      );
      engine.startGame();
      final deckEntry = engine.startRound();
      final held = <String>{
        for (final player in engine.players)
          engine.memeAssignmentFor(player.id)!.photoId,
      };
      expect(held, <String>{deckEntry.photo.photoId});
      for (final player in engine.players) {
        final assignment = engine.memeAssignmentFor(player.id)!;
        expect(assignment.promptIndex, isNotNull);
        expect(engine.memeSwapsLeft(player.id), 0);
      }
    });

    test('stroke and sticker submissions vote and pay the creator', () {
      final engine = readyEngine(
        players: 3,
        roundsK: 2,
        mode: GameMode.photoSabotage,
        photosPerPlayer: 6,
      );
      engine.startGame();
      engine.startRound();
      for (var i = 0; i < engine.players.length; i++) {
        final player = engine.players[i];
        engine.submitMeme(
          playerId: player.id,
          template: MemeTemplate.classic,
          topText: '',
          bottomText: '',
          snapY: 50,
          strokes: i == 0
              ? const <SabotageStroke>[]
              : <SabotageStroke>[
                  SabotageStroke(
                    colorIndex: 2,
                    width: 0.01,
                    points: const <Offset>[Offset(0.2, 0.2), Offset(0.6, 0.6)],
                  ),
                ],
          stickers: i == 0
              ? const <SabotageSticker>[
                  SabotageSticker(
                    kind: SabotageStickerKind.googlyEyes,
                    x: 0.4,
                    y: 0.3,
                  ),
                ]
              : const <SabotageSticker>[],
        );
      }
      final options = engine.memeOptions;
      expect(options.every((option) => option.isSabotage), isTrue);
      expect(
        options.every(
          (option) =>
              option.strokes.isNotEmpty || option.stickers.isNotEmpty,
        ),
        isTrue,
      );
      engine.beginMemeVoting();
      for (final voter in engine.players) {
        for (final option in options) {
          if (option.id.isEmpty) continue;
          if (engine.isOwnMeme(voter.id, option.id)) continue;
          engine.submitMemeVote(
            playerId: voter.id,
            memeId: option.id,
            vote: MemeVote.up,
          );
        }
      }
      final reveal = engine.finishMemeRound();
      expect(reveal.entries.every((entry) => entry.isSabotage), isTrue);
      for (final entry in reveal.entries) {
        // 2 up votes * 10 + 5 top bonus = 25.
        expect(entry.points, 25);
        expect(reveal.scoreDeltas[entry.authorId], 25);
      }
    });

    test('an empty sabotage round reveals without entries', () {
      final engine = readyEngine(
        players: 3,
        roundsK: 2,
        mode: GameMode.photoSabotage,
        photosPerPlayer: 6,
      );
      engine.startGame();
      engine.startRound();
      final reveal = engine.finishMemeRound();
      expect(reveal.entries, isEmpty);
      expect(reveal.winnerIds, isEmpty);
    });
  });

  group('Make It Meme', () {
    test('builds a dynamic vault and assigns another player', () {
      final engine = readyEngine(
        players: 3,
        roundsK: 2,
        mode: GameMode.makeItMeme,
        photosPerPlayer: 8,
      );
      expect(engine.photosNeeded, 8);
      engine.startGame();
      engine.startRound();
      expect(engine.phase, RoundPhase.captionWriting);
      for (final player in engine.players) {
        final assignment = engine.memeAssignmentFor(player.id);
        expect(assignment, isNotNull);
        expect(assignment!.ownerId, isNot(player.id));
        expect(engine.memeSwapsLeft(player.id), 5);
      }
    });

    test('swaps a photo five times and then stops', () {
      final engine = readyEngine(
        players: 3,
        roundsK: 2,
        mode: GameMode.makeItMeme,
        photosPerPlayer: 6,
      );
      engine.startGame();
      engine.startRound();
      final player = engine.players.first;
      for (var left = 4; left >= 0; left--) {
        engine.swapMemePhoto(player.id);
        expect(engine.memeSwapsLeft(player.id), left);
      }
      expect(
        () => engine.swapMemePhoto(player.id),
        throwsA(
          isA<EngineException>().having((e) => e.code, 'code', 'no_swaps'),
        ),
      );
    });

    test('votes anonymously and reveals authors without a photo royalty', () {
      final engine = readyEngine(
        players: 3,
        roundsK: 2,
        mode: GameMode.makeItMeme,
        photosPerPlayer: 6,
      );
      engine.startGame();
      engine.startRound();
      for (final player in engine.players) {
        engine.submitMeme(
          playerId: player.id,
          template: MemeTemplate.classic,
          topText: 'top ${player.id}',
          bottomText: 'bottom',
          snapY: 48,
        );
      }
      expect(engine.allMemesSubmitted, isTrue);
      engine.beginMemeVoting();
      final options = engine.memeOptions;
      expect(options, hasLength(3));
      for (final player in engine.players) {
        for (final option in options) {
          if (engine.isOwnMeme(player.id, option.id)) continue;
          engine.submitMemeVote(
            playerId: player.id,
            memeId: option.id,
            vote: MemeVote.up,
          );
        }
      }
      expect(engine.allMemeVotesSubmitted, isTrue);
      final reveal = engine.finishMemeRound();
      expect(reveal.entries, hasLength(3));
      expect(reveal.winnerIds, hasLength(3));
      for (final entry in reveal.entries) {
        expect(entry.authorName, isNotEmpty);
        expect(entry.photoOwnerName, isNotEmpty);
        expect(entry.points, 25);
      }
      final scoreDeltas = reveal.scoreDeltas;
      for (final entry in reveal.entries) {
        expect(scoreDeltas[entry.authorId], 25);
        // No royalty: a photo owner scores only through their own meme.
        expect(scoreDeltas[entry.photoOwnerId], 25);
      }
      expect(engine.phase, RoundPhase.captionReveal);
      expect(engine.topMemes, isNotEmpty);
      final awards = engine.buildPodiumAwards();
      expect(
        awards.any((award) => award.kind == MatchAwardKind.crowdFavorite),
        isTrue,
      );
    });

    test('final round of 5+ rounds doubles points', () {
      final engine = readyEngine(
        players: 3,
        roundsK: 5,
        mode: GameMode.classic,
        photosPerPlayer: 6,
      );
      engine.startGame();
      for (var r = 1; r <= 4; r++) {
        final roundEntry = engine.startRound();
        expect(engine.isFinalDoubleRound, isFalse);
        for (final player in engine.players) {
          engine.submitGuess(player.id, roundEntry.ownerId, 4000);
        }
        engine.finishRound();
        engine.advanceAfterReveal();
      }
      final last = engine.startRound();
      expect(engine.isFinalDoubleRound, isTrue);
      final guesser = engine.players.firstWhere((p) => p.id != last.ownerId).id;
      engine.submitGuess(guesser, last.ownerId, 4000);
      final reveal = engine.finishRound();
      // Base 10 + speed floor(5 * 4000 / 8000) (= 2) + streak 6 = 18, doubled to 36.
      expect(reveal.scoreDeltas[guesser], 36);
    });

    test('nobodyGuessed is true when all opponents time out', () {
      final engine = readyEngine(players: 3, roundsK: 2);
      engine.startGame();
      final entry = engine.startRound();
      engine.submitGuess(entry.ownerId, entry.ownerId, 200);
      // Both opponents time out with empty guesses.
      final reveal = engine.finishRound();
      expect(reveal.nobodyGuessed, isTrue);
      expect(reveal.everyoneGuessed, isFalse);
    });

    test('podium awards skip streak of 1 and empty champion, award 2p crowdFavorite', () {
      final engine = readyEngine(
        players: 2,
        roundsK: 2,
        mode: GameMode.makeItMeme,
        photosPerPlayer: 6,
      );
      engine.startGame();
      expect(engine.buildPodiumAwards(), isEmpty);

      engine.startRound();
      for (final p in engine.players) {
        engine.submitMeme(
          playerId: p.id,
          template: MemeTemplate.dating,
          topText: 'Hoi',
          bottomText: 'Bio',
          snapY: 48,
        );
      }
      engine.beginMemeVoting();
      final opts = engine.memeOptions;
      for (final p in engine.players) {
        for (final opt in opts) {
          if (engine.isOwnMeme(p.id, opt.id)) continue;
          engine.submitMemeVote(
            playerId: p.id,
            memeId: opt.id,
            vote: MemeVote.up,
          );
        }
      }
      engine.finishMemeRound();
      final awards = engine.buildPodiumAwards();
      expect(
        awards.any((a) => a.kind == MatchAwardKind.unstoppable),
        isFalse,
      );
      expect(
        awards.any((a) => a.kind == MatchAwardKind.crowdFavorite),
        isTrue,
      );
    });

    test('promoteWaitingPlayerForNextRound adds late joiner between rounds and tracks pendingPlayerIds', () {
      final engine = readyEngine(players: 2, roundsK: 3);
      engine.startGame();
      final entry1 = engine.startRound();
      expect(engine.pendingPlayerIds(), containsAll(['p0', 'p1']));
      engine.submitGuess(entry1.ownerId, entry1.ownerId, 500);
      expect(engine.pendingPlayerIds(), isNot(contains(entry1.ownerId)));
      engine.finishRound();
      engine.advanceAfterReveal();
      expect(engine.phase, RoundPhase.countdown);

      engine.promoteWaitingPlayerForNextRound(
        Player(id: 'late', name: 'Late Joiner'),
      );
      expect(engine.player('late'), isNotNull);
      expect(engine.player('late')!.ready, isTrue);

      final entry2 = engine.startRound();
      expect(engine.pendingPlayerIds(), contains('late'));
      engine.submitGuess('late', entry2.ownerId, 1000);
      expect(engine.pendingPlayerIds(), isNot(contains('late')));
    });

    test('Caption Match draws prompts strictly from selected CaptionSpice tier and allows 1x full hand swap', () {
      final lobbyEngine = HostGameEngine(
        config: const MatchConfig(mode: GameMode.captionMatch),
        random: Random(1),
      );
      expect(lobbyEngine.config.captionSpice, CaptionSpice.party);
      lobbyEngine.setCaptionSpice(CaptionSpice.spicy);
      expect(lobbyEngine.config.captionSpice, CaptionSpice.spicy);

      for (final tier in CaptionSpice.values) {
        final engine = readyEngine(
          players: 4,
          roundsK: 5,
          mode: GameMode.captionMatch,
          photosPerPlayer: 6,
          captionSpice: tier,
        );
        expect(engine.config.captionSpice, tier);
        expect(
          () => engine.setCaptionSpice(CaptionSpice.family),
          throwsA(
            isA<EngineException>().having((e) => e.code, 'code', 'wrong_phase'),
          ),
        );
        engine.startGame();
        final (start, end) = captionMatchPromptRange(tier);
        final seenPrompts = <int>{};
        for (var r = 0; r < 3; r++) {
          final entry = engine.startRound();
          expect(entry.mode, GameMode.captionMatch);
          final hand = engine.captionMatchHandFor('p0');
          expect(hand, hasLength(4));
          final promptIdx = engine.currentCaptionMatchPromptIndex!;
          expect(promptIdx, inInclusiveRange(start, end - 1));
          expect(seenPrompts.add(promptIdx), isTrue);

          if (r == 0) {
            expect(engine.memeSwapsLeft('p0'), 1);
            final beforeIds = hand.map((item) => item.photoId).toSet();
            final swapped = engine.swapMemePhoto('p0');
            expect(swapped, isNotNull);
            final afterHand = engine.captionMatchHandFor('p0');
            expect(afterHand, hasLength(4));
            final afterIds = afterHand.map((item) => item.photoId).toSet();
            expect(afterIds.intersection(beforeIds), isEmpty);
            expect(engine.memeSwapsLeft('p0'), 0);
            expect(
              () => engine.swapMemePhoto('p0'),
              throwsA(
                isA<EngineException>().having((e) => e.code, 'code', 'no_swaps'),
              ),
            );
          }

          for (final p in engine.players) {
            final pick = engine.captionMatchHandFor(p.id).first.photoId;
            engine.submitCaptionMatch(playerId: p.id, photoId: pick);
          }
          engine.beginMemeVoting();
          engine.finishMemeRound();
          engine.advanceAfterReveal();
        }
      }
    });
  });
}
