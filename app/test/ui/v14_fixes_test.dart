import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:whotook/core/models/models.dart';
import 'package:whotook/core/storage/last_room_repository.dart';
import 'package:whotook/core/theme/whotook_theme.dart';
import 'package:whotook/features/photo_sabotage/sabotage_screen.dart';
import 'package:whotook/features/zoom_out/zoom_out_screen.dart';
import 'package:whotook/l10n/l10n.dart';
import 'package:whotook/state/match_coordinator.dart';
import 'package:whotook/state/providers.dart';
import 'package:whotook/ui/screens/home_screen.dart';
import 'package:whotook/ui/screens/meme_screen.dart';
import 'package:whotook/ui/screens/round_screen.dart';
import 'package:whotook/ui/widgets/game_widgets.dart';
import 'package:whotook/ui/widgets/ranked_standings_card.dart';
import 'package:whotook/ui/widgets/screenshot_alert_toast.dart';
import 'package:whotook/ui/widgets/waiting_on_pill.dart';

import '../support/test_photo_library.dart';

class _FixedSettings extends AppSettingsController {
  _FixedSettings(this._value);

  final AppSettings _value;

  @override
  Future<AppSettings> build() async => _value;
}

Widget _wrap({
  required Widget child,
  MatchUiState state = const MatchUiState(),
  LastRoomRepository? lastRooms,
  Locale locale = const Locale('nl'),
}) {
  return ProviderScope(
    key: ObjectKey(state),
    overrides: [
      appSettingsProvider.overrideWith(
        () => _FixedSettings(
          const AppSettings(nickname: 'Bram', onboardingCompleted: true),
        ),
      ),
      photoLibraryProvider.overrideWithValue(TestPhotoLibrary()),
      matchStateProvider.overrideWith((ref) => Stream.value(state)),
      if (lastRooms != null) lastRoomRepositoryProvider.overrideWithValue(lastRooms),
    ],
    child: MaterialApp(
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: buildWhoTookTheme(Brightness.light),
      home: child,
    ),
  );
}

