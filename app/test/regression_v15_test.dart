import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:whotook/core/distribution.dart';
import 'package:whotook/core/models/models.dart';
import 'package:whotook/core/storage/last_room_repository.dart';
import 'package:whotook/core/storage/settings_repository.dart';
import 'package:whotook/core/theme/whotook_theme.dart';
import 'dart:convert';
import 'package:whotook/core/theme/room_theme.dart';
import 'package:whotook/engine/host_game_engine.dart';
import 'package:whotook/features/photo_sabotage/sabotage_screen.dart';
import 'package:whotook/features/zoom_out/zoom_out_screen.dart';
import 'package:whotook/l10n/l10n.dart';
import 'package:whotook/state/match_coordinator.dart';
import 'package:whotook/state/providers.dart';
import 'package:whotook/transport/game_transport.dart';
import 'package:whotook/transport/hybrid_connector.dart';
import 'package:whotook/transport/webrtc_transport.dart';
import 'package:whotook/ui/match_root.dart';
import 'package:whotook/ui/screens/home_screen.dart';
import 'package:whotook/ui/screens/meme_screen.dart';
import 'package:whotook/ui/screens/setup/mode_setup_screen.dart';
import 'package:whotook/ui/widgets/firewall_prompt.dart';
import 'package:whotook/ui/widgets/safety_controls.dart';
import 'package:whotook/ui/widgets/soundboard_overlay.dart';

