import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:whotook/core/media/photo_memory_cache.dart';
import 'package:whotook/core/models/models.dart';
import 'package:whotook/core/theme/whotook_theme.dart';
import 'package:whotook/features/caption_match/caption_match_screen.dart';
import 'package:whotook/features/caption_match/caption_prompt_card.dart';
import 'package:whotook/features/caption_match/caption_prompts.dart';
import 'package:whotook/l10n/generated/app_localizations_en.dart';
import 'package:whotook/l10n/generated/app_localizations_nl.dart';
import 'package:whotook/l10n/l10n.dart';
import 'package:whotook/state/match_coordinator.dart';
import 'package:whotook/state/providers.dart';
import 'package:whotook/ui/screens/setup/mode_setup_screen.dart';
import 'package:whotook/ui/screens/setup/rounds_setup_screen.dart';
import 'package:whotook/ui/widgets/mode_picker.dart';

import '../support/test_photo_library.dart';

class _FixedSettings extends AppSettingsController {
  _FixedSettings(this._value);

  final AppSettings _value;

  @override
  Future<AppSettings> build() async => _value;
}

Future<Uint8List> _solidPng(
  WidgetTester tester, {
  required Color color,
}) async {
  final bytes = await tester.runAsync(() async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawRect(const Rect.fromLTWH(0, 0, 120, 120), Paint()..color = color);
    canvas.drawCircle(
      const Offset(60, 60),
      28,
      Paint()..color = Colors.white.withValues(alpha: 0.35),
    );
    final picture = recorder.endRecording();
    final image = await picture.toImage(120, 120);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    return data!.buffer.asUint8List();
  });
  return bytes!;
}