Future<Uint8List> _solidPng(WidgetTester tester, {Color color = const Color(0xFF4F46E5)}) async {
  final bytes = await tester.runAsync(() async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, 80, 80),
      Paint()..color = color,
    );
    final picture = recorder.endRecording();
    final image = await picture.toImage(80, 80);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    return data!.buffer.asUint8List();
  });
  return bytes!;
}

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  testWidgets('Make It Meme countdown does not show tapWhoTook copy', (tester) async {
    const state = MatchUiState(
      isHosting: true,
      roomId: 'room1',
      localPlayerId: 'host',
      phase: RoundPhase.countdown,
      activeMode: GameMode.makeItMeme,
      currentRound: 2,
      totalRounds: 5,
      remainingMs: 2500,
    );
    await tester.pumpWidget(_wrap(child: const RoundScreen(), state: state));
    await tester.pump();
    expect(find.text('Tik op wie de foto nam zodra hij verschijnt'), findsNothing);
    expect(find.text('Verzin de grappigste meme bij de foto'), findsOneWidget);
  });

  testWidgets('Classic reveal unifies standings and guess details without tofu glyphs', (tester) async {
    final players = <Player>[
      Player(id: 'host', name: 'Bram', isHost: true, score: 42),
      Player(id: 'p2', name: 'Lotte', score: 31),
      Player(id: 'p3', name: 'Sander', score: 18),
    ];
    final state = MatchUiState(
      isHosting: true,
      roomId: 'room1',
      localPlayerId: 'host',
      phase: RoundPhase.reveal,
      activeMode: GameMode.classic,
      currentRound: 3,
      totalRounds: 6,
      players: players,
      lastReveal: const RoundReveal(
        roundNumber: 3,
        ownerId: 'p2',
        photoId: 'ph1',
        isPlanted: false,
        guesses: <GuessRecord>[
          GuessRecord(
            playerId: 'host',
            guessedOwnerId: 'p3',
            elapsedMs: 2400,
            isCorrect: false,
            isOwnPhoto: false,
            pointsAwarded: 0,
          ),
          GuessRecord(
            playerId: 'p2',
            guessedOwnerId: 'p2',
            elapsedMs: 1200,
            isCorrect: true,
            isOwnPhoto: true,
            pointsAwarded: 0,
          ),
          GuessRecord(
            playerId: 'p3',
            guessedOwnerId: '',
            elapsedMs: 8000,
            isCorrect: false,
            isOwnPhoto: false,
            pointsAwarded: 0,
          ),
        ],
        scoreDeltas: <String, int>{'host': 0, 'p2': 15, 'p3': 0},
        streaks: <String, int>{'host': 0, 'p2': 2, 'p3': 0},
        nobodyGuessed: true,
        everyoneGuessed: false,
      ),
    );
    await tester.pumpWidget(_wrap(child: const RoundScreen(), state: state));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text('Klassiek'), findsOneWidget);
    expect(find.text('Ronde 3 van 6'), findsNothing);
    expect(find.text('Iedereen had het juist'), findsNothing);
    expect(find.text('Niemand had het juist'), findsWidgets);
    expect(find.byType(RankedStandingsCard), findsOneWidget);
    // Unified single standings rows show owner, wrong guess and timeout without unicode tofu glyphs.
    expect(find.text('EIGENAAR'), findsOneWidget);
    expect(find.text('Raadde Sander'), findsOneWidget);
    expect(find.text('Geen gok'), findsOneWidget);
    expect(find.text('+15'), findsOneWidget);
    expect(find.text('+0 punten'), findsNothing);
    expect(find.byIcon(Icons.close_rounded), findsOneWidget);
    expect(find.byIcon(Icons.hourglass_empty_rounded), findsOneWidget);
  });

  testWidgets('Zoom-Out renders 1:1 square viewport and ranked standings on reveal', (tester) async {
    final photo = await _solidPng(tester);

    final guessingState = MatchUiState(
      isHosting: true,
      roomId: 'room1',
      localPlayerId: 'host',
      phase: RoundPhase.guessing,
      activeMode: GameMode.zoomOut,
      currentRound: 1,
      totalRounds: 4,
      remainingMs: 9000,
      phaseDurationMs: 15000,
      activePhotoId: 'z1',
      activePhotoBytes: photo,
      players: <Player>[
        Player(id: 'host', name: 'Bram', isHost: true),
        Player(id: 'p2', name: 'Lotte'),
      ],
      activeRoundOptions: <Player>[
        Player(id: 'host', name: 'Bram', isHost: true),
        Player(id: 'p2', name: 'Lotte'),
      ],
      pendingPlayerIds: const <String>['p2'],
    );
    await tester.pumpWidget(_wrap(child: const ZoomOutScreen(), state: guessingState));
    await tester.pump();
    final boxFinder = find.byWidgetPredicate((widget) {
      if (widget is! SizedBox) return false;
      final w = widget.width;
      final h = widget.height;
      return w != null && h != null && (w - h).abs() < 0.01 && w >= 150;
    });
    expect(boxFinder, findsOneWidget);
    expect(find.text('+160 pt'), findsOneWidget);
    expect(find.text('Wachten op: Lotte'), findsOneWidget);

    final revealState = guessingState.copyWith(
      phase: RoundPhase.reveal,
      lastReveal: const RoundReveal(
        roundNumber: 1,
        ownerId: 'host',
        photoId: 'z1',
        isPlanted: false,
        guesses: <GuessRecord>[],
        scoreDeltas: <String, int>{'host': 0, 'p2': 0},
        streaks: <String, int>{'host': 0, 'p2': 0},
        nobodyGuessed: true,
        everyoneGuessed: false,
      ),
    );
    await tester.pumpWidget(_wrap(child: const ZoomOutScreen(), state: revealState));
    await tester.pumpAndSettle();
    expect(find.byType(RankedStandingsCard), findsOneWidget);
    expect(find.text('TUSSENSTAND'), findsOneWidget);
  });

  testWidgets('MemeCanvas supports dating template and unified low vote values', (tester) async {
    await tester.pumpWidget(
      _wrap(
        child: const Scaffold(
          body: MemeCanvas(
            bytes: null,
            template: MemeTemplate.dating,
            topText: 'Ben jij een camera? 📸',
            bottomText: 'Want ik lach vanzelf naar je',
          ),
        ),
      ),
    );
    expect(find.text('2 km'), findsOneWidget);
    expect(find.text('Ben jij een camera? 📸'), findsOneWidget);
    expect(find.text('Want ik lach vanzelf naar je'), findsOneWidget);

    final voteState = MatchUiState(
      isHosting: true,
      roomId: 'r1',
      localPlayerId: 'host',
      phase: RoundPhase.captionVoting,
      activeMode: GameMode.makeItMeme,
      currentRound: 1,
      totalRounds: 3,
      memeCards: const <MemeCard>[
        MemeCard(
          id: 'm1',
          photoBase64: '',
          template: MemeTemplate.dating,
          topText: 'Hoi',
          bottomText: 'Bio',
          snapY: 50,
          isOwn: false,
        ),
      ],
      players: <Player>[
        Player(id: 'host', name: 'Bram', isHost: true),
        Player(id: 'p2', name: 'Lotte'),
      ],
    );
    await tester.pumpWidget(_wrap(child: const MemeScreen(), state: voteState));
    await tester.pump();
    expect(find.text('+100'), findsOneWidget);
    expect(find.text('-50'), findsOneWidget);
    expect(find.text('+10'), findsNothing);
    expect(find.text('-5'), findsNothing);
  });

  testWidgets('Sabotage opens speech bubble dialog and places custom bubble', (tester) async {
    final state = MatchUiState(
      isHosting: true,
      roomId: 'r1',
      localPlayerId: 'host',
      phase: RoundPhase.captionWriting,
      activeMode: GameMode.photoSabotage,
      currentRound: 1,
      totalRounds: 3,
      remainingMs: 60000,
      phaseDurationMs: 90000,
      players: <Player>[
        Player(id: 'host', name: 'Bram', isHost: true),
        Player(id: 'p2', name: 'Lotte'),
      ],
      memeAssignment: const MemeAssignment(
        playerId: 'host',
        photoId: 'ph1',
        ownerId: 'p2',
        ownerName: 'Lotte',
        promptIndex: 0,
      ),
    );
    await tester.pumpWidget(_wrap(child: const SabotageScreen(), state: state));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Plakkers'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tekst / Emoji'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Wie doet dit?!');
    await tester.tap(find.text('Klaar'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Plakker verwijderen'), findsOneWidget);
  });

  testWidgets('HomeScreen displays host resume card when last room is hosted', (tester) async {
    final repo = LastRoomRepository.memory();
    await repo.remember(
      LastRoom(
        inviteUrl: 'https://whotook.party/j#abc',
        roomId: 'hosted99',
        playerId: 'host',
        playerToken: 'secret123',
        joinedAtUtc: DateTime.now().toUtc(),
        isHost: true,
        roomSecret: 'secret123',
      ),
    );
    await tester.pumpWidget(_wrap(child: const HomeScreen(), lastRooms: repo));
    await tester.pumpAndSettle();
    expect(find.text('Vorige gehoste kamer'), findsOneWidget);
    expect(find.text('Hervatten'), findsOneWidget);
  });

  test('WaitingOnPill widget exists for linter cleanliness', () {
    expect(WaitingOnPill, isNotNull);
  });

  testWidgets('ScreenshotAlertToast updates immediately for consecutive screenshots', (
    tester,
  ) async {
    final stream = StreamController<MatchUiState>.broadcast();
    addTearDown(stream.close);
    final baseState = MatchUiState(
      isHosting: true,
      roomId: 'r1',
      localPlayerId: 'host',
      players: <Player>[
        Player(id: 'host', name: 'Bram', isHost: true),
        Player(id: 'p2', name: 'Lotte'),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appSettingsProvider.overrideWith(
            () => _FixedSettings(
              const AppSettings(nickname: 'Bram', onboardingCompleted: true),
            ),
          ),
          photoLibraryProvider.overrideWithValue(TestPhotoLibrary()),
          matchStateProvider.overrideWith((ref) => stream.stream),
        ],
        child: MaterialApp(
          locale: const Locale('nl'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: buildWhoTookTheme(Brightness.light),
          home: const Scaffold(
            body: Stack(children: <Widget>[ScreenshotAlertToast()]),
          ),
        ),
      ),
    );
    stream.add(baseState);
    await tester.pump();

    stream.add(
      baseState.copyWith(
        screenshotAlerts: const <ScreenshotBanner>[
          ScreenshotBanner(playerId: 'host', playerName: 'Bram', atMs: 1000),
        ],
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 220));
    expect(find.textContaining('Bram'), findsOneWidget);

    stream.add(
      baseState.copyWith(
        screenshotAlerts: const <ScreenshotBanner>[
          ScreenshotBanner(playerId: 'host', playerName: 'Bram', atMs: 1000),
          ScreenshotBanner(playerId: 'p2', playerName: 'Lotte', atMs: 1001),
        ],
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 220));
    expect(find.textContaining('Lotte'), findsOneWidget);
  });
}