import 'support/test_photo_library.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  group('v1.15.0 regression checks', () {
    testWidgets(
      'Demo Report & Block sheet operates inside DemoMatchScope without leaking',
      (tester) async {
        final realCoordinator = _makeCoordinator('real');
        final demoCoordinator = _makeCoordinator('demo');
        addTearDown(() async {
          await realCoordinator.dispose();
          await demoCoordinator.dispose();
        });

        await tester.runAsync(demoCoordinator.hostMatch);
        final demoState = MatchUiState(
          isHosting: true,
          roomId: 'demo-room',
          localPlayerId: 'host',
          activePhotoId: 'demo-photo-1',
          players: <Player>[
            Player(id: 'host', name: 'Bram', isHost: true),
            Player(id: 'bot1', name: 'Lotte'),
          ],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              matchCoordinatorProvider.overrideWithValue(realCoordinator),
              matchStateProvider.overrideWith(
                (ref) => Stream<MatchUiState>.value(
                  const MatchUiState(roomId: 'real-room'),
                ),
              ),
              demoModeProvider.overrideWithValue(false),
            ],
            child: MaterialApp(
              locale: const Locale('en'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              theme: buildWhoTookTheme(Brightness.light),
              home: ProviderScope(
                overrides: [
                  matchCoordinatorProvider.overrideWithValue(demoCoordinator),
                  matchStateProvider.overrideWith(
                    (ref) => Stream<MatchUiState>.value(demoState),
                  ),
                  demoModeProvider.overrideWithValue(true),
                  appSettingsProvider.overrideWith(
                    () => _FixedSettings(
                      const AppSettings(
                        nickname: 'Bram',
                        onboardingCompleted: true,
                      ),
                    ),
                  ),
                ],
                child: Builder(
                  builder: (context) => Scaffold(
                    body: Center(
                      child: ElevatedButton(
                        onPressed: () => unawaited(
                          showReportBlockSheet(
                            context,
                            initialPlayer: demoState.players[1],
                            initialPhotoId: 'demo-photo-1',
                          ),
                        ),
                        child: const Text('Open safety'),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Open safety'));
        await tester.pumpAndSettle();

        final submit = find.text('Send report');
        expect(submit, findsOneWidget);
        await tester.ensureVisible(submit);
        await tester.tap(submit);
        await tester.pumpAndSettle();

        // Action stayed inside DemoMatchScope: demo coordinator got blocked
        // player/photo while outer coordinator remained untouched.
        expect(demoCoordinator.state.blockedPlayerIds, contains('bot1'));
        expect(demoCoordinator.state.hiddenPhotoIds, contains('demo-photo-1'));
        expect(realCoordinator.state.blockedPlayerIds, isEmpty);
        expect(realCoordinator.state.hiddenPhotoIds, isEmpty);
      },
    );

    test('blocked players and hidden photos survive playAgain and leaveMatch',
        () async {
      final hub = LoopbackHub();
      final host = MatchCoordinator(
        photos: TestPhotoLibrary(seed: 21),
        settings: SettingsRepository(),
        lastRooms: LastRoomRepository(storageKey: 'v15.block.host'),
        hostTransportFactory: (roomId, secret, lan) =>
            LoopbackHostTransport(hub),
        includeOnlineTransport: false,
        platformServices: false,
      );
      addTearDown(host.dispose);
      await host.loadSettings();
      await host.hostMatch();

      await host.blockPlayer('c1', name: 'Lotte');
      host.hidePhoto('secret-photo');
      expect(host.state.isPlayerBlocked('c1', 'Lotte'), isTrue);
      expect(host.state.isPhotoHidden('secret-photo'), isTrue);

      await host.leaveMatch();
      expect(host.state.isPlayerBlocked('c1', 'Lotte'), isTrue);
      expect(host.state.isPhotoHidden('secret-photo'), isTrue);

      await host.hostMatch();
      expect(host.state.isPlayerBlocked('c1', 'Lotte'), isTrue);
      expect(host.state.isPhotoHidden('secret-photo'), isTrue);
    });

    testWidgets(
      'FirewallPromptOverlay renders in MatchRoot when turnLimitNotice is active',
      (tester) async {
        final coordinator = _makeCoordinator('firewall');
        addTearDown(coordinator.dispose);

        final state = MatchUiState(
          firewallPrompt: true,
          firewallRelayErrorCode: 'DAILY_TURN_LIMIT_REACHED',
          turnLimitNotice: TurnLimitNotice(
            reason: 'DAILY_TURN_LIMIT_REACHED',
            dailyLimit: 3,
            usedToday: 3,
            retryAtUtc: DateTime.utc(2026, 12, 27),
          ),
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
              matchCoordinatorProvider.overrideWithValue(coordinator),
              matchStateProvider.overrideWith(
                (ref) => Stream<MatchUiState>.value(state),
              ),
            ],
            child: MaterialApp(
              locale: const Locale('en'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              theme: buildWhoTookTheme(Brightness.light),
              home: const MatchRoot(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(FirewallPromptOverlay), findsOneWidget);
        expect(find.text('Daily online limit reached'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    test('kickPlayer during guessing advances round instead of stalling',
        () async {
      final hub = LoopbackHub();
      final host = MatchCoordinator(
        photos: TestPhotoLibrary(seed: 31),
        settings: SettingsRepository(),
        lastRooms: LastRoomRepository(storageKey: 'v15.kick.host'),
        hostTransportFactory: (roomId, secret, lan) =>
            LoopbackHostTransport(hub),
        includeOnlineTransport: false,
        platformServices: false,
        countdownDuration: Duration.zero,
        roundDuration: const Duration(seconds: 30),
        revealDuration: const Duration(seconds: 5),
      );
      final c1 = _makeClient(hub, 'c1', 'v15.kick.c1');
      final c2 = _makeClient(hub, 'c2', 'v15.kick.c2');
      addTearDown(() async {
        await c1.dispose();
        await c2.dispose();
        await host.dispose();
      });

      await host.loadSettings();
      await c1.loadSettings();
      await c2.loadSettings();
      await host.hostMatch();
      final invite = host.state.inviteUrl!;
      await c1.joinMatch(invite);
      await c2.joinMatch(invite);
      await _waitFor(() => host.state.players.length == 3);

      await host.setRounds(1);
      await host.startPrepare();
      await _waitFor(
        () =>
            host.state.candidates.isNotEmpty &&
            c1.state.candidates.isNotEmpty &&
            c2.state.candidates.isNotEmpty,
      );
      await host.markLocalReady();
      await c1.clientMarkReady();
      await c2.clientMarkReady();
      await _waitFor(() => host.state.phase == RoundPhase.guessing);

      final ownerId = host.state.players.first.id;
      await host.submitGuess(ownerId);
      await c1.clientSubmitGuess(ownerId);
      // c2 has NOT guessed yet; kicking c2 should advance straight to reveal.
      await host.kickPlayer('c2');
      await _waitFor(() => host.state.phase == RoundPhase.reveal);
      expect(
        host.state.players.firstWhere((p) => p.id == 'c2').connected,
        isFalse,
      );
      expect(Uint8List(0), isEmpty);
    });

    test('SignalingIceClient treats HTTP 429 as STUN-only rate_limited config',
        () async {
      final retryAt = '2026-12-28T00:00:00.000Z';
      final client = SignalingIceClient(
        signalingUrl: 'wss://signal.example.test',
        httpClient: MockClient((request) async {
          return http.Response(
            '{"turnAllowed":false,"reason":"DAILY_TURN_LIMIT_REACHED",'
            '"dailyLimit":3,"usedToday":3,"retryAtUtc":"$retryAt"}',
            429,
            headers: const <String, String>{'content-type': 'application/json'},
          );
        }),
      );

      final config = await client.fetch(roomId: 'room1', token: 'tok1');
      expect(config.turnAllowed, isFalse);
      expect(config.reason, 'DAILY_TURN_LIMIT_REACHED');
      expect(config.dailyLimit, 3);
      expect(config.usedToday, 3);
      expect(config.retryAtUtc, DateTime.parse(retryAt));
      expect(config.iceServers, hasLength(1));
      expect(config.iceServers.first.urls, contains(kDefaultStunServer));
    });

    test('AppDistribution keeps Sponsors direct-only on iOS and Android store builds',
        () {
      expect(
        resolveAppDistribution(
          ffoss: false,
          directFlag: false,
          web: false,
          platform: TargetPlatform.iOS,
          receiptEnvironment: 'app_store',
        ),
        AppDistribution.store,
      );
      expect(
        resolveAppDistribution(
          ffoss: false,
          directFlag: false,
          web: false,
          platform: TargetPlatform.android,
        ),
        AppDistribution.store,
      );
      expect(
        resolveAppDistribution(
          ffoss: true,
          directFlag: false,
          web: false,
          platform: TargetPlatform.android,
        ),
        AppDistribution.direct,
      );
    });

    testWidgets(
      'HomeScreen, ModeSetupScreen, and SabotageScreen fit 320x568 with no demo button',
      (tester) async {
        final view = tester.view;
        view.physicalSize = const Size(320, 568);
        view.devicePixelRatio = 1.0;
        addTearDown(() {
          view.resetPhysicalSize();
          view.resetDevicePixelRatio();
        });

        final coordinator = _makeCoordinator('small');
        addTearDown(coordinator.dispose);

        Future<void> pumpScreen(Widget child, MatchUiState state) async {
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                appSettingsProvider.overrideWith(
                  () => _FixedSettings(
                    const AppSettings(
                      nickname: 'Bram',
                      onboardingCompleted: true,
                    ),
                  ),
                ),
                photoLibraryProvider.overrideWithValue(TestPhotoLibrary()),
                matchCoordinatorProvider.overrideWithValue(coordinator),
                matchStateProvider.overrideWith(
                  (ref) => Stream<MatchUiState>.value(state),
                ),
              ],
              child: MaterialApp(
                locale: const Locale('en'),
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                theme: buildWhoTookTheme(Brightness.light),
                home: child,
              ),
            ),
          );
          await tester.pumpAndSettle();
        }

        await pumpScreen(const HomeScreen(), const MatchUiState());
        expect(find.text('Try the demo'), findsNothing);
        expect(find.text('Probeer de demo'), findsNothing);
        expect(tester.takeException(), isNull);

        await pumpScreen(
          const ModeSetupScreen(),
          const MatchUiState(
            isHosting: true,
            config: MatchConfig(mode: GameMode.mixedParty),
          ),
        );
        expect(tester.takeException(), isNull);

        await pumpScreen(
          const SabotageScreen(),
          const MatchUiState(
            isHosting: true,
            phase: RoundPhase.captionWriting,
            activeMode: GameMode.photoSabotage,
            currentRound: 1,
            totalRounds: 5,
            config: MatchConfig(mode: GameMode.photoSabotage),
          ),
        );
        expect(tester.takeException(), isNull);
      },
    );

    test('seasonalThemeForDate selects holiday themes and classic default', () {
      expect(
        seasonalThemeForDate(DateTime(2026, 12, 25)),
        RoomThemeId.winterChristmas,
      );
      expect(
        seasonalThemeForDate(DateTime(2027, 1, 3)),
        RoomThemeId.winterChristmas,
      );
      expect(
        seasonalThemeForDate(DateTime(2026, 10, 31)),
        RoomThemeId.spookyHalloween,
      );
      expect(
        seasonalThemeForDate(DateTime(2026, 7, 15)),
        RoomThemeId.summerVibes,
      );
      expect(
        seasonalThemeForDate(DateTime(2026, 4, 10)),
        RoomThemeId.classicParty,
      );
    });

    test('defaultMixedModes excludes photoSabotage while coreMixedModes keeps all 4', () {
      expect(MatchConfig.defaultMixedModes, contains(GameMode.classic));
      expect(MatchConfig.defaultMixedModes, contains(GameMode.zoomOut));
      expect(MatchConfig.defaultMixedModes, contains(GameMode.makeItMeme));
      expect(
        MatchConfig.defaultMixedModes,
        isNot(contains(GameMode.photoSabotage)),
      );
      expect(MatchConfig.coreMixedModes, contains(GameMode.photoSabotage));
      expect(MatchConfig.coreMixedModes, hasLength(4));
    });

    test('scoring is scaled x10 and everyoneGuessed excludes 2-player & wrong owner', () {
      expect(HostGameEngine.correctBasePoints, 100);
      expect(HostGameEngine.correctSpeedPoints, 50);
      expect(HostGameEngine.zoomBasePoints, 100);
      expect(HostGameEngine.zoomEarlyPoints, 100);
      expect(HostGameEngine.memeUpPoints, 100);
      expect(HostGameEngine.memeDownPoints, -50);
      expect(HostGameEngine.memeWinnerBonus, 50);

      // 2-player match: 1 opponent right must NOT claim everyoneGuessed.
      final engine2 = HostGameEngine(
        config: const MatchConfig(roundsK: 1, mode: GameMode.classic),
      );
      engine2.addPlayer(id: 'host', name: 'Bram', isHost: true);
      engine2.addPlayer(id: 'c1', name: 'Lotte');
      engine2.startPrepare();
      engine2.submitInitialPhotos('host', const <PhotoCandidate>[
        PhotoCandidate(photoId: 'p1', localAssetId: 'a1', ownerId: 'host'),
      ]);
      engine2.submitInitialPhotos('c1', const <PhotoCandidate>[
        PhotoCandidate(photoId: 'p2', localAssetId: 'a2', ownerId: 'c1'),
      ]);
      engine2.markReady('host');
      engine2.markReady('c1');
      engine2.startGame();
      final entry2 = engine2.startRound();
      final other2 = entry2.ownerId == 'host' ? 'c1' : 'host';
      engine2.submitGuess(other2, entry2.ownerId, 1000);
      engine2.submitGuess(entry2.ownerId, entry2.ownerId, 1000);
      expect(engine2.finishRound().everyoneGuessed, isFalse);

      // 3-player match: wrong owner prevents everyoneGuessed.
      final engine3 = HostGameEngine(
        config: const MatchConfig(roundsK: 1, mode: GameMode.classic),
      );
      engine3.addPlayer(id: 'host', name: 'Bram', isHost: true);
      engine3.addPlayer(id: 'c1', name: 'Lotte');
      engine3.addPlayer(id: 'c2', name: 'Sam');
      engine3.startPrepare();
      for (final id in const <String>['host', 'c1', 'c2']) {
        engine3.submitInitialPhotos(id, <PhotoCandidate>[
          PhotoCandidate(photoId: 'p-$id', localAssetId: 'a-$id', ownerId: id),
        ]);
        engine3.markReady(id);
      }
      engine3.startGame();
      final entry3 = engine3.startRound();
      final others3 =
          <String>['host', 'c1', 'c2'].where((i) => i != entry3.ownerId).toList();
      for (final id in others3) {
        engine3.submitGuess(id, entry3.ownerId, 1000);
      }
      engine3.submitGuess(entry3.ownerId, others3.first, 1000);
      expect(engine3.finishRound().everyoneGuessed, isFalse);
    });

    testWidgets(
      'iPad MemeScreen keeps TextField focused when keyboard opens',
      (tester) async {
        final view = tester.view;
        view.physicalSize = const Size(1032, 1376);
        view.devicePixelRatio = 1.0;
        addTearDown(() {
          view.resetPhysicalSize();
          view.resetDevicePixelRatio();
          view.resetViewInsets();
        });

        final coordinator = _makeCoordinator('ipad-meme');
        addTearDown(coordinator.dispose);
        final state = MatchUiState(
          isHosting: true,
          localPlayerId: 'host',
          phase: RoundPhase.captionWriting,
          activeMode: GameMode.makeItMeme,
          currentRound: 1,
          totalRounds: 5,
          remainingMs: 60000,
          phaseDurationMs: 90000,
          memePhotoBase64: base64Encode(Uint8List(0)),
          memeAssignment: const MemeAssignment(
            playerId: 'host',
            photoId: 'm1',
            ownerId: 'p2',
            ownerName: 'Lotte',
            promptIndex: 0,
          ),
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
              matchCoordinatorProvider.overrideWithValue(coordinator),
              matchStateProvider.overrideWith(
                (ref) => Stream<MatchUiState>.value(state),
              ),
            ],
            child: MaterialApp(
              locale: const Locale('en'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              theme: buildWhoTookTheme(Brightness.light),
              home: const MemeScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final topField = find.byKey(const ValueKey<String>('meme-top-field'));
        expect(topField, findsOneWidget);
        await tester.tap(topField);
        await tester.pump();
        view.viewInsets = const FakeViewPadding(bottom: 320);
        await tester.pump();
        await tester.enterText(topField, 'Still typing!');
        await tester.pump();

        expect(find.text('Still typing!'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'ZoomOutScreen keeps feedback neutral on wrong guess during guessing',
      (tester) async {
        final coordinator = _makeCoordinator('zoom-neutral');
        addTearDown(coordinator.dispose);
        final state = MatchUiState(
          isHosting: true,
          localPlayerId: 'host',
          phase: RoundPhase.guessing,
          activeMode: GameMode.zoomOut,
          currentRound: 1,
          totalRounds: 5,
          remainingMs: 9000,
          phaseDurationMs: 15000,
          lockedGuessOwnerId: 'p2',
          lastGuessCorrect: false,
          lockedGuessScale: 3.8,
          players: <Player>[
            Player(id: 'host', name: 'Bram', isHost: true),
            Player(id: 'p2', name: 'Lotte'),
          ],
          activeRoundOptions: <Player>[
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
              matchCoordinatorProvider.overrideWithValue(coordinator),
              matchStateProvider.overrideWith(
                (ref) => Stream<MatchUiState>.value(state),
              ),
            ],
            child: MaterialApp(
              locale: const Locale('en'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              theme: buildWhoTookTheme(Brightness.light),
              home: const ZoomOutScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('Locked in at'), findsOneWidget);
        expect(find.textContaining('Wrong!'), findsNothing);
      },
    );

    testWidgets('SoundboardPill renders gold background cleanly', (tester) async {
      final coordinator = _makeCoordinator('sb-pill');
      addTearDown(coordinator.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appSettingsProvider.overrideWith(
              () => _FixedSettings(
                const AppSettings(nickname: 'Bram', onboardingCompleted: true),
              ),
            ),
            photoLibraryProvider.overrideWithValue(TestPhotoLibrary()),
            matchCoordinatorProvider.overrideWithValue(coordinator),
            matchStateProvider.overrideWith(
              (ref) => Stream<MatchUiState>.value(
                const MatchUiState(
                  isHosting: true,
                  roomId: 'r1',
                  phase: RoundPhase.lobby,
                ),
              ),
            ),
          ],
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: buildWhoTookTheme(Brightness.light),
            home: const Scaffold(body: SoundboardPill()),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(SoundboardPill), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}

MatchCoordinator _makeCoordinator(String tag) {
  return MatchCoordinator(
    photos: TestPhotoLibrary(seed: tag.hashCode),
    settings: SettingsRepository(),
    lastRooms: LastRoomRepository(storageKey: 'v15.$tag'),
    hostTransportFactory: (roomId, secret, lan) =>
        LoopbackHostTransport(LoopbackHub()),
    includeOnlineTransport: false,
    platformServices: false,
  );
}

MatchCoordinator _makeClient(LoopbackHub hub, String id, String key) {
  return MatchCoordinator(
    photos: TestPhotoLibrary(seed: id.hashCode),
    settings: SettingsRepository(),
    lastRooms: LastRoomRepository(storageKey: key),
    playerIdOverride: id,
    playerTokenOverride: 'tok-$id',
    connector: HybridConnector(
      onlineClientFactory: () => LoopbackClientTransport(hub),
    ),
    countdownDuration: Duration.zero,
  );
}

class _FixedSettings extends AppSettingsController {
  _FixedSettings(this._value);
  final AppSettings _value;

  @override
  Future<AppSettings> build() async => _value;
}

Future<void> _waitFor(
  bool Function() predicate, {
  Duration timeout = const Duration(seconds: 6),
}) async {
  final deadline = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(deadline)) {
    if (predicate()) return;
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
  throw TimeoutException('condition not met within $timeout');
}
