import 'dart:math';

import '../core/models/models.dart';
import '../features/caption_match/caption_prompts.dart';
import 'mixed_party_shuffle.dart';

class EngineException implements Exception {
  const EngineException(this.code, this.message);

  final String code;
  final String message;

  @override
  String toString() => 'EngineException($code): $message';
}

/// One slot of the balanced deck.
class DeckEntry {
  DeckEntry({
    required this.roundNumber,
    required this.ownerId,
    required this.photo,
    this.mode = GameMode.classic,
    this.zoomAnchorX = 0.5,
    this.zoomAnchorY = 0.5,
  });

  final int roundNumber;
  final String ownerId;
  final PhotoCandidate photo;
  final GameMode mode;
  final double zoomAnchorX;
  final double zoomAnchorY;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'roundNumber': roundNumber,
    'ownerId': ownerId,
    'photo': photo.toJson(),
    'mode': mode.name,
    'zoomAnchorX': zoomAnchorX,
    'zoomAnchorY': zoomAnchorY,
  };
}

/// Host-authoritative match state machine. All randomness comes from [random],
/// so a seeded engine replays identically.
class HostGameEngine {
  HostGameEngine({
    MatchConfig config = const MatchConfig(),
    Random? random,
    this.planterOverride,
    DateTime Function()? clock,
  }) : _roundsK = config.roundsK,
       _roundSeconds = config.roundSeconds,
       _mode = config.mode,
       _pace = config.pace,
       _enabledMixedModes = config.activeMixedModes,
       _captionSpice = config.captionSpice,
       _random = random ?? Random(),
       _clock = clock ?? DateTime.now;

  static const int minPhotosNeeded = 6;
  static const int maxPhotosNeeded = 12;
  static const int captionMatchHandSize = 4;
  static const int mysteryBonusPerFooledOpponent = 3;
  static const int streakBonusCap = 6;
  static const int streakBonusStep = 2;
  static const int correctBasePoints = 10;
  static const int correctSpeedPoints = 5;
  static const int zoomBasePoints = 10;
  static const int zoomEarlyPoints = 10;
  static const int memeUpPoints = 10;
  static const int memeMehPoints = 0;
  static const int memeDownPoints = -5;
  static const int memeWinnerBonus = 5;
  static const int captionVotePoints = 10;
  static const int captionWinnerBonus = 5;
  static const int timelineAccuracyPoints = 20;
  static const int timelinePenaltyPerMonth = 1;
  static const int timelineSpeedPoints = 5;
  static const int extendWindowMs = 10000;
  static const int defaultExtraRounds = 5;
  static const int defaultExtraPhotos = 3;

  final Random _random;
  final String? planterOverride;
  final DateTime Function() _clock;
  final Map<String, Player> _players = <String, Player>{};
  final List<DeckEntry> _deck = <DeckEntry>[];
  final Map<String, List<PhotoCandidate>> _photoQueue =
      <String, List<PhotoCandidate>>{};
  final Map<String, int> _photoCursor = <String, int>{};
  final Set<String> _usedPhotoIds = <String>{};
  final Map<String, int> _roundDeltas = <String, int>{};
  final Map<String, GuessRecord> _guesses = <String, GuessRecord>{};
  final Map<String, String> _captions = <String, String>{};
  final Map<String, String> _captionIdByPlayer = <String, String>{};
  final Map<String, String> _captionPlayerById = <String, String>{};
  final Map<String, String> _captionVotes = <String, String>{};
  final Map<String, TimelineGuess> _timelineGuesses = <String, TimelineGuess>{};
  final Map<String, MemeSubmission> _memes = <String, MemeSubmission>{};
  final Map<String, String> _memeIdByPlayer = <String, String>{};
  final Map<String, String> _memePlayerById = <String, String>{};
  final Map<String, Map<String, MemeVote>> _memeVotes =
      <String, Map<String, MemeVote>>{};
  final Map<String, PhotoCandidate> _memeAssignments =
      <String, PhotoCandidate>{};
  final Map<String, int> _memeSwaps = <String, int>{};
  final Set<String> _zoomLockedOut = <String>{};
  final Map<String, Set<String>> _memeSkippedThisRound =
      <String, Set<String>>{};
  final Set<String> _memeSkippedPool = <String>{};
  final Map<String, String> _activeHeldPhotos = <String, String>{};
  final Map<String, List<PhotoCandidate>> _captionMatchHands =
      <String, List<PhotoCandidate>>{};
  final Map<String, Set<String>> _activeCaptionMatchHeld =
      <String, Set<String>>{};
  final Set<int> _usedCaptionMatchPrompts = <int>{};
  final List<MemeEntry> _memeHistory = <MemeEntry>[];
  final Map<String, int> _memeUpVotesByPlayer = <String, int>{};
  int _memeSerial = 0;
  int? _currentSabotagePromptIndex;
  int? _lastSabotagePromptIndex;
  int? _currentCaptionMatchPromptIndex;
  MemeReveal? _lastMemeReveal;
  final List<GameMode> _mixedModes = <GameMode>[];
  final Map<String, List<PhotoCandidate>> _pendingExtension =
      <String, List<PhotoCandidate>>{};

  int _roundsK;
  int _roundSeconds;
  GameMode _mode;
  GamePace _pace;
  Set<GameMode> _enabledMixedModes;
  CaptionSpice _captionSpice;
  GameMode _activeMode = GameMode.classic;
  int _captionSerial = 0;
  RoundPhase _phase = RoundPhase.lobby;
  int _photosNeeded = 0;
  int _currentRound = 0;
  int _roundStartedAtMs = 0;
  int _extendDeadlineMs = 0;
  bool _plantedThisGame = false;
  int _plantedFooledCount = 0;
  String? _plantedOwnerId;
  String? _planterId;
  RoundReveal? _lastReveal;
  CaptionReveal? _lastCaptionReveal;
  TimelineReveal? _lastTimelineReveal;
  MicroAward? _lastMicroAward;

  MatchConfig get config => MatchConfig(
    roundsK: _roundsK,
    roundSeconds: _roundSeconds,
    mode: _mode,
    pace: _pace,
    enabledMixedModes: _enabledMixedModes,
    captionSpice: _captionSpice,
  );
  RoundPhase get phase => _phase;
  GameMode get mode => _mode;
  GameMode get activeMode => _activeMode;
  CaptionReveal? get lastCaptionReveal => _lastCaptionReveal;
  TimelineReveal? get lastTimelineReveal => _lastTimelineReveal;
  MemeReveal? get lastMemeReveal => _lastMemeReveal;
  int get captionCount => _captions.length;
  int get captionVoteCount => _captionVotes.length;
  int get timelineGuessCount => _timelineGuesses.length;
  int get memeCount => _memes.length;
  int get memeVoteCount =>
      _memeVotes.values.fold<int>(0, (sum, votes) => sum + votes.length);
  bool hasMeme(String playerId) => _memes.containsKey(playerId);
  int memeSwapsLeft(String playerId) => _memeSwaps[playerId] ?? 0;
  Set<String> memeVotedIds(String playerId) => <String>{
    for (final entry in _memeVotes.entries)
      if (entry.value.containsKey(playerId)) entry.key,
  };
  int? get currentSabotagePromptIndex => _currentSabotagePromptIndex;
  int? get currentCaptionMatchPromptIndex => _currentCaptionMatchPromptIndex;
  List<PhotoCandidate> captionMatchHandFor(String playerId) =>
      List<PhotoCandidate>.unmodifiable(
        _captionMatchHands[playerId] ?? const <PhotoCandidate>[],
      );
  bool get isFinalDoubleRound =>
      _deck.length >= 5 && _currentRound == _deck.length;
  List<MemeOption> get memeOptions => List<MemeOption>.unmodifiable(
    _memePlayerById.entries
        .map((entry) {
          final meme = _memes[entry.value];
          if (meme == null) {
            return const MemeOption(
              id: '',
              photoId: '',
              template: MemeTemplate.classic,
              topText: '',
              bottomText: '',
              snapY: 48,
            );
          }
          return MemeOption(
            id: meme.id,
            photoId: meme.photoId,
            template: meme.template,
            topText: meme.topText,
            bottomText: meme.bottomText,
            snapY: meme.snapY,
            isSabotage: meme.isSabotage,
            isCaptionMatch: meme.isCaptionMatch,
            promptIndex: meme.promptIndex,
            strokes: meme.strokes,
            stickers: meme.stickers,
          );
        })
        .where((option) => option.id.isNotEmpty),
  );
  List<MemeEntry> get topMemes => List<MemeEntry>.unmodifiable(
    (List<MemeEntry>.of(_memeHistory)..sort((a, b) {
          final byPoints = b.points.compareTo(a.points);
          if (byPoints != 0) return byPoints;
          return b.upVotes.compareTo(a.upVotes);
        }))
        .take(3),
  );

  bool hasCaption(String playerId) => _captions.containsKey(playerId);
  String? captionVoteFor(String playerId) => _captionVotes[playerId];
  bool hasTimelineGuess(String playerId) =>
      _timelineGuesses.containsKey(playerId);
  TimelineGuess? timelineGuessFor(String playerId) =>
      _timelineGuesses[playerId];
  GuessRecord? guessFor(String playerId) => _guesses[playerId];
  int get roundsK => _roundsK;

  /// Zoom-Out uses a fixed 15 second window; other modes use the lobby pace.
  int get activeRoundMs => _activeMode == GameMode.zoomOut ? 15000 : roundMs;
  int get roundSeconds => _roundSeconds;
  int get roundMs => _roundSeconds * 1000;
  int get photosNeeded => _photosNeeded;
  int get currentRound => _currentRound;
  int get totalRounds => _deck.length;
  int get playerCount => _players.length;
  bool get plantAvailable => _isPlantWindowOpen;

  bool get allConnectedPlayersReady => _players.values
      .where((player) => player.connected)
      .every((player) => player.ready);
  MicroAward? get lastMicroAward => _lastMicroAward;
  RoundReveal? get lastReveal => _lastReveal;
  int get extendDeadlineMs => _extendDeadlineMs;
  DeckEntry? get currentEntry =>
      _currentRound >= 1 && _currentRound <= _deck.length
      ? _deck[_currentRound - 1]
      : null;