Widget _wrapScreen({
  required Widget child,
  required MatchUiState state,
  Locale locale = const Locale('en'),
}) {
  return ProviderScope(
    key: ObjectKey(<Object>[state, locale]),
    overrides: [
      appSettingsProvider.overrideWith(
        () => _FixedSettings(
          const AppSettings(nickname: 'Bram', onboardingCompleted: true),
        ),
      ),
      photoLibraryProvider.overrideWithValue(TestPhotoLibrary()),
      matchStateProvider.overrideWith((ref) => Stream.value(state)),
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

Future<void> _seedHandPhotos(WidgetTester tester) async {
  const palette = <Color>[
    Color(0xFFE76F51),
    Color(0xFF2A9D8F),
    Color(0xFF457B9D),
    Color(0xFFF4A261),
  ];
  for (var i = 0; i < 4; i++) {
    final bytes = await _solidPng(tester, color: palette[i]);
    PhotoMemoryCache.instance.put('cm-photo-$i', bytes);
  }
}

MatchUiState _selectionState({bool submitted = false}) {
  final players = <Player>[
    Player(id: 'host', name: 'Bram', avatarColorIndex: 0, isHost: true),
    Player(id: 'p2', name: 'Noor', avatarColorIndex: 1),
    Player(id: 'p3', name: 'Stijn', avatarColorIndex: 2),
    Player(id: 'p4', name: 'Lotte', avatarColorIndex: 3),
  ];
  return MatchUiState(
    isHosting: true,
    roomId: 'ROOM1',
    localPlayerId: 'host',
    config: const MatchConfig(mode: GameMode.captionMatch, roundsK: 8),
    activeMode: GameMode.captionMatch,
    phase: RoundPhase.captionWriting,
    currentRound: 2,
    totalRounds: 8,
    remainingMs: 14000,
    phaseDurationMs: 20000,
    memeSwapsLeft: 1,
    players: players,
    memeSubmissions: submitted ? 2 : 1,
    memeSubmitted: submitted,
    memeAssignment: const MemeAssignment(
      playerId: 'host',
      photoId: 'cm-photo-0',
      ownerId: 'p2',
      ownerName: 'Noor',
      promptIndex: 1,
      hand: <CaptionMatchHandPhoto>[
        CaptionMatchHandPhoto(
          photoId: 'cm-photo-0',
          ownerId: 'p2',
          ownerName: 'Noor',
        ),
        CaptionMatchHandPhoto(
          photoId: 'cm-photo-1',
          ownerId: 'p3',
          ownerName: 'Stijn',
        ),
        CaptionMatchHandPhoto(
          photoId: 'cm-photo-2',
          ownerId: 'p4',
          ownerName: 'Lotte',
        ),
        CaptionMatchHandPhoto(
          photoId: 'cm-photo-3',
          ownerId: 'p2',
          ownerName: 'Noor',
        ),
      ],
    ),
  );
}

MatchUiState _votingState({bool afkEligible = false}) {
  final players = <Player>[
    Player(id: 'host', name: 'Bram', avatarColorIndex: 0, isHost: true),
    Player(id: 'p2', name: 'Noor', avatarColorIndex: 1),
    Player(id: 'p3', name: 'Stijn', avatarColorIndex: 2),
  ];
  return MatchUiState(
    isHosting: true,
    roomId: 'ROOM1',
    localPlayerId: 'host',
    config: const MatchConfig(mode: GameMode.captionMatch, roundsK: 8),
    activeMode: GameMode.captionMatch,
    phase: RoundPhase.captionVoting,
    currentRound: 2,
    totalRounds: 8,
    remainingMs: afkEligible ? 12000 : 20000,
    phaseDurationMs: 25000,
    players: players,
    memeFocusId: 'm-1',
    memeCards: const <MemeCard>[
      MemeCard(
        id: 'm-1',
        authorId: 'p2',
        authorName: 'Noor',
        photoId: 'cm-photo-1',
        photoBase64: '',
        photoOwnerName: 'Stijn',
        template: MemeTemplate.classic,
        topText: '',
        bottomText: '',
        snapY: 50,
        isOwn: false,
        isCaptionMatch: true,
        promptIndex: 0,
      ),
    ],
  );
}

MatchUiState _revealState() {
  return MatchUiState(
    isHosting: true,
    roomId: 'ROOM1',
    localPlayerId: 'host',
    config: const MatchConfig(mode: GameMode.captionMatch, roundsK: 8),
    activeMode: GameMode.captionMatch,
    phase: RoundPhase.captionReveal,
    currentRound: 2,
    totalRounds: 8,
    players: <Player>[
      Player(
        id: 'p2',
        name: 'Noor',
        avatarColorIndex: 1,
        score: 25,
      ),
      Player(
        id: 'host',
        name: 'Bram',
        avatarColorIndex: 0,
        isHost: true,
        score: 10,
      ),
    ],
    lastMemeReveal: const MemeReveal(
      roundNumber: 2,
      winnerIds: <String>['p2'],
      scoreDeltas: <String, int>{'p2': 25, 'host': 10},
      entries: <MemeEntry>[
        MemeEntry(
          id: 'm-1',
          authorId: 'p2',
          authorName: 'Noor',
          photoId: 'cm-photo-0',
          photoOwnerId: 'p3',
          photoOwnerName: 'Stijn',
          template: MemeTemplate.classic,
          topText: '',
          bottomText: '',
          snapY: 50,
          upVotes: 2,
          mehVotes: 0,
          downVotes: 0,
          points: 25,
          isCaptionMatch: true,
          promptIndex: 0,
        ),
        MemeEntry(
          id: 'm-2',
          authorId: 'host',
          authorName: 'Bram',
          photoId: 'cm-photo-2',
          photoOwnerId: 'p4',
          photoOwnerName: 'Lotte',
          template: MemeTemplate.classic,
          topText: '',
          bottomText: '',
          snapY: 50,
          upVotes: 1,
          mehVotes: 0,
          downVotes: 0,
          points: 10,
          isCaptionMatch: true,
          promptIndex: 0,
        ),
      ],
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  test('prompt deck has 105 unique non-empty prompts across 3 spice tiers in EN and NL', () {
    expect(kCaptionMatchPromptCount, 105);

    final en = AppLocalizationsEn();
    final nl = AppLocalizationsNl();
    final enSet = <String>{};
    final nlSet = <String>{};

    for (final tier in CaptionSpice.values) {
      final (start, end) = captionMatchPromptRange(tier);
      expect(end - start, 35, reason: '$tier must have 35 prompts');
      for (var i = start; i < end; i++) {
        final pEn = captionMatchPrompt(en, i);
        final pNl = captionMatchPrompt(nl, i);
        expect(pEn.trim(), isNotEmpty, reason: 'empty EN prompt at $i');
        expect(pNl.trim(), isNotEmpty, reason: 'empty NL prompt at $i');
        expect(pEn.contains('—') || pEn.contains('–'), isFalse, reason: 'dash in EN prompt $i');
        expect(pNl.contains('—') || pNl.contains('–'), isFalse, reason: 'dash in NL prompt $i');
        expect(enSet.add(pEn), isTrue, reason: 'duplicate EN prompt $i: $pEn');
        expect(nlSet.add(pNl), isTrue, reason: 'duplicate NL prompt $i: $pNl');
      }
    }

    for (var round = 1; round <= 6; round++) {
      expect(captionMatchSplashPrompt(en, round), isNotEmpty);
      expect(captionMatchSplashPrompt(nl, round), isNotEmpty);
    }
  });

  testWidgets('Caption Match selection grid, zoom lightbox and submitted view', (
    tester,
  ) async {
    await _seedHandPhotos(tester);
    final view = tester.view;
    view.physicalSize = const Size(390, 844);
    view.devicePixelRatio = 1;
    addTearDown(() {
      view.resetPhysicalSize();
      view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      _wrapScreen(
        child: const CaptionMatchScreen(),
        state: _selectionState(),
      ),
    );
    await tester.pump();

    expect(find.byType(CaptionPromptCard), findsOneWidget);
    expect(find.text('CAPTION'), findsOneWidget);
    expect(
      find.text(AppLocalizationsEn().captionMatchPrompt1),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.zoom_in_rounded), findsNWidgets(4));

    // Hand swap button is visible alongside Lock In button.
    expect(find.text('New 4 photos'), findsOneWidget);
    final lockInFinder = find.text('Lock in photo');
    expect(lockInFinder, findsOneWidget);

    // Tapping zoom icon opens photo lightbox without throwing.
    await tester.tap(find.byIcon(Icons.zoom_in_rounded).first);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('photo-lightbox')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey<String>('photo-lightbox-close')));
    await tester.pumpAndSettle();

    // Tapping a hand photo selects it (shows checkmark).
    await tester.tap(find.byKey(const ValueKey<String>('cm-photo-0')).first);
    await tester.pump();
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);

    // Submitted state displays confirmation and waiting counter.
    await tester.pumpWidget(
      _wrapScreen(
        child: const CaptionMatchScreen(),
        state: _selectionState(submitted: true),
      ),
    );
    await tester.pump();
    expect(
      find.text('Photo locked in! Waiting for the rest...'),
      findsOneWidget,
    );
    expect(find.text('Waiting for players: 2/4'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Caption Match voting shows Prompt + Polaroid card and AFK skip', (
    tester,
  ) async {
    await _seedHandPhotos(tester);
    final view = tester.view;
    view.physicalSize = const Size(412, 915);
    view.devicePixelRatio = 1;
    addTearDown(() {
      view.resetPhysicalSize();
      view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      _wrapScreen(
        child: const CaptionMatchScreen(),
        state: _votingState(afkEligible: true),
      ),
    );
    await tester.pump();

    expect(find.byType(CaptionMatchCreationCard), findsOneWidget);
    expect(find.text('+10'), findsOneWidget);
    expect(find.text('0'), findsOneWidget);
    expect(find.text('-5'), findsOneWidget);
    expect(find.text('End voting / Skip AFK'), findsNothing);
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(find.text('End voting / Skip AFK'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Caption Match reveal displays winning combo and podium controls', (
    tester,
  ) async {
    await _seedHandPhotos(tester);
    final view = tester.view;
    view.physicalSize = const Size(412, 915);
    view.devicePixelRatio = 1;
    addTearDown(() {
      view.resetPhysicalSize();
      view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      _wrapScreen(
        child: const CaptionMatchScreen(),
        state: _revealState(),
      ),
    );
    await tester.pump();

    expect(find.byType(CaptionMatchCreationCard), findsOneWidget);
    expect(find.text('Noor'), findsNWidgets(2));
    expect(find.text('Save combo'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Next Round'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Next Round'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final size in const <Size>[Size(375, 667), Size(412, 915)]) {
    testWidgets(
      'ModeSetupScreen and CaptionMatchScreen have zero overflow at ${size.width.toInt()}x${size.height.toInt()}',
      (tester) async {
        await _seedHandPhotos(tester);
        final view = tester.view;
        view.physicalSize = size;
        view.devicePixelRatio = 1;
        addTearDown(() {
          view.resetPhysicalSize();
          view.resetDevicePixelRatio();
        });

        // 1. ModeSetupScreen (NL) — Option A (Mixed Party + Featured Caption Match + 2x2 grid).
        const modeState = MatchUiState(
          isHosting: true,
          config: MatchConfig(mode: GameMode.mixedParty),
        );
        await tester.pumpWidget(
          _wrapScreen(
            child: const ModeSetupScreen(),
            state: modeState,
            locale: const Locale('nl'),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Kies het spel'), findsOneWidget);
        expect(find.text('Feestmix'), findsOneWidget);
        expect(find.text('Aanpassen (5/5)'), findsOneWidget);
        expect(find.text('Caption Match'), findsOneWidget);
        expect(find.text('NIEUW'), findsOneWidget);
        expect(find.text('Tijdreiziger'), findsNothing);
        expect(tester.takeException(), isNull);

        // Open Customize Mixed Party bottom sheet and ensure zero overflow.
        await tester.tap(find.text('Aanpassen (5/5)'));
        await tester.pumpAndSettle();
        expect(find.text('Feestmix aanpassen'), findsOneWidget);
        expect(find.text('Tijdreiziger'), findsNothing);
        await tester.tap(find.text('Klaar'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // 1b. RoundsSetupScreen (NL) with CaptionSpicePicker visible and zero overflow.
        const roundsState = MatchUiState(
          isHosting: true,
          config: MatchConfig(
            mode: GameMode.captionMatch,
            captionSpice: CaptionSpice.spicy,
          ),
        );
        await tester.pumpWidget(
          _wrapScreen(
            child: const RoundsSetupScreen(),
            state: roundsState,
            locale: const Locale('nl'),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(CaptionSpicePicker), findsOneWidget);
        expect(find.text('18+'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // 2. CaptionMatchScreen Selection Phase (with 1x swap + Lock In bar).
        await tester.pumpWidget(
          _wrapScreen(
            child: const CaptionMatchScreen(),
            state: _selectionState(),
            locale: const Locale('nl'),
          ),
        );
        await tester.pump();
        expect(find.text('Nieuwe 4 foto\'s'), findsOneWidget);
        expect(find.text('Bevestig keuze'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // 3. CaptionMatchScreen Voting Phase.
        await tester.pumpWidget(
          _wrapScreen(
            child: const CaptionMatchScreen(),
            state: _votingState(afkEligible: true),
            locale: const Locale('nl'),
          ),
        );
        await tester.pump();
        expect(find.byType(CaptionMatchCreationCard), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
