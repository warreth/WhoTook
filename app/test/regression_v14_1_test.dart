import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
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
        GameMode.classic,
      );
      expect(
        MatchConfig.fromJson(const <String, dynamic>{
          'mode': 'captionMatch',
        }).mode,
        GameMode.classic,
      );
      expect(
        MatchConfig.fromJson(const <String, dynamic>{
          'mode': 'timeTraveler',
        }).mode,
        GameMode.classic,
      );
    });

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
  });
}

class _FixedSettings extends AppSettingsController {
  _FixedSettings(this._value);
  final AppSettings _value;

  @override
  Future<AppSettings> build() async => _value;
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