  List<Player> get players => List<Player>.unmodifiable(_players.values);

  Player? player(String id) => _players[id];

  List<Player> get leaderboard {
    final list = List<Player>.of(_players.values);
    list.sort((a, b) {
      final byScore = b.score.compareTo(a.score);
      return byScore != 0 ? byScore : a.id.compareTo(b.id);
    });
    return List<Player>.unmodifiable(list);
  }

  List<DeckEntry> get deck => List<DeckEntry>.unmodifiable(_deck);
  Set<String> get usedPhotoIds => Set<String>.unmodifiable(_usedPhotoIds);

  Player addPlayer({
    required String id,
    required String name,
    String avatar = 'pets',
    int avatarColorIndex = 0,
    bool isHost = false,
  }) {
    if (_players.containsKey(id)) {
      throw const EngineException('duplicate_player', 'player already joined');
    }
    if (_phase != RoundPhase.lobby) {
      throw const EngineException('wrong_phase', 'match already started');
    }
    final player = Player(
      id: id,
      name: name,
      avatar: avatar,
      avatarColorIndex: avatarColorIndex,
      isHost: isHost,
    );
    _players[id] = player;
    return player;
  }

  /// Adds a player carried over from a previous host session after host
  /// migration, preserving their score, streaks and match stats in the lobby.
  Player addMigratedPlayer(
    Player source, {
    required String id,
    required bool isHost,
  }) {
    if (_phase != RoundPhase.lobby) {
      throw const EngineException('wrong_phase', 'match already started');
    }
    final player = Player(
      id: id,
      name: source.name,
      avatar: source.avatar,
      avatarColorIndex: source.avatarColorIndex,
      isHost: isHost,
      connected: true,
      ready: false,
      score: source.score,
      streak: source.streak,
      longestStreak: source.longestStreak,
      correctCount: source.correctCount,
      totalCorrectMs: source.totalCorrectMs,
      mysteryPointsEarned: source.mysteryPointsEarned,
      screenshotCount: source.screenshotCount,
      plantUsed: source.plantUsed,
    );
    _players[id] = player;
    return player;
  }

  /// Adds a player who scanned in during photo selection before the round
  /// starts, so they immediately pick their photos with the rest of the room.
  Player addPlayerDuringPrepare({
    required String id,
    required String name,
    String avatar = 'pets',
    int avatarColorIndex = 0,
  }) {
    if (_players.containsKey(id)) {
      return _players[id]!;
    }
    if (_phase != RoundPhase.preparing) {
      throw const EngineException('wrong_phase', 'not preparing');
    }
    final player = Player(
      id: id,
      name: name,
      avatar: avatar,
      avatarColorIndex: avatarColorIndex,
    );
    _players[id] = player;
    return player;
  }

  void removePlayer(String playerId) {
    if (_phase == RoundPhase.lobby) {
      _players.remove(playerId);
      return;
    }
    final player = _players[playerId];
    if (player == null) {
      return;
    }
    player.connected = false;
    _activeHeldPhotos.remove(playerId);
    _memeSkippedThisRound.remove(playerId);
    _memeAssignments.remove(playerId);
  }

  /// Adds a player who joined mid-match right as the next round countdown
  /// begins, so they can play all remaining rounds immediately.
  void promoteWaitingPlayerForNextRound(Player player) {
    if (_phase != RoundPhase.countdown) {
      throw const EngineException(
        'wrong_phase',
        'can only join mid-match between rounds',
      );
    }
    if (!player.connected || _players.containsKey(player.id)) {
      return;
    }
    _players[player.id] = Player(
      id: player.id,
      name: player.name,
      avatar: player.avatar,
      avatarColorIndex: player.avatarColorIndex,
      isHost: player.isHost,
      connected: true,
      ready: true,
    );
    _memeSwaps[player.id] = 5;
  }

  /// Connected players who still need to act in the current phase.
  List<String> pendingPlayerIds({String? memeFocusId}) {
    final connected = _players.values.where((p) => p.connected);
    switch (_phase) {
      case RoundPhase.preparing:
        return <String>[
          for (final p in connected)
            if (!p.ready) p.id,
        ];
      case RoundPhase.guessing:
        return <String>[
          for (final p in connected)
            if (!_guesses.containsKey(p.id) && !_zoomLockedOut.contains(p.id))
              p.id,
        ];
      case RoundPhase.captionWriting:
        final isMemeStyle =
            _activeMode == GameMode.makeItMeme ||
            _activeMode == GameMode.photoSabotage ||
            _activeMode == GameMode.captionMatch;
        return <String>[
          for (final p in connected)
            if (isMemeStyle
                ? !_memes.containsKey(p.id)
                : !_captions.containsKey(p.id))
              p.id,
        ];
      case RoundPhase.captionVoting:
        final isMemeStyle =
            _activeMode == GameMode.makeItMeme ||
            _activeMode == GameMode.photoSabotage ||
            _activeMode == GameMode.captionMatch;
        if (isMemeStyle) {
          if (memeFocusId != null && memeFocusId.isNotEmpty) {
            final authorId = _memePlayerById[memeFocusId];
            final voters = _memeVotes[memeFocusId] ?? const <String, MemeVote>{};
            return <String>[
              for (final p in connected)
                if (p.id != authorId && !voters.containsKey(p.id)) p.id,
            ];
          }
          final memeIds = _memePlayerById.keys.toList();
          return <String>[
            for (final p in connected)
              if (memeIds.any(
                (id) =>
                    _memePlayerById[id] != p.id &&
                    !(_memeVotes[id]?.containsKey(p.id) ?? false),
              ))
                p.id,
          ];
        }
        return <String>[
          for (final p in connected)
            if (!_captionVotes.containsKey(p.id)) p.id,
        ];
      case RoundPhase.timelineGuessing:
        return <String>[
          for (final p in connected)
            if (!_timelineGuesses.containsKey(p.id)) p.id,
        ];
      case RoundPhase.extendPrompt:
        return <String>[
          for (final p in connected)
            if (!_pendingExtension.containsKey(p.id)) p.id,
        ];
      case RoundPhase.lobby:
      case RoundPhase.countdown:
      case RoundPhase.reveal:
      case RoundPhase.captionReveal:
      case RoundPhase.timelineReveal:
      case RoundPhase.podium:
        return const <String>[];
    }
  }

  /// Adds a player who scanned in while a match was running once the match
  /// reaches the podium (for `+5` rounds), extension selection, or returns to
  /// the lobby.
  void promoteWaitingPlayer(Player player) {
    if (_phase != RoundPhase.podium &&
        _phase != RoundPhase.lobby &&
        _phase != RoundPhase.extendPrompt) {
      throw const EngineException(
        'wrong_phase',
        'cannot promote waiting player during an active round',
      );
    }
    if (!player.connected || _players.containsKey(player.id)) {
      return;
    }
    _players[player.id] = Player(
      id: player.id,
      name: player.name,
      avatar: player.avatar,
      avatarColorIndex: player.avatarColorIndex,
      isHost: player.isHost,
    );
  }

  void setConnected(String playerId, bool connected) {
    final player = _requirePlayer(playerId);
    player.connected = connected;
  }

  void setRoundsK(int rounds) {
    if (_phase != RoundPhase.lobby) {
      throw const EngineException(
        'wrong_phase',
        'rounds can only change in the lobby',
      );
    }
    if (rounds < 1) {
      throw const EngineException('invalid_rounds', 'rounds must be >= 1');
    }
    _roundsK = rounds;
  }

  void setRoundSeconds(int seconds) {
    if (_phase != RoundPhase.lobby) {
      throw const EngineException(
        'wrong_phase',
        'timer can only change in the lobby',
      );
    }
    if (seconds < 1) {
      throw const EngineException('invalid_timer', 'timer must be >= 1s');
    }
    _roundSeconds = seconds;
  }

  void setMode(GameMode mode) {
    if (_phase != RoundPhase.lobby) {
      throw const EngineException(
        'wrong_phase',
        'the game mode can only change in the lobby',
      );
    }
    _mode = mode;
    _roundSeconds = _pace.mainSeconds(mode);
    _mixedModes.clear();
  }

  void setPace(GamePace pace) {
    if (_phase != RoundPhase.lobby) {
      throw const EngineException(
        'wrong_phase',
        'the pace can only change in the lobby',
      );
    }
    _pace = pace;
    _roundSeconds = pace.mainSeconds(_mode);
  }

  /// Restricted to the lobby, like the other setup choices. At least two core
  /// modes keep a Mixed Party schedule playable.
  void setMixedModes(Set<GameMode> modes) {
    if (_phase != RoundPhase.lobby) {
      throw const EngineException(
        'wrong_phase',
        'the mixed modes can only change in the lobby',
      );
    }
    final normalized = modes.where(MatchConfig.coreMixedModes.contains).toSet();
    if (normalized.length < 2) {
      throw const EngineException(
        'invalid_mixed_modes',
        'choose at least two mixed party modes',
      );
    }
    _enabledMixedModes = normalized;
    _mixedModes.clear();
  }

  /// Restricted to the lobby: selects how bold Caption Match prompts are.
  void setCaptionSpice(CaptionSpice spice) {
    if (_phase != RoundPhase.lobby) {
      throw const EngineException(
        'wrong_phase',
        'caption spice can only change in the lobby',
      );
    }
    _captionSpice = spice;
  }

  void startPrepare() {
    if (_phase != RoundPhase.lobby) {
      throw const EngineException('wrong_phase', 'prepare already started');
    }
    if (_players.isEmpty) {
      throw const EngineException('no_players', 'need at least one player');
    }
    _usedPhotoIds.clear();
    _photosNeeded = computePhotosNeeded(
      _roundsK,
      _players.length,
      mode: _mode,
      enabledMixedModes: _enabledMixedModes,
    );
    _planterId = _players.isEmpty
        ? null
        : (planterOverride ??
              _players.keys.elementAt(_random.nextInt(_players.length)));
    _phase = RoundPhase.preparing;
  }

