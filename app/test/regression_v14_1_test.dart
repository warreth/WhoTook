import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:whotook/core/audio/game_audio_service.dart';
import 'package:whotook/core/media/photo_memory_cache.dart';
import 'package:whotook/core/models/models.dart';
import 'package:whotook/core/storage/last_room_repository.dart';
import 'package:whotook/core/storage/settings_repository.dart';
import 'package:whotook/core/theme/whotook_theme.dart';
import 'package:whotook/engine/host_game_engine.dart';
import 'package:whotook/features/caption_match/caption_match_screen.dart';
import 'package:whotook/l10n/l10n.dart';
import 'package:whotook/state/match_coordinator.dart';
import 'package:whotook/state/providers.dart';
import 'package:whotook/transport/game_transport.dart';
import 'package:whotook/transport/hybrid_connector.dart';
import 'package:whotook/ui/screens/podium_screen.dart';
import 'package:whotook/ui/widgets/game_widgets.dart';

import 'support/test_photo_library.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    PhotoMemoryCache.instance.clear();
  });

  group('v1.14.1 regression checks', () {
    test('legacy mode names map to live modes in MatchConfig.fromJson', () {
      expect(
        MatchConfig.fromJson(const <String, dynamic>{
          'mode': 'captionThis',
        }).mode,
        GameMode.captionMatch,
      );
      expect(
        MatchConfig.fromJson(const <String, dynamic>{
          'mode': 'timeTraveler',
        }).mode,
        GameMode.classic,
      );
    });

    test(
      'commitExtension with captionMatch preserves remaining vault without deck_exhausted',
      () {
        final engine = HostGameEngine(
          config: const MatchConfig(
            roundsK: 1,
            roundSeconds: 8,
            mode: GameMode.captionMatch,
          ),
        );
        engine.addPlayer(id: 'host', name: 'Host', isHost: true);
        engine.addPlayer(id: 'c1', name: 'P1');
        engine.addPlayer(id: 'c2', name: 'P2');
        engine.startPrepare();

        for (final id in <String>['host', 'c1', 'c2']) {
          engine.submitInitialPhotos(
            id,
            List<PhotoCandidate>.generate(
              6,
              (i) => PhotoCandidate(
                photoId: '$id-init-$i',
                localAssetId: 'a-$id-$i',
                ownerId: id,
                bytes: Uint8List.fromList(<int>[i + 1, 2, 3, 4]),
              ),
            ),
          );
          engine.markReady(id);
        }

        engine.startGame();
        engine.startRound();
        for (final id in <String>['host', 'c1', 'c2']) {
          final hand = engine.captionMatchHandFor(id);
          expect(hand, isNotEmpty);
          engine.submitCaptionMatch(playerId: id, photoId: hand.first.photoId);
        }
        engine.finishMemeRound();
        engine.advanceAfterReveal();
        expect(engine.phase, RoundPhase.podium);

        engine.extendGame(extraRounds: 5, extraPhotos: 1);

        // Offer a 3-photo extension when captionMatch needs 5 more rounds.
        engine.submitExtensionPhotos('host', const <PhotoCandidate>[
          PhotoCandidate(
            photoId: 'ext-1',
            localAssetId: 'ext-a-1',
            ownerId: 'host',
          ),
        ]);
        engine.submitExtensionPhotos('c1', const <PhotoCandidate>[
          PhotoCandidate(
            photoId: 'ext-2',
            localAssetId: 'ext-a-2',
            ownerId: 'c1',
          ),
        ]);
        engine.submitExtensionPhotos('c2', const <PhotoCandidate>[
          PhotoCandidate(
            photoId: 'ext-3',
            localAssetId: 'ext-a-3',
            ownerId: 'c2',
          ),
        ]);

        // Submitting all connected players' extension photos auto-commits.
        expect(engine.phase, RoundPhase.countdown);
        expect(engine.config.roundsK, 6);
        // Play all 5 extended rounds without deck_exhausted.
        for (var r = 2; r <= 6; r++) {
          final entry = engine.startRound();
          expect(entry.mode, GameMode.captionMatch);
          for (final id in <String>['host', 'c1', 'c2']) {
            final hand = engine.captionMatchHandFor(id);
            expect(hand, isNotEmpty);
            engine.submitCaptionMatch(
              playerId: id,
              photoId: hand.first.photoId,
            );
          }
          engine.finishMemeRound();
          engine.advanceAfterReveal();
        }
        expect(engine.phase, RoundPhase.podium);
      },
    );

    test(
      'captionMatch client receives bytes for all four hand slots on round 1',
      () async {
        final hub = LoopbackHub();
        final host = MatchCoordinator(
          photos: TestPhotoLibrary(seed: 1),
          settings: SettingsRepository(),
          lastRooms: LastRoomRepository(storageKey: 'reg.host.room'),
          hostTransportFactory: (roomId, secret, lan) =>
              LoopbackHostTransport(hub),
          roundDuration: const Duration(seconds: 5),
          countdownDuration: Duration.zero,
          captionMatchDuration: const Duration(seconds: 5),
        );
        final clientOne = MatchCoordinator(
          photos: TestPhotoLibrary(seed: 2),
          settings: SettingsRepository(),
          lastRooms: LastRoomRepository(storageKey: 'reg.c1.room'),
          playerIdOverride: 'c1',
          playerTokenOverride: 'tok-c1',
          connector: HybridConnector(
            onlineClientFactory: () => LoopbackClientTransport(hub),
          ),
          roundDuration: const Duration(seconds: 5),
          countdownDuration: Duration.zero,
        );
        final clientTwo = MatchCoordinator(
          photos: TestPhotoLibrary(seed: 3),
          settings: SettingsRepository(),
          lastRooms: LastRoomRepository(storageKey: 'reg.c2.room'),
          playerIdOverride: 'c2',
          playerTokenOverride: 'tok-c2',
          connector: HybridConnector(
            onlineClientFactory: () => LoopbackClientTransport(hub),
          ),
          roundDuration: const Duration(seconds: 5),
          countdownDuration: Duration.zero,
        );
        addTearDown(() async {
          await clientOne.dispose();
          await clientTwo.dispose();
          await host.dispose();
        });

        await host.loadSettings();
        await clientOne.loadSettings();
        await clientTwo.loadSettings();

        await host.hostMatch();
        final invite = host.state.inviteUrl!;
        await clientOne.joinMatch(invite);
        await clientTwo.joinMatch(invite);
        await _waitFor(() => host.state.players.length == 3);

        await host.setMode(GameMode.captionMatch);
        await host.setRounds(1);
        await host.startPrepare();
        await _waitFor(() => host.state.candidates.isNotEmpty);
        await _waitFor(() => clientOne.state.candidates.isNotEmpty);
        await _waitFor(() => clientTwo.state.candidates.isNotEmpty);

        await host.markLocalReady();
        await clientOne.clientMarkReady();
        await clientTwo.clientMarkReady();
        await _waitFor(
          () => host.state.players.every((p) => p.ready),
        );

        await _waitFor(
          () =>
              clientOne.state.phase == RoundPhase.captionWriting &&
              (clientOne.state.memeAssignment?.hand.length ?? 0) == 4,
          timeout: const Duration(seconds: 6),
        );

        final hand = clientOne.state.memeAssignment!.hand;
        expect(hand, hasLength(4));
        await _waitFor(
          () => hand.every(
            (item) =>
                (PhotoMemoryCache.instance.bytesFor(item.photoId)?.isNotEmpty ??
                    false),
          ),
          timeout: const Duration(seconds: 5),
        );
        for (final item in hand) {
          final bytes = PhotoMemoryCache.instance.bytesFor(item.photoId);
          expect(bytes, isNotNull, reason: 'missing bytes for ${item.photoId}');
          expect(bytes, isNotEmpty);
        }
      },
    );

    test('rapid double reconnect does not throw on completed Completer', () async {
      final hub = LoopbackHub();
      final host = MatchCoordinator(
        photos: TestPhotoLibrary(seed: 10),
        settings: SettingsRepository(),
        lastRooms: LastRoomRepository(storageKey: 'reg.recon.host'),
        hostTransportFactory: (roomId, secret, lan) =>
            LoopbackHostTransport(hub),
        reconnectAttemptDelay: const Duration(milliseconds: 20),
      );
      final client = MatchCoordinator(
        photos: TestPhotoLibrary(seed: 11),
        settings: SettingsRepository(),
        lastRooms: LastRoomRepository(storageKey: 'reg.recon.c1'),
        playerIdOverride: 'c1',
        playerTokenOverride: 'tok-c1',
        connector: HybridConnector(
          onlineClientFactory: () => LoopbackClientTransport(hub),
        ),
        reconnectAttemptDelay: const Duration(milliseconds: 20),
      );
      addTearDown(() async {
        await client.dispose();
        await host.dispose();
      });

      await host.loadSettings();
      await client.loadSettings();
      await host.hostMatch();
      final invite = host.state.inviteUrl!;
      await client.joinMatch(invite);
      await _waitFor(() => host.state.players.length == 2);

      // Fire two resume reconnect attempts concurrently.
      await Future.wait(<Future<void>>[
        client.onAppResumed(),
        client.onAppResumed(),
      ]);
      expect(client.state.roomId, isNotNull);
    });

    test('GameAudioService preserves muted music when host enters a room', () {
      final audio = GameAudioService.instance;
      audio.configure(sfx: true, music: false);
      audio.applyRoomRole(isHost: true, inRoom: true);
      expect(audio.musicEnabled, isFalse);
      audio.applyRoomRole(isHost: false, inRoom: false);
    });

    testWidgets(
      'MemeCanvas snap template renders cleanly inside tiny box without clamp crash',
      (tester) async {
        final photoBytes = File('test/ui/fixtures/party-dog.jpg').readAsBytesSync();
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: buildWhoTookTheme(Brightness.light),
            home: Scaffold(
              body: Center(
                child: SizedBox(
                  width: 120,
                  height: 50,
                  child: MemeCanvas(
                    bytes: photoBytes,
                    photoId: 'snap-clamp-test',
                    template: MemeTemplate.snap,
                    topText: 'Tiny box',
                    bottomText: '',
                    snapY: 50,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'PodiumScreen shows Share button beside Save for top creations',
      (tester) async {
        final photoBytes = File('test/ui/fixtures/party-dog.jpg').readAsBytesSync();
        final topMeme = MemeCard(
          id: 'top-1',
          photoBase64: '',
          photoId: 'dog-top',
          template: MemeTemplate.classic,
          topText: 'When the photo drops',
          bottomText: 'everyone panics',
          snapY: 48,
          authorName: 'Bram',
          points: 400,
          isWinner: true,
        );
        PhotoMemoryCache.instance.put('dog-top', photoBytes);

        final state = MatchUiState(
          isHosting: true,
          roomId: 'r1',
          localPlayerId: 'host',
          players: <Player>[
            Player(
              id: 'host',
              name: 'Bram',
              isHost: true,
              score: 400,
            ),
          ],
          phase: RoundPhase.podium,
          currentRound: 1,
          totalRounds: 1,
          awards: const <MatchAward>[
            MatchAward(
              kind: MatchAwardKind.champion,
              playerId: 'host',
              playerName: 'Bram',
              value: 400,
            ),
          ],
          topMemes: <MemeCard>[topMeme],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appSettingsProvider.overrideWith(
                () => _FixedSettings(
                  const AppSettings(nickname: 'Bram', onboardingCompleted: true),
                ),
              ),
              matchStateProvider.overrideWith(
                (ref) => Stream<MatchUiState>.value(state),
              ),
            ],
            child: MaterialApp(
              locale: const Locale('en'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              theme: buildWhoTookTheme(Brightness.light),
              home: const PodiumScreen(),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.text('Share'), findsOneWidget);
        expect(find.byIcon(Icons.share_outlined), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'CaptionMatchScreen auto-submits selected hand photo at remainingMs <= 1000',
      (tester) async {
        final recorder = _RecordingCoordinator();
        addTearDown(recorder.dispose);
        final bytes = File('test/ui/fixtures/party-dog.jpg').readAsBytesSync();
        for (var i = 0; i < 4; i++) {
          PhotoMemoryCache.instance.put('hand-$i', bytes);
        }

        final players = <Player>[
          Player(id: 'host', name: 'Bram', isHost: true),
          Player(id: 'c1', name: 'Lotte'),
          Player(id: 'c2', name: 'Sam'),
        ];

        final assignment = const MemeAssignment(
          playerId: 'host',
          photoId: 'hand-0',
          ownerId: 'c1',
          ownerName: 'Lotte',
          promptIndex: 0,
          hand: <CaptionMatchHandPhoto>[
            CaptionMatchHandPhoto(
              photoId: 'hand-0',
              ownerId: 'c1',
              ownerName: 'Lotte',
            ),
            CaptionMatchHandPhoto(
              photoId: 'hand-1',
              ownerId: 'c2',
              ownerName: 'Sam',
            ),
            CaptionMatchHandPhoto(
              photoId: 'hand-2',
              ownerId: 'host',
              ownerName: 'Bram',
            ),
            CaptionMatchHandPhoto(
              photoId: 'hand-3',
              ownerId: 'c1',
              ownerName: 'Lotte',
            ),
          ],
        );

        final initialState = MatchUiState(
          isHosting: true,
          roomId: 'r-cm',
          localPlayerId: 'host',
          players: players,
          phase: RoundPhase.captionWriting,
          activeMode: GameMode.captionMatch,
          currentRound: 1,
          totalRounds: 1,
          remainingMs: 5000,
          phaseDurationMs: 10000,
          config: const MatchConfig(
            roundsK: 1,
            mode: GameMode.captionMatch,
          ),
          memeAssignment: assignment,
        );

        final controller = StreamController<MatchUiState>();
        addTearDown(controller.close);
        controller.add(initialState);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appSettingsProvider.overrideWith(
                () => _FixedSettings(
                  const AppSettings(nickname: 'Bram', onboardingCompleted: true),
                ),
              ),
              matchCoordinatorProvider.overrideWithValue(recorder),
              matchStateProvider.overrideWith((ref) => controller.stream),
            ],
            child: MaterialApp(
              locale: const Locale('en'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              theme: buildWhoTookTheme(Brightness.light),
              home: const CaptionMatchScreen(),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        // Select the second hand photo (index 1).
        final secondTile = find.byKey(const ValueKey<String>('hand-1'));
        expect(secondTile, findsAtLeastNWidgets(1));
        await tester.tap(secondTile.first);
        await tester.pump();

        // Advance countdown to <= 1000ms.
        controller.add(initialState.copyWith(remainingMs: 800));
        await tester.pump();
        await tester.pump();

        expect(recorder.submittedCaptionMatchPhotoId, 'hand-1');
      },
    );
  });
}

class _FixedSettings extends AppSettingsController {
  _FixedSettings(this._value);
  final AppSettings _value;

  @override
  Future<AppSettings> build() async => _value;
}

class _RecordingCoordinator extends MatchCoordinator {
  _RecordingCoordinator()
    : super(
        photos: TestPhotoLibrary(seed: 99),
        settings: SettingsRepository(),
        lastRooms: LastRoomRepository(storageKey: 'reg.rec'),
      );

  String? submittedCaptionMatchPhotoId;

  @override
  Future<void> submitCaptionMatch(String photoId) async {
    submittedCaptionMatchPhotoId = photoId;
  }
}

Future<void> _waitFor(
  bool Function() predicate, {
  Duration timeout = const Duration(seconds: 5),
}) async {
  final deadline = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(deadline)) {
    if (predicate()) return;
    await Future<void>.delayed(const Duration(milliseconds: 15));
  }
  throw TimeoutException('condition not met within $timeout');
}
