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
import 'package:whotook/features/photo_sabotage/sabotage_screen.dart';
import 'package:whotook/l10n/l10n.dart';
import 'package:whotook/state/match_coordinator.dart';
import 'package:whotook/state/providers.dart';
import 'package:whotook/transport/game_transport.dart';
import 'package:whotook/transport/hybrid_connector.dart';
import 'package:whotook/transport/webrtc_transport.dart';
import 'package:whotook/ui/match_root.dart';
import 'package:whotook/ui/screens/home_screen.dart';
import 'package:whotook/ui/screens/setup/mode_setup_screen.dart';
import 'package:whotook/ui/widgets/firewall_prompt.dart';
import 'package:whotook/ui/widgets/safety_controls.dart';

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