  /// A match must never run out of unique photos. The deck consumes one photo
  /// per round, meme rounds consume one assignment per player, and swaps need
  /// a small reserve. Six photos per player is the floor, twelve the ceiling.
  static int computePhotosNeeded(
    int roundsK,
    int playerCount, {
    GameMode mode = GameMode.classic,
    Set<GameMode> enabledMixedModes = MatchConfig.coreMixedModes,
  }) {
    if (playerCount <= 0) {
      return minPhotosNeeded;
    }
    final deckShare = (roundsK / playerCount).ceil();
    final enabled = enabledMixedModes
        .where(MatchConfig.coreMixedModes.contains)
        .toSet();
    final totalCore = MatchConfig.coreMixedModes.length;
    final enabledCount = (enabled.length < 2 ? totalCore : enabled.length)
        .clamp(2, totalCore);
    final memeWeight = enabled.contains(GameMode.makeItMeme) ? 1 : 0;
    final captionMatchWeight = enabled.contains(GameMode.captionMatch) ? 1 : 0;
    final memeRounds = switch (mode) {
      GameMode.makeItMeme => roundsK,
      GameMode.captionMatch => roundsK,
      GameMode.mixedParty =>
        (roundsK * (memeWeight + captionMatchWeight) / enabledCount).ceil(),
      _ => 0,
    };
    final swapReserve = memeRounds > 0 ? 5 : 0;
    final perPlayer = deckShare + memeRounds + swapReserve;
    return perPlayer.clamp(minPhotosNeeded, maxPhotosNeeded);
  }

  void submitInitialPhotos(String playerId, List<PhotoCandidate> photos) {
    final player = _requirePlayer(playerId);
    if (_phase != RoundPhase.preparing) {
      throw const EngineException('wrong_phase', 'not preparing');
    }
    // READY retries can arrive concurrently. Replacing the queue would wipe a
    // planted photo, so the first verified submission wins.
    if (_photoQueue.containsKey(playerId)) return;
    if (photos.length > _photosNeeded) {
      throw EngineException(
        'too_many_photos',
        'expected at most $_photosNeeded photos',
      );
    }
    final ids = <String>{};
    final queue = <PhotoCandidate>[];
    for (final photo in photos) {
      if (photo.ownerId != playerId) {
        throw const EngineException(
          'wrong_owner',
          'photo owner must match the submitting player',
        );
      }
      if (!ids.add(photo.photoId)) {
        throw const EngineException('duplicate_photo', 'photo id repeated');
      }
      queue.add(photo);
    }
    _photoQueue[playerId] = queue;
    _photoCursor[playerId] = 0;
    player.ready = false;
  }

  void markReady(String playerId) {
    final player = _requirePlayer(playerId);
    if (_phase != RoundPhase.preparing) {
      throw const EngineException('wrong_phase', 'not preparing');
    }
    final queue = _photoQueue[playerId] ?? const <PhotoCandidate>[];
    if (queue.isEmpty || (_mode == GameMode.makeItMeme && queue.length < 6)) {
      throw const EngineException(
        'no_photos',
        'submit approved photos before ready',
      );
    }
    player.ready = true;
  }

  void unmarkReady(String playerId) {
    final player = _requirePlayer(playerId);
    if (_phase != RoundPhase.preparing) {
      throw const EngineException('wrong_phase', 'not preparing');
    }
    player.ready = false;
  }

  String? get planterId => _planterId;

  bool isPlanter(String playerId) => _planterId == playerId;

  bool get _isPlantWindowOpen {
    if (_phase != RoundPhase.preparing) {
      return false;
    }
    final players = _players.values;
    if (players.length < 2) {
      return false;
    }
    final readyCount = players.where((p) => p.ready).length;
    return readyCount >= 1 && readyCount < players.length;
  }

  /// Swaps one unplayed photo for [photo]. Only allowed once per game, after
  /// the player is Ready and while another player is still not Ready.
  void plantSecretPhoto(String playerId, PhotoCandidate photo) {
    final player = _requirePlayer(playerId);
    if (!isPlanter(playerId)) {
      throw const EngineException(
        'not_planter',
        'this player is not the planter this game',
      );
    }
    if (photo.ownerId != playerId) {
      throw const EngineException(
        'wrong_owner',
        'planted photo owner must match the player',
      );
    }
    if (!_isPlantWindowOpen) {
      throw const EngineException('plant_closed', 'plant window is closed');
    }
    if (player.plantUsed) {
      throw const EngineException('plant_used', 'plant is once per game');
    }
    if (!player.ready) {
      throw const EngineException(
        'not_ready',
        'tap Ready before planting a photo',
      );
    }
    final queue = _photoQueue[playerId];
    if (queue == null || queue.isEmpty) {
      throw const EngineException('no_photos', 'nothing to replace');
    }
    // Every photo in the queue is unplayed: the deck draws them in order and
    // only advances the cursor when it deals one.
    final cursor = _photoCursor[playerId] ?? 0;
    final unplayed = <int>[];
    for (var i = cursor; i < queue.length; i++) {
      if (!_usedPhotoIds.contains(queue[i].photoId)) unplayed.add(i);
    }
    if (unplayed.isEmpty) {
      throw const EngineException(
        'no_unplayed_photo',
        'every approved photo has already been shown',
      );
    }
    final target = unplayed[_random.nextInt(unplayed.length)];
    queue[target] = photo.copyWith(
      photoId:
          'planted-${photo.photoId}-${DateTime.now().microsecondsSinceEpoch}',
      ownerId: playerId,
      isPlanted: true,
    );
    player.plantUsed = true;
    _plantedThisGame = true;
    _plantedOwnerId = playerId;
  }

  /// Builds `roundsK` rounds as consecutive round-robin cycles. Each cycle is
  /// a shuffle of every player, and a cycle never starts with the player who
  /// closed the previous one when there is a real choice.
  void _buildDeck(int rounds) {
    if (_players.isEmpty || rounds <= 0) {
      return;
    }
    final order = _players.keys.toList();
    final startRound = _deck.length + 1;
    if (_mode == GameMode.mixedParty) {
      final needed = startRound - 1 + rounds;
      while (_mixedModes.length < needed) {
        _mixedModes.addAll(
          balancedMixedPartyModes(
            needed - _mixedModes.length,
            _random,
            previous: _mixedModes.isEmpty ? null : _mixedModes.last,
            enabled: _enabledMixedModes,
          ),
        );
      }
    }
    var previousLast = _deck.isEmpty ? null : _deck.last.ownerId;
    final neededCycles = (rounds / order.length).ceil();
    final entries = <DeckEntry>[];
    for (var cycle = 0; cycle < neededCycles; cycle++) {
      final cycleOrder = List<String>.of(order)..shuffle(_random);
      if (order.length > 2 &&
          previousLast != null &&
          cycleOrder.first == previousLast) {
        final swapAt = 1 + _random.nextInt(cycleOrder.length - 1);
        final first = cycleOrder[0];
        cycleOrder[0] = cycleOrder[swapAt];
        cycleOrder[swapAt] = first;
      }
      for (final ownerId in cycleOrder) {
        if (entries.length >= rounds) break;
        final photo = _drawPhoto(ownerId);
        if (photo == null) {
          continue;
        }
        final roundIndex = startRound - 1 + entries.length;
        var mode = _mode == GameMode.mixedParty
            ? _mixedModes[roundIndex]
            : _mode;
        if (mode == GameMode.timeTraveler && !photo.hasCaptureDate) {
          mode = _enabledMixedModes.contains(GameMode.classic)
              ? GameMode.classic
              : _enabledMixedModes.firstWhere(
                  (candidate) => candidate != GameMode.timeTraveler,
                  orElse: () => GameMode.classic,
                );
        }
        entries.add(
          DeckEntry(
            roundNumber: startRound + entries.length,
            ownerId: ownerId,
            photo: photo,
            mode: mode,
            zoomAnchorX: mode == GameMode.zoomOut
                ? 0.25 + _random.nextDouble() * 0.5
                : 0.5,
            zoomAnchorY: mode == GameMode.zoomOut
                ? 0.25 + _random.nextDouble() * 0.5
                : 0.5,
          ),
        );
      }
      if (cycleOrder.isNotEmpty) {
        previousLast = cycleOrder.last;
      }
    }
    final trimmed = entries.take(rounds).toList();
    _deck.addAll(trimmed);
  }

  PhotoCandidate? _drawPhoto(String ownerId) {
    final queue = _photoQueue[ownerId];
    if (queue == null) {
      return null;
    }
    var cursor = _photoCursor[ownerId] ?? 0;
    while (cursor < queue.length &&
        _usedPhotoIds.contains(queue[cursor].photoId)) {
      cursor++;
    }
    if (cursor < queue.length) {
      final photo = queue[cursor];
      _photoCursor[ownerId] = cursor + 1;
      _usedPhotoIds.add(photo.photoId);
      return photo;
    }
    _photoCursor[ownerId] = cursor;
    return null;
  }

  void forceStartGame() {
    if (_phase != RoundPhase.preparing) {
      throw const EngineException('wrong_phase', 'not preparing');
    }
    for (final player in _players.values) {
      player.ready = true;
    }
    startGame();
  }

  void startGame() {
    if (_phase != RoundPhase.preparing) {
      throw const EngineException('wrong_phase', 'not preparing');
    }
    final connected = _players.values.where((p) => p.connected).toList();
    if (connected.length < 2) {
      throw const EngineException('too_few_players', 'need at least 2 players');
    }
    final notReady = connected.where((p) => !p.ready).toList();
    if (notReady.isNotEmpty) {
      throw const EngineException(
        'players_not_ready',
        'all players must be ready',
      );
    }
    _memeSwaps
      ..clear()
      ..addEntries(_players.keys.map((id) => MapEntry(id, 5)));
    _activeHeldPhotos.clear();
    _captionMatchHands.clear();
    _activeCaptionMatchHeld.clear();
    _usedCaptionMatchPrompts.clear();
    _memeSkippedThisRound.clear();
    _memeSkippedPool.clear();
    _memeHistory.clear();
    _memeUpVotesByPlayer.clear();
    _usedPhotoIds.clear();
    _buildDeck(_roundsK);
    if (_deck.isEmpty) {
      throw const EngineException('empty_deck', 'no photos to play');
    }
    _currentRound = 0;
    _phase = RoundPhase.countdown;
  }

  DeckEntry startRound() {
    if (_phase != RoundPhase.countdown) {
      throw const EngineException('wrong_phase', 'not ready for a round');
    }
    if (_currentRound >= _deck.length) {
      throw const EngineException('deck_exhausted', 'no rounds left');
    }
    _currentRound++;
    _guesses.clear();
    _captions.clear();
    _captionIdByPlayer.clear();
    _captionPlayerById.clear();
    _captionVotes.clear();
    _captionSerial = 0;
    _timelineGuesses.clear();
    _memes.clear();
    _memeIdByPlayer.clear();
    _memePlayerById.clear();
    _memeVotes.clear();
    _memeAssignments.clear();
    _memeSerial = 0;
    _lastMemeReveal = null;
    _memeSkippedThisRound.clear();
    _activeHeldPhotos.clear();
    _captionMatchHands.clear();
    _activeCaptionMatchHeld.clear();
    _zoomLockedOut.clear();
    _currentSabotagePromptIndex = null;
    _currentCaptionMatchPromptIndex = null;
    final entry = _deck[_currentRound - 1];
    if (entry.mode == GameMode.makeItMeme) {
      for (final player in _players.values) {
        _memeSwaps[player.id] = 5;
      }
    } else if (entry.mode == GameMode.captionMatch) {
      for (final player in _players.values) {
        _memeSwaps[player.id] = 1;
      }
    } else if (entry.mode == GameMode.photoSabotage) {
      for (final player in _players.values) {
        _memeSwaps[player.id] = 0;
      }
    }
    _roundDeltas
      ..clear()
      ..addEntries(_players.keys.map((id) => MapEntry(id, 0)));
    for (final player in _players.values) {
      player.ready = false;
    }
    _roundStartedAtMs = _clock().millisecondsSinceEpoch;
    _activeMode = entry.mode;
    _phase = switch (entry.mode) {
      GameMode.classic || GameMode.zoomOut => RoundPhase.guessing,
      GameMode.captionThis ||
      GameMode.makeItMeme ||
      GameMode.photoSabotage ||
      GameMode.captionMatch => RoundPhase.captionWriting,
      GameMode.timeTraveler => RoundPhase.timelineGuessing,
      GameMode.mixedParty => RoundPhase.guessing,
    };
    if (entry.mode == GameMode.makeItMeme) {
      _assignMemePhotos();
    } else if (entry.mode == GameMode.photoSabotage) {
      _assignSabotagePhoto(entry);
    } else if (entry.mode == GameMode.captionMatch) {
      _assignCaptionMatchHands();
    }
    return entry;
  }

  void submitGuess(String playerId, String guessedOwnerId, int elapsedMs) {
    final player = _requirePlayer(playerId);
    if (_phase != RoundPhase.guessing) {
      throw const EngineException('wrong_phase', 'not guessing');
    }
    if (_zoomLockedOut.contains(playerId)) {
      throw const EngineException('locked_out', 'guess is locked');
    }
    final entry = _deck[_currentRound - 1];
    if (!_players.containsKey(guessedOwnerId)) {
      throw const EngineException('unknown_player', 'guess target not in room');
    }
    if (_guesses.containsKey(playerId)) {
      throw const EngineException('already_guessed', 'guess is locked');
    }
    final totalMs = activeRoundMs;
    final clamped = elapsedMs.clamp(0, totalMs);
    final isOwnPhoto = entry.ownerId == playerId;
    final isCorrect = entry.ownerId == guessedOwnerId;

    var points = 0;
    if (isCorrect) {
      final remaining = totalMs - clamped;
      if (_activeMode == GameMode.zoomOut) {
        // High-risk early lock-in: 20 at the start, 10 at the buzzer, plus
        // any active streak bonus.
        points =
            zoomBasePoints +
            (zoomEarlyPoints * remaining) ~/ totalMs +
            _streakBonus(player.streak);
      } else {
        points =
            correctBasePoints +
            (correctSpeedPoints * remaining) ~/ totalMs +
            _streakBonus(player.streak);
      }
      if (isFinalDoubleRound) {
        points *= 2;
      }
    } else if (_activeMode == GameMode.zoomOut) {
      // A wrong early guess is locked out for the rest of this round.
      _zoomLockedOut.add(playerId);
    }

    if (isCorrect) {
      player.streak += 1;
      player.correctCount += 1;
      player.totalCorrectMs += clamped;
    } else {
      player.streak = 0;
    }
    player.longestStreak = max(player.longestStreak, player.streak);

    _guesses[playerId] = GuessRecord(
      playerId: playerId,
      guessedOwnerId: guessedOwnerId,
      elapsedMs: clamped,
      isCorrect: isCorrect,
      isOwnPhoto: isOwnPhoto,
      pointsAwarded: points,
    );
    _roundDeltas[playerId] = (_roundDeltas[playerId] ?? 0) + points;
  }

  static int _streakBonus(int streak) {
    if (streak < 2) {
      return 0;
    }
    return min(streakBonusCap, streakBonusStep * (streak - 1));
  }

  bool get allGuessed =>
      _phase == RoundPhase.guessing &&
      _players.values
          .where((p) => p.connected)
          .every((p) => _guesses.containsKey(p.id));

  /// Timeout for players who did not answer: a timeout is a wrong answer.
  void timeoutRemaining() {
    if (_phase != RoundPhase.guessing) {
      throw const EngineException('wrong_phase', 'not guessing');
    }
    final entry = _deck[_currentRound - 1];
    for (final player in _players.values) {
      if (!player.connected || _guesses.containsKey(player.id)) {
        continue;
      }
      final isOwnPhoto = entry.ownerId == player.id;
      player.streak = 0;
      _guesses[player.id] = GuessRecord(
        playerId: player.id,
        guessedOwnerId: '',
        elapsedMs: roundMs,
        isCorrect: false,
        isOwnPhoto: isOwnPhoto,
        pointsAwarded: 0,
      );
    }
  }

  // Caption This ------------------------------------------------------------

  bool get allCaptionsSubmitted =>
      _phase == RoundPhase.captionWriting &&
      _players.values
          .where((player) => player.connected)
          .every((player) => _captions.containsKey(player.id));

  bool get allCaptionVotesSubmitted =>
      _phase == RoundPhase.captionVoting &&
      _players.values
          .where((player) => player.connected)
          .every((player) => _captionVotes.containsKey(player.id));

  List<CaptionOption> get captionOptions {
    final options = <CaptionOption>[
      for (final entry in _captionPlayerById.entries)
        if (_captions[entry.value] != null)
          CaptionOption(id: entry.key, text: _captions[entry.value]!),
    ]..sort((a, b) => a.id.compareTo(b.id));
    return List<CaptionOption>.unmodifiable(options);
  }

  String? captionIdFor(String playerId) => _captionIdByPlayer[playerId];

  bool isOwnCaption(String playerId, String captionId) =>
      _captionPlayerById[captionId] == playerId;

  void submitCaption(String playerId, String text) {
    _requirePlayer(playerId);
    if (_phase != RoundPhase.captionWriting) {
      throw const EngineException('wrong_phase', 'not writing captions');
    }
    if (_captions.containsKey(playerId)) {
      throw const EngineException('already_captioned', 'caption is locked');
    }
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      throw const EngineException('empty_caption', 'write something first');
    }
    if (trimmed.length > 80) {
      throw const EngineException('caption_too_long', 'keep it under 80');
    }
    final id = 'cap-${_captionSerial++}';
    _captions[playerId] = trimmed;
    _captionIdByPlayer[playerId] = id;
    _captionPlayerById[id] = playerId;
  }

  void beginCaptionVoting() {
    if (_phase != RoundPhase.captionWriting) {
      throw const EngineException('wrong_phase', 'not writing captions');
    }
    if (_captions.isEmpty) {
      throw const EngineException('no_captions', 'nothing to vote on');
    }
    _phase = RoundPhase.captionVoting;
  }

  void submitCaptionVote(String playerId, String captionId) {
    _requirePlayer(playerId);
    if (_phase != RoundPhase.captionVoting) {
      throw const EngineException('wrong_phase', 'not voting');
    }
    if (!_captionPlayerById.containsKey(captionId)) {
      throw const EngineException('unknown_caption', 'caption not found');
    }
    if (_captionPlayerById[captionId] == playerId) {
      throw const EngineException(
        'own_caption',
        'you cannot vote for yourself',
      );
    }
    if (_captionVotes.containsKey(playerId)) {
      throw const EngineException('already_voted', 'vote is locked');
    }
    _captionVotes[playerId] = captionId;
  }

  CaptionReveal finishCaptionRound() {
    if (_phase != RoundPhase.captionWriting &&
        _phase != RoundPhase.captionVoting) {
      throw const EngineException('wrong_phase', 'no caption round running');
    }
    final entry = _deck[_currentRound - 1];
    final deltas = <String, int>{
      for (final player in _players.values) player.id: 0,
    };
    final votesById = <String, int>{
      for (final id in _captionPlayerById.keys) id: 0,
    };
    for (final captionId in _captionVotes.values) {
      votesById[captionId] = (votesById[captionId] ?? 0) + 1;
    }
    final maxVotes = votesById.values.fold<int>(0, max);

    final entries = <CaptionEntry>[];
    for (final mapEntry in _captionPlayerById.entries) {
      final author = _players[mapEntry.value];
      if (author == null) continue;
      final votes = votesById[mapEntry.key] ?? 0;
      final points =
          votes * captionVotePoints +
          (maxVotes > 0 && votes == maxVotes ? captionWinnerBonus : 0);
      deltas[author.id] = (deltas[author.id] ?? 0) + points;
      entries.add(
        CaptionEntry(
          id: mapEntry.key,
          text: _captions[author.id] ?? '',
          authorId: author.id,
          authorName: author.name,
          votes: votes,
          points: points,
        ),
      );
    }
    entries.sort((a, b) {
      final byVotes = b.votes.compareTo(a.votes);
      return byVotes != 0 ? byVotes : a.id.compareTo(b.id);
    });
    if (maxVotes > 0 && entries.isNotEmpty) {
      final winner = entries.first;
      entries.removeAt(0);
      entries.insert(0, winner);
    }
    for (final player in _players.values) {
      player.score = max(0, player.score + (deltas[player.id] ?? 0));
    }
    final winners = maxVotes <= 0
        ? const <String>[]
        : <String>[
            for (final caption in entries)
              if (caption.votes == maxVotes) caption.id,
          ];
    final reveal = CaptionReveal(
      roundNumber: entry.roundNumber,
      photoId: entry.photo.photoId,
      ownerId: entry.ownerId,
      entries: List<CaptionEntry>.unmodifiable(entries),
      winnerIds: List<String>.unmodifiable(winners),
      scoreDeltas: Map<String, int>.unmodifiable(deltas),
    );
    _lastCaptionReveal = reveal;
    _phase = RoundPhase.captionReveal;
    return reveal;
  }

  // Make It Meme -----------------------------------------------------------

  void _assignSabotagePhoto(DeckEntry entry) {
    var nextPrompt = _random.nextInt(8);
    if (nextPrompt == _lastSabotagePromptIndex) {
      nextPrompt = (nextPrompt + 1 + _random.nextInt(7)) % 8;
    }
    _currentSabotagePromptIndex = nextPrompt;
    _lastSabotagePromptIndex = nextPrompt;
    for (final player in _players.values) {
      if (!player.connected) continue;
      _memeAssignments[player.id] = entry.photo;
      _memeSwaps[player.id] = 0;
    }
  }

  void _assignMemePhotos() {
    final connected = _players.values
        .where((player) => player.connected)
        .toList();
    for (final player in connected) {
      var next = _pickMemePhoto(player.id, allowUsed: false);
      // The permanent pool can run low in very long matches. Reuse older
      // unsubmitted photos before a round is ever allowed to stall.
      next ??= _pickMemePhoto(player.id, allowUsed: true);
      if (next == null) continue;
      _memeAssignments[player.id] = next;
      _activeHeldPhotos[player.id] = next.photoId;
      _memeSwaps[player.id] = 5;
    }
  }

  void _assignCaptionMatchHands() {
    final (start, end) = captionMatchPromptRange(_captionSpice);
    var availablePrompts = <int>[
      for (var i = start; i < end; i++)
        if (!_usedCaptionMatchPrompts.contains(i)) i,
    ];
    if (availablePrompts.isEmpty) {
      _usedCaptionMatchPrompts.removeWhere(
        (index) => index >= start && index < end,
      );
      availablePrompts = <int>[for (var i = start; i < end; i++) i];
    }
    final pickedPrompt =
        availablePrompts[_random.nextInt(availablePrompts.length)];
    _usedCaptionMatchPrompts.add(pickedPrompt);
    _currentCaptionMatchPromptIndex = pickedPrompt;

    final connected = _players.values
        .where((player) => player.connected)
        .toList();
    for (final player in connected) {
      _memeSwaps[player.id] = 1;
      _dealCaptionMatchHandForPlayer(player.id);
    }
  }

  List<PhotoCandidate> _dealCaptionMatchHandForPlayer(
    String playerId, {
    Set<String> excluded = const <String>{},
  }) {
    final hand = <PhotoCandidate>[];
    final handIds = <String>{};
    for (var slot = 0; slot < captionMatchHandSize; slot++) {
      // Prefer other players' unused vault photos, strictly excluding every
      // photo already held in any player's current hand.
      var next = _pickCaptionMatchPhoto(
        playerId,
        allowUsed: false,
        preferOthers: true,
        excluded: excluded,
      );
      next ??= _pickCaptionMatchPhoto(
        playerId,
        allowUsed: false,
        preferOthers: false,
        excluded: excluded,
      );
      next ??= _pickCaptionMatchPhoto(
        playerId,
        allowUsed: true,
        preferOthers: true,
        excluded: excluded,
      );
      next ??= _pickCaptionMatchPhoto(
        playerId,
        allowUsed: true,
        preferOthers: false,
        excluded: excluded,
      );
      if (next == null && excluded.isNotEmpty) {
        next = _pickCaptionMatchPhoto(
          playerId,
          allowUsed: true,
          preferOthers: true,
        );
        next ??= _pickCaptionMatchPhoto(
          playerId,
          allowUsed: true,
          preferOthers: false,
        );
      }
      if (next == null) break;
      if (handIds.add(next.photoId)) {
        hand.add(next);
        _activeCaptionMatchHeld
            .putIfAbsent(playerId, () => <String>{})
            .add(next.photoId);
      }
    }
    _captionMatchHands[playerId] = hand;
    if (hand.isNotEmpty) {
      _memeAssignments[playerId] = hand.first;
    }
    return hand;
  }

  PhotoCandidate? _pickCaptionMatchPhoto(
    String playerId, {
    required bool allowUsed,
    required bool preferOthers,
    Set<String> excluded = const <String>{},
  }) {
    final pool = _memeCandidatesFor(
      playerId,
      allowUsed: allowUsed,
      preferOthers: preferOthers,
      excluded: excluded,
    );
    if (pool.isEmpty) return null;
    if (allowUsed) {
      final recycled = pool
          .where((photo) => _memeSkippedPool.contains(photo.photoId))
          .toList();
      if (recycled.isNotEmpty) {
        return recycled[_random.nextInt(recycled.length)];
      }
    }
    return pool[_random.nextInt(pool.length)];
  }

  /// Photos nobody else is holding. Own photos are only used when every other
  /// player's pool is empty, which keeps the "make a meme from a friend" feel.
  List<PhotoCandidate> _memeCandidatesFor(
    String playerId, {
    required bool allowUsed,
    Set<String> excluded = const <String>{},
    bool preferOthers = true,
  }) {
    final others = <PhotoCandidate>[];
    final own = <PhotoCandidate>[];
    final held = <String>{
      ..._activeHeldPhotos.values,
      for (final handSet in _activeCaptionMatchHeld.values) ...handSet,
    };
    for (final player in _players.values) {
      if (!player.connected) continue;
      for (final photo in _photoQueue[player.id] ?? const <PhotoCandidate>[]) {
        if (held.contains(photo.photoId)) continue;
        if (!allowUsed && _usedPhotoIds.contains(photo.photoId)) continue;
        if (excluded.contains(photo.photoId)) continue;
        if (player.id == playerId) {
          own.add(photo);
        } else {
          others.add(photo);
        }
      }
    }
    if (preferOthers && others.isNotEmpty) return others;
    return <PhotoCandidate>[...others, ...own];
  }

  PhotoCandidate? _pickMemePhoto(
    String playerId, {
    required bool allowUsed,
    Set<String> excluded = const <String>{},
  }) {
    var pool = _memeCandidatesFor(
      playerId,
      allowUsed: allowUsed,
      excluded: excluded,
    );
    if (pool.isEmpty) return null;
    if (allowUsed) {
      // Recycle photos that were swapped away and never submitted first.
      final skipped = pool
          .where((photo) => _memeSkippedPool.contains(photo.photoId))
          .toList();
      if (skipped.isNotEmpty) pool = skipped;
    }
    return pool[_random.nextInt(pool.length)];
  }

  MemeAssignment? memeAssignmentFor(String playerId) {
    if (_activeMode == GameMode.captionMatch) {
      final hand = _captionMatchHands[playerId];
      if (hand == null || hand.isEmpty) return null;
      final first = hand.first;
      final firstOwner = _players[first.ownerId];
      return MemeAssignment(
        playerId: playerId,
        photoId: first.photoId,
        ownerId: first.ownerId,
        ownerName: firstOwner?.name ?? '',
        isPanorama: first.isPanorama,
        promptIndex: _currentCaptionMatchPromptIndex,
        hand: <CaptionMatchHandPhoto>[
          for (final item in hand)
            CaptionMatchHandPhoto(
              photoId: item.photoId,
              ownerId: item.ownerId,
              ownerName: _players[item.ownerId]?.name ?? '',
              isPanorama: item.isPanorama,
            ),
        ],
      );
    }
    final photo = _memeAssignments[playerId];
    if (photo == null) return null;
    final owner = _players[photo.ownerId];
    return MemeAssignment(
      playerId: playerId,
      photoId: photo.photoId,
      ownerId: photo.ownerId,
      ownerName: owner?.name ?? '',
      isPanorama: photo.isPanorama,
      promptIndex: _activeMode == GameMode.photoSabotage
          ? _currentSabotagePromptIndex
          : null,
    );
  }

  PhotoCandidate? memeAssignmentPhoto(String playerId) =>
      _memeAssignments[playerId];

  bool get allMemesSubmitted =>
      _phase == RoundPhase.captionWriting &&
      _players.values
          .where((player) => player.connected)
          .every((player) => _memes.containsKey(player.id));

  bool get allMemeVotesSubmitted {
    if (_phase != RoundPhase.captionVoting) return false;
    final memes = _memePlayerById.keys;
    for (final player in _players.values.where((p) => p.connected)) {
      for (final memeId in memes) {
        if (_memePlayerById[memeId] == player.id) continue;
        if (_memeVotes[memeId]?[player.id] == null) return false;
      }
    }
    return true;
  }

  bool isOwnMeme(String playerId, String memeId) =>
      _memePlayerById[memeId] == playerId;

  /// Stable display order for the voting loop: submissions arrive in player
  /// order, which keeps every phone in step.
  List<String> get memeIds => List<String>.unmodifiable(_memePlayerById.keys);

  String? memeAuthorFor(String memeId) => _memePlayerById[memeId];

  List<Player> eligibleVotersFor(String memeId) {
    final authorId = _memePlayerById[memeId];
    return List<Player>.unmodifiable(
      _players.values.where(
        (player) => player.connected && player.id != authorId,
      ),
    );
  }

  Set<String> voterIdsFor(String memeId) => Set<String>.unmodifiable(
    (_memeVotes[memeId] ?? const <String, MemeVote>{}).keys,
  );

  int voteCountFor(String memeId) => _memeVotes[memeId]?.length ?? 0;

  Map<String, int> voteSplitFor(String memeId) {
    final votes = _memeVotes[memeId] ?? const <String, MemeVote>{};
    return <String, int>{
      'up': votes.values.where((vote) => vote == MemeVote.up).length,
      'meh': votes.values.where((vote) => vote == MemeVote.meh).length,
      'down': votes.values.where((vote) => vote == MemeVote.down).length,
    };
  }

  bool allVotesFor(String memeId) {
    final authorId = _memePlayerById[memeId];
    if (authorId == null) return false;
    for (final player in _players.values) {
      if (!player.connected || player.id == authorId) continue;
      if (_memeVotes[memeId]?[player.id] == null) return false;
    }
    return true;
  }

  PhotoCandidate swapMemePhoto(String playerId) {
    _requirePlayer(playerId);
    if (_phase != RoundPhase.captionWriting) {
      throw const EngineException('wrong_phase', 'not writing memes');
    }
    if (_memes.containsKey(playerId)) {
      throw const EngineException('already_captioned', 'meme is locked');
    }
    final left = _memeSwaps[playerId] ?? 0;
    if (left <= 0) {
      throw const EngineException('no_swaps', 'no photo swaps left');
    }
    if (_activeMode == GameMode.captionMatch) {
      final oldHand = _captionMatchHands[playerId];
      if (oldHand == null || oldHand.isEmpty) {
        throw const EngineException('no_photo', 'no hand assigned');
      }
      final skip = _memeSkippedThisRound.putIfAbsent(playerId, () => <String>{});
      for (final item in oldHand) {
        skip.add(item.photoId);
        _memeSkippedPool.add(item.photoId);
      }
      _activeCaptionMatchHeld.remove(playerId);
      final newHand = _dealCaptionMatchHandForPlayer(playerId, excluded: skip);
      if (newHand.isEmpty) {
        throw const EngineException('no_swap_photo', 'no other photo available');
      }
      _memeSwaps[playerId] = left - 1;
      return newHand.first;
    }
    final current = _memeAssignments[playerId];
    if (current == null) {
      throw const EngineException('no_photo', 'no photo assigned');
    }

    // Swapping gives the old photo back to the pool. Only a submitted meme
    // makes a photo permanently used, so a heavy swap round never dries up.
    final skip = _memeSkippedThisRound.putIfAbsent(playerId, () => <String>{});
    skip.add(current.photoId);
    _memeSkippedPool.add(current.photoId);

    var next = _pickMemePhoto(playerId, allowUsed: false, excluded: skip);
    if (next == null) {
      // No unseen photo left for this player: cycle the skip list cleanly.
      skip.clear();
      next = _pickMemePhoto(playerId, allowUsed: false);
    }
    next ??= _pickMemePhoto(playerId, allowUsed: true, excluded: skip);
    if (next == null) {
      skip.clear();
      next = _pickMemePhoto(playerId, allowUsed: true);
    }
    if (next == null) {
      throw const EngineException('no_swap_photo', 'no other photo available');
    }
    _activeHeldPhotos[playerId] = next.photoId;
    _memeAssignments[playerId] = next;
    _memeSwaps[playerId] = left - 1;
    return next;
  }

  void submitMeme({
    required String playerId,
    required MemeTemplate template,
    required String topText,
    required String bottomText,
    required double snapY,
    List<SabotageStroke> strokes = const <SabotageStroke>[],
    List<SabotageSticker> stickers = const <SabotageSticker>[],
  }) {
    _requirePlayer(playerId);
    if (_phase != RoundPhase.captionWriting) {
      throw const EngineException('wrong_phase', 'not writing memes');
    }
    final assignment = _memeAssignments[playerId];
    if (assignment == null) {
      throw const EngineException('no_photo', 'no photo assigned');
    }
    if (_memes.containsKey(playerId)) {
      throw const EngineException('already_captioned', 'meme is locked');
    }
    final sabotage = _activeMode == GameMode.photoSabotage;
    final top = topText.trim();
    final bottom = bottomText.trim();
    if (sabotage) {
      if (strokes.isEmpty && stickers.isEmpty) {
        throw const EngineException('empty_drawing', 'draw something first');
      }
    } else {
      if (top.isEmpty && bottom.isEmpty) {
        throw const EngineException('empty_caption', 'write something first');
      }
      if (top.length > 70 || bottom.length > 70) {
        throw const EngineException('caption_too_long', 'keep it under 70');
      }
    }
    final id = 'meme-${_memeSerial++}';
    final meme = MemeSubmission(
      id: id,
      playerId: playerId,
      photoId: assignment.photoId,
      photoOwnerId: assignment.ownerId,
      template: template,
      topText: sabotage ? '' : top,
      bottomText: sabotage ? '' : bottom,
      snapY: sabotage ? 50 : snapY.clamp(10, 90),
      isSabotage: sabotage,
      strokes: sabotage ? strokes : const <SabotageStroke>[],
      stickers: sabotage ? stickers : const <SabotageSticker>[],
    );
    _memes[playerId] = meme;
    _memeIdByPlayer[playerId] = id;
    _memePlayerById[id] = playerId;
    // Submitting is the moment a photo becomes permanently used. A swap never
    // does this, so every unplayed photo stays available for a later round.
    _usedPhotoIds.add(assignment.photoId);
    _memeSkippedPool.remove(assignment.photoId);
    _activeHeldPhotos.remove(playerId);
  }

  /// Locks in the 1 selected photo from [playerId]'s 4-photo Caption Match
  /// hand. Only the chosen photo is marked as permanently used; the remaining
  /// unpicked photos immediately return to the available pool for later rounds.
  void submitCaptionMatch({
    required String playerId,
    required String photoId,
  }) {
    _requirePlayer(playerId);
    if (_phase != RoundPhase.captionWriting ||
        _activeMode != GameMode.captionMatch) {
      throw const EngineException('wrong_phase', 'not picking caption match');
    }
    if (_memes.containsKey(playerId)) {
      throw const EngineException('already_captioned', 'match choice is locked');
    }
    final hand = _captionMatchHands[playerId] ?? const <PhotoCandidate>[];
    final chosen = hand.where((item) => item.photoId == photoId).firstOrNull;
    if (chosen == null) {
      throw const EngineException('no_photo', 'photo not in hand');
    }
    final id = 'meme-${_memeSerial++}';
    final submission = MemeSubmission(
      id: id,
      playerId: playerId,
      photoId: chosen.photoId,
      photoOwnerId: chosen.ownerId,
      template: MemeTemplate.classic,
      topText: '',
      bottomText: '',
      snapY: 50,
      isCaptionMatch: true,
      promptIndex: _currentCaptionMatchPromptIndex,
    );
    _memes[playerId] = submission;
    _memeIdByPlayer[playerId] = id;
    _memePlayerById[id] = playerId;
    _usedPhotoIds.add(chosen.photoId);
    _memeSkippedPool.remove(chosen.photoId);
    for (final other in hand) {
      if (other.photoId != chosen.photoId &&
          !_usedPhotoIds.contains(other.photoId)) {
        _memeSkippedPool.add(other.photoId);
      }
    }
    _activeCaptionMatchHeld.remove(playerId);
  }

  void beginMemeVoting() {
    if (_phase != RoundPhase.captionWriting) {
      throw const EngineException('wrong_phase', 'not writing memes');
    }
    if (_memes.isEmpty) {
      throw const EngineException('no_captions', 'nothing to vote on');
    }
    _phase = RoundPhase.captionVoting;
  }

  void submitMemeVote({
    required String playerId,
    required String memeId,
    required MemeVote vote,
  }) {
    _requirePlayer(playerId);
    if (_phase != RoundPhase.captionVoting) {
      throw const EngineException('wrong_phase', 'not voting');
    }
    if (!_memePlayerById.containsKey(memeId)) {
      throw const EngineException('unknown_caption', 'meme not found');
    }
    if (_memePlayerById[memeId] == playerId) {
      throw const EngineException(
        'own_caption',
        'you cannot vote for yourself',
      );
    }
    final votes = _memeVotes.putIfAbsent(memeId, () => <String, MemeVote>{});
    if (votes.containsKey(playerId)) {
      throw const EngineException('already_voted', 'vote is locked');
    }
    votes[playerId] = vote;
  }

  MemeReveal finishMemeRound() {
    if (_phase != RoundPhase.captionWriting &&
        _phase != RoundPhase.captionVoting) {
      throw const EngineException('wrong_phase', 'no meme round running');
    }
    final entry = _deck[_currentRound - 1];
    final deltas = <String, int>{
      for (final player in _players.values) player.id: 0,
    };
    final scored =
        <
          ({
            MemeSubmission meme,
            Player author,
            Player? owner,
            int up,
            int meh,
            int down,
            int basePoints,
          })
        >[];
    for (final mapEntry in _memePlayerById.entries) {
      final meme = _memes[mapEntry.value];
      if (meme == null) continue;
      final author = _players[meme.playerId];
      final owner = _players[meme.photoOwnerId];
      if (author == null) continue;
      final votes = _memeVotes[mapEntry.key] ?? const <String, MemeVote>{};
      final up = votes.values.where((vote) => vote == MemeVote.up).length;
      final meh = votes.values.where((vote) => vote == MemeVote.meh).length;
      final down = votes.values.where((vote) => vote == MemeVote.down).length;
      final basePoints =
          up * memeUpPoints + meh * memeMehPoints + down * memeDownPoints;
      _memeUpVotesByPlayer[author.id] =
          (_memeUpVotesByPlayer[author.id] ?? 0) + up;
      scored.add((
        meme: meme,
        author: author,
        owner: owner,
        up: up,
        meh: meh,
        down: down,
        basePoints: basePoints,
      ));
    }
    final topBase = scored.isEmpty
        ? 0
        : scored.map((item) => item.basePoints).reduce(max);
    final entries = <MemeEntry>[];
    for (final item in scored) {
      var points = item.basePoints;
      if (topBase > 0 && item.basePoints == topBase) {
        points += memeWinnerBonus;
      }
      if (isFinalDoubleRound && points > 0) {
        points *= 2;
      }
      deltas[item.author.id] = (deltas[item.author.id] ?? 0) + points;
      entries.add(
        MemeEntry(
          id: item.meme.id,
          authorId: item.author.id,
          authorName: item.author.name,
          photoId: item.meme.photoId,
          photoOwnerId: item.meme.photoOwnerId,
          photoOwnerName: item.owner?.name ?? '',
          template: item.meme.template,
          topText: item.meme.topText,
          bottomText: item.meme.bottomText,
          snapY: item.meme.snapY,
          upVotes: item.up,
          mehVotes: item.meh,
          downVotes: item.down,
          points: points,
          isSabotage: item.meme.isSabotage,
          isCaptionMatch: item.meme.isCaptionMatch,
          promptIndex: item.meme.promptIndex,
          strokes: item.meme.strokes,
          stickers: item.meme.stickers,
        ),
      );
    }
    // Recycle any unpicked Caption Match hand photos from timed-out players.
    for (final hand in _captionMatchHands.values) {
      for (final item in hand) {
        if (!_usedPhotoIds.contains(item.photoId)) {
          _memeSkippedPool.add(item.photoId);
        }
      }
    }
    _activeCaptionMatchHeld.clear();
    _captionMatchHands.clear();
    entries.sort((a, b) {
      final byPoints = b.points.compareTo(a.points);
      if (byPoints != 0) return byPoints;
      final byUp = b.upVotes.compareTo(a.upVotes);
      if (byUp != 0) return byUp;
      return a.id.compareTo(b.id);
    });
    final maxPoints = entries.isEmpty ? 0 : entries.first.points;
    final winners = maxPoints > 0
        ? <String>[
            for (final entry in entries)
              if (entry.points == maxPoints) entry.id,
          ]
        : const <String>[];
    for (final player in _players.values) {
      player.score = max(0, player.score + (deltas[player.id] ?? 0));
    }
    _memeHistory.addAll(entries);
    final reveal = MemeReveal(
      roundNumber: entry.roundNumber,
      entries: List<MemeEntry>.unmodifiable(entries),
      winnerIds: List<String>.unmodifiable(winners),
      scoreDeltas: Map<String, int>.unmodifiable(deltas),
    );
    _lastMemeReveal = reveal;
    _phase = RoundPhase.captionReveal;
    return reveal;
  }

  // Time Traveler -----------------------------------------------------------

  bool get allTimelineGuessed {
    if (_phase != RoundPhase.timelineGuessing) return false;
    // The owner guesses their own photo too, so the round cannot close before
    // they have had the same turn as everyone else.
    return _players.values
        .where((player) => player.connected)
        .every((player) => _timelineGuesses.containsKey(player.id));
  }

  void submitTimelineGuess({
    required String playerId,
    required int year,
    required int month,
    required int elapsedMs,
  }) {
    _requirePlayer(playerId);
    if (_phase != RoundPhase.timelineGuessing) {
      throw const EngineException('wrong_phase', 'not guessing a date');
    }
    final now = _clock().year;
    if (year < 1970 || year > now + 1 || month < 1 || month > 12) {
      throw const EngineException('invalid_date', 'that date is out of range');
    }
    if (_timelineGuesses.containsKey(playerId)) {
      throw const EngineException('already_guessed', 'guess is locked');
    }
    _timelineGuesses[playerId] = TimelineGuess(
      playerId: playerId,
      year: year,
      month: month,
      elapsedMs: elapsedMs.clamp(0, 3600000),
    );
  }

  TimelineReveal finishTimelineRound({int durationMs = 30000}) {
    if (_phase != RoundPhase.timelineGuessing) {
      throw const EngineException('wrong_phase', 'not guessing a date');
    }
    final entry = _deck[_currentRound - 1];
    final actualYear = entry.photo.capturedYear;
    final actualMonth = entry.photo.capturedMonth;
    if (actualYear == null || actualMonth == null) {
      throw const EngineException('no_date', 'photo has no capture date');
    }
    final deltas = <String, int>{
      for (final player in _players.values) player.id: 0,
    };
    final entries = <TimelineEntry>[];
    String? closestId;
    String? furthestId;
    int? closestOff;
    int? furthestOff;
    int? closestMs;
    int? furthestMs;

    for (final player in _players.values) {
      final isOwner = player.id == entry.ownerId;
      final guess = _timelineGuesses[player.id];
      if (guess == null) {
        entries.add(
          TimelineEntry(
            playerId: player.id,
            playerName: player.name,
            points: 0,
            timedOut: true,
            isOwner: isOwner,
          ),
        );
        continue;
      }
      final monthsOff =
          ((guess.year - actualYear) * 12 + (guess.month - actualMonth)).abs();
      final accuracy = max(
        0,
        timelineAccuracyPoints - monthsOff * timelinePenaltyPerMonth,
      );
      final speed = max(
        0,
        timelineSpeedPoints -
            ((guess.elapsedMs / max(1, durationMs)) * timelineSpeedPoints)
                .round(),
      );
      final points = accuracy + speed;
      deltas[player.id] = points;
      entries.add(
        TimelineEntry(
          playerId: player.id,
          playerName: player.name,
          points: points,
          year: guess.year,
          month: guess.month,
          monthsOff: monthsOff,
          isOwner: isOwner,
        ),
      );
      if (closestOff == null ||
          monthsOff < closestOff ||
          (monthsOff == closestOff &&
              guess.elapsedMs < (closestMs ?? 1 << 30))) {
        closestId = player.id;
        closestOff = monthsOff;
        closestMs = guess.elapsedMs;
      }
      if (furthestOff == null ||
          monthsOff > furthestOff ||
          (monthsOff == furthestOff && guess.elapsedMs > (furthestMs ?? -1))) {
        furthestId = player.id;
        furthestOff = monthsOff;
        furthestMs = guess.elapsedMs;
      }
    }
    for (final player in _players.values) {
      player.score = max(0, player.score + (deltas[player.id] ?? 0));
    }
    entries.sort((a, b) {
      if (a.isOwner != b.isOwner) return a.isOwner ? 1 : -1;
      return (a.monthsOff ?? 9999).compareTo(b.monthsOff ?? 9999);
    });
    final reveal = TimelineReveal(
      roundNumber: entry.roundNumber,
      photoId: entry.photo.photoId,
      ownerId: entry.ownerId,
      actualYear: actualYear,
      actualMonth: actualMonth,
      entries: List<TimelineEntry>.unmodifiable(entries),
      scoreDeltas: Map<String, int>.unmodifiable(deltas),
      closestId: closestId,
      furthestId: furthestId,
    );
    _lastTimelineReveal = reveal;
    _phase = RoundPhase.timelineReveal;
    return reveal;
  }

  RoundReveal finishRound() {
    if (_phase != RoundPhase.guessing) {
      throw const EngineException('wrong_phase', 'not guessing');
    }
    timeoutRemaining();
    final entry = _deck[_currentRound - 1];
    final owner = _players[entry.ownerId]!;
    final guesses = _guesses.values.toList();

    var fooled = 0;
    GuessRecord? fastest;
    for (final guess in guesses) {
      if (guess.isOwnPhoto) {
        continue;
      }
      if (guess.isCorrect) {
        if (fastest == null || guess.elapsedMs < fastest.elapsedMs) {
          fastest = guess;
        }
      } else if (guess.guessedOwnerId.isNotEmpty) {
        fooled++;
      }
    }

    owner.wrongGuessCount += fooled;
    if (fooled > 0) {
      var bonus = mysteryBonusPerFooledOpponent * fooled;
      if (isFinalDoubleRound) bonus *= 2;
      owner.mysteryPointsEarned += bonus;
      _roundDeltas[entry.ownerId] = (_roundDeltas[entry.ownerId] ?? 0) + bonus;
    }
    if (entry.photo.isPlanted && _plantedOwnerId == entry.ownerId) {
      _plantedFooledCount += fooled;
    }

    for (final player in _players.values) {
      player.score += _roundDeltas[player.id] ?? 0;
    }

    final opponentGuesses = guesses.where((g) => !g.isOwnPhoto).toList();
    final correctOpponents = opponentGuesses.where((g) => g.isCorrect).length;
    final nobodyGuessed = opponentGuesses.isNotEmpty && correctOpponents == 0;
    final everyoneGuessed =
        opponentGuesses.isNotEmpty &&
        correctOpponents == opponentGuesses.length;

    MicroAward? micro;
    if (fastest != null) {
      micro = MicroAward(
        kind: MicroAwardKind.fastestGuess,
        playerId: fastest.playerId,
        playerName: _players[fastest.playerId]!.name,
        elapsedMs: fastest.elapsedMs,
      );
    } else if (nobodyGuessed) {
      micro = MicroAward(
        kind: MicroAwardKind.nobodyGuessed,
        playerId: entry.ownerId,
        playerName: owner.name,
      );
    } else if (everyoneGuessed) {
      micro = const MicroAward(kind: MicroAwardKind.everyoneGuessed);
    }

    final reveal = RoundReveal(
      roundNumber: entry.roundNumber,
      ownerId: entry.ownerId,
      photoId: entry.photo.photoId,
      isPlanted: entry.photo.isPlanted,
      guesses: List<GuessRecord>.unmodifiable(guesses),
      scoreDeltas: Map<String, int>.unmodifiable(_roundDeltas),
      streaks: Map<String, int>.unmodifiable(
        _players.map((id, p) => MapEntry(id, p.streak)),
      ),
      microAward: micro,
      nobodyGuessed: nobodyGuessed,
      everyoneGuessed: everyoneGuessed,
    );
    _lastReveal = reveal;
    _lastMicroAward = micro;
    _phase = RoundPhase.reveal;
    return reveal;
  }

  /// Closes the reveal. Moves to the podium after the last round, otherwise
  /// to the next countdown.
  void advanceAfterReveal() {
    if (_phase != RoundPhase.reveal &&
        _phase != RoundPhase.captionReveal &&
        _phase != RoundPhase.timelineReveal) {
      throw const EngineException('wrong_phase', 'not revealing');
    }
    if (_currentRound >= _deck.length) {
      _phase = RoundPhase.podium;
      return;
    }
    _phase = RoundPhase.countdown;
  }

  /// Opens the 10 second approve/reroll window. Returns the deadline in
  /// milliseconds since epoch.
  int extendGame({
    int extraRounds = defaultExtraRounds,
    int extraPhotos = defaultExtraPhotos,
  }) {
    if (_phase != RoundPhase.podium) {
      throw const EngineException('wrong_phase', 'match is not finished');
    }
    if (extraRounds < 1) {
      throw const EngineException(
        'invalid_extension',
        'extraRounds must be >= 1',
      );
    }
    _pendingExtension.clear();
    _roundsK += extraRounds;
    _photosNeeded = max(_photosNeeded, extraPhotos);
    _extendDeadlineMs = _clock().millisecondsSinceEpoch + extendWindowMs;
    _phase = RoundPhase.extendPrompt;
    return _extendDeadlineMs;
  }

  /// Player approved their extra photos. Anything not approved by the deadline
  /// is auto-approved from what they already hold.
  void submitExtensionPhotos(String playerId, List<PhotoCandidate> photos) {
    final player = _requirePlayer(playerId);
    if (_phase != RoundPhase.extendPrompt) {
      throw const EngineException('wrong_phase', 'no extension running');
    }
    if (photos.isEmpty) {
      throw const EngineException('no_photos', 'approve at least one photo');
    }
    final ids = <String>{};
    for (final photo in photos) {
      if (photo.ownerId != playerId) {
        throw const EngineException('wrong_owner', 'photo owner mismatch');
      }
      if (!ids.add(photo.photoId)) {
        throw const EngineException('duplicate_photo', 'photo id repeated');
      }
    }
    _pendingExtension[playerId] = List<PhotoCandidate>.of(photos);
    player.ready = true;
    if (_players.values.every((p) => p.ready)) {
      commitExtension();
    }
  }

  /// Auto-approves whatever is missing and appends the new rounds. Safe to
  /// call once the deadline passed; a no-op when nothing is pending.
  void handleExtensionTimeout() {
    if (_phase != RoundPhase.extendPrompt) {
      return;
    }
    if (_clock().millisecondsSinceEpoch < _extendDeadlineMs) {
      return;
    }
    commitExtension();
  }

  /// Appends the extension rounds and returns to countdown at round K + 1.
  void commitExtension() {
    if (_phase != RoundPhase.extendPrompt) {
      throw const EngineException('wrong_phase', 'no extension running');
    }
    for (final player in _players.values) {
      final extra = _pendingExtension[player.id];
      if (extra != null) {
        _photoQueue[player.id] = extra;
        _photoCursor[player.id] = 0;
      } else {
        // Fallback: reuse the photos this player has left, or their last set.
        final queue = _photoQueue[player.id] ?? const <PhotoCandidate>[];
        final cursor = _photoCursor[player.id] ?? 0;
        final remaining = queue.skip(cursor).toList();
        final fallback = remaining.isNotEmpty ? remaining : queue;
        _photoQueue[player.id] = List<PhotoCandidate>.of(fallback);
        _photoCursor[player.id] = 0;
      }
      player.ready = false;
    }
    _pendingExtension.clear();
    final extraRounds = _roundsK - _deck.length;
    _buildDeck(extraRounds);
    _phase = RoundPhase.countdown;
  }

  /// Commits an active extension prompt immediately if all connected players
  /// have already submitted their extra photos (e.g. after a disconnect).
  bool checkExtensionReady() {
    if (_phase != RoundPhase.extendPrompt) return false;
    final connected = _players.values.where((p) => p.connected).toList();
    if (connected.isEmpty ||
        !connected.every((p) => _pendingExtension.containsKey(p.id))) {
      return false;
    }
    commitExtension();
    return true;
  }

  void recordScreenshot(String playerId) {
    final player = _requirePlayer(playerId);
    player.screenshotCount += 1;
    _lastMicroAward = MicroAward(
      kind: MicroAwardKind.screenshot,
      playerId: player.id,
      playerName: player.name,
    );
  }

  /// Champion, Quickest Draw, Unstoppable, Unguessable Photo (the owner whose
  /// photos drew the most wrong guesses), Paparazzi (only when someone took a
  /// screenshot) and Smooth Planter (only when the planted photo fooled at
  /// least one opponent).
  List<MatchAward> buildPodiumAwards() {
    final awards = <MatchAward>[];
    final all = _players.values.toList();
    if (all.isEmpty) {
      return awards;
    }

    final champion = _best(
      all.where((p) => p.score > 0).toList(),
      (p) => p.score,
      tieBreaker: (p) => p.correctCount * 1000 + p.longestStreak,
    );
    if (champion != null) {
      awards.add(
        MatchAward(
          kind: MatchAwardKind.champion,
          playerId: champion.id,
          playerName: champion.name,
          value: champion.score,
        ),
      );
    }

    final multiCorrect = all
        .where((p) => p.correctCount >= 2 && (p.averageCorrectMs ?? 0) > 0)
        .toList();
    final singleCorrect = all
        .where((p) => p.correctCount > 0 && (p.averageCorrectMs ?? 0) > 0)
        .toList();
    final quickPool = multiCorrect.isNotEmpty ? multiCorrect : singleCorrect;
    final quick = _best(
      quickPool,
      (p) => p.averageCorrectMs!,
      lowerIsBetter: true,
      tieBreaker: (p) => p.correctCount,
    );
    if (quick != null) {
      awards.add(
        MatchAward(
          kind: MatchAwardKind.quickestDraw,
          playerId: quick.id,
          playerName: quick.name,
          value: quick.averageCorrectMs,
        ),
      );
    }

    final unstoppable = _best(
      all.where((p) => p.longestStreak >= 2).toList(),
      (p) => p.longestStreak,
      tieBreaker: (p) => p.correctCount,
    );
    if (unstoppable != null) {
      awards.add(
        MatchAward(
          kind: MatchAwardKind.unstoppable,
          playerId: unstoppable.id,
          playerName: unstoppable.name,
          value: unstoppable.longestStreak,
        ),
      );
    }

    final mystery = _best(
      all.where((p) => p.wrongGuessCount > 0).toList(),
      (p) => p.wrongGuessCount,
      tieBreaker: (p) => p.score,
    );
    if (mystery != null) {
      awards.add(
        MatchAward(
          kind: MatchAwardKind.masterOfMystery,
          playerId: mystery.id,
          playerName: mystery.name,
          value: mystery.wrongGuessCount,
        ),
      );
    }

    final paparazzi = _best(
      all.where((p) => p.screenshotCount > 0).toList(),
      (p) => p.screenshotCount,
      tieBreaker: (p) => p.score,
    );
    if (paparazzi != null) {
      awards.add(
        MatchAward(
          kind: MatchAwardKind.paparazzi,
          playerId: paparazzi.id,
          playerName: paparazzi.name,
          value: paparazzi.screenshotCount,
        ),
      );
    }

    if (_plantedFooledCount >= 1 &&
        _plantedOwnerId != null &&
        _players.containsKey(_plantedOwnerId)) {
      final owner = _players[_plantedOwnerId]!;
      awards.add(
        MatchAward(
          kind: MatchAwardKind.smoothPlanter,
          playerId: owner.id,
          playerName: owner.name,
          value: _plantedFooledCount,
        ),
      );
    }

    final crowdFavorite = _best(
      all.where((p) => (_memeUpVotesByPlayer[p.id] ?? 0) >= 1).toList(),
      (p) => _memeUpVotesByPlayer[p.id] ?? 0,
      tieBreaker: (p) => p.score,
    );
    if (crowdFavorite != null) {
      awards.add(
        MatchAward(
          kind: MatchAwardKind.crowdFavorite,
          playerId: crowdFavorite.id,
          playerName: crowdFavorite.name,
          value: _memeUpVotesByPlayer[crowdFavorite.id] ?? 0,
        ),
      );
    }
    return List<MatchAward>.unmodifiable(awards);
  }

  /// Highest value wins; ties use [tieBreaker] (higher wins) so the host does
  /// not win every tie automatically. When [lowerIsBetter] the smallest value
  /// wins.
  Player? _best(
    List<Player> candidates,
    int Function(Player) value, {
    bool lowerIsBetter = false,
    int Function(Player)? tieBreaker,
  }) {
    Player? best;
    var bestValue = 0;
    var bestTie = 0;
    for (final candidate in candidates) {
      final v = value(candidate);
      final t = tieBreaker?.call(candidate) ?? 0;
      final better =
          best == null ||
          (lowerIsBetter ? v < bestValue : v > bestValue) ||
          (v == bestValue && t > bestTie);
      if (better) {
        best = candidate;
        bestValue = v;
        bestTie = t;
      }
    }
    return best;
  }

  Map<String, dynamic> buildStateSnapshot() => <String, dynamic>{
    'phase': _phase.name,
    'config': config.toJson(),
    'roundsK': _roundsK,
    'photosNeeded': _photosNeeded,
    'currentRound': _currentRound,
    'totalRounds': _deck.length,
    'roundStartedAtMs': _roundStartedAtMs,
    'extendDeadlineMs': _extendDeadlineMs,
    'plantedThisGame': _plantedThisGame,
    'players': _players.values.map((p) => p.toJson()).toList(),
    'currentEntry': currentEntry?.toJson(),
    'guesses': _guesses.values.map((g) => g.toJson()).toList(),
    'lastReveal': _lastReveal?.toJson(),
    'mode': _mode.name,
    'activeMode': _activeMode.name,
    'captionReveal': _lastCaptionReveal?.toJson(),
    'timelineReveal': _lastTimelineReveal?.toJson(),
  };

  Player _requirePlayer(String id) {
    final player = _players[id];
    if (player == null) {
      throw EngineException('unknown_player', 'no player $id');
    }
    return player;
  }
}
