import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:whotook/core/audio/sound_effect.dart';
import 'package:whotook/core/storage/last_room_repository.dart';
import 'package:whotook/core/storage/settings_repository.dart';
import 'package:whotook/core/theme/room_theme.dart';
import 'package:whotook/state/match_coordinator.dart';
import 'package:whotook/transport/game_transport.dart';
import 'package:whotook/transport/hybrid_connector.dart';

import '../support/test_photo_library.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late LoopbackHub hub;
  late MatchCoordinator host;
  late MatchCoordinator client;
  late String inviteUrl;

  setUp(() async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    hub = LoopbackHub();
    host = MatchCoordinator(
      photos: TestPhotoLibrary(seed: 1),
      settings: SettingsRepository(),
      hostTransportFactory: (roomId, secret, lan) => LoopbackHostTransport(hub),
      includeOnlineTransport: false,
      countdownDuration: Duration.zero,
    );
    await host.loadSettings();
    client = MatchCoordinator(
      photos: TestPhotoLibrary(seed: 2),
      settings: SettingsRepository(),
      lastRooms: LastRoomRepository(storageKey: 'whotook.test.room-extras'),
      playerIdOverride: 'p2',
      playerTokenOverride: 'token-p2',
      connector: HybridConnector(
        onlineClientFactory: () => LoopbackClientTransport(hub),
      ),
      countdownDuration: Duration.zero,
    );
    await client.loadSettings();

    await host.hostMatch();
    inviteUrl = host.state.inviteUrl!;
    await client.joinMatch(inviteUrl);
    await _waitFor(() => host.state.players.length == 2);
  });

  tearDown(() async {
    await client.dispose();
    await host.dispose();
    await hub.dispose();
  });

  test('a shared room theme chosen by the host reaches every phone', () async {
    expect(
      host.state.roomThemeId,
      seasonalThemeForDate(DateTime.now()).wireId,
    );

    await host.setRoomTheme(RoomThemeId.cyberNeon);
    await _waitFor(() => client.state.roomThemeId == RoomThemeIds.cyberNeon);

    expect(host.state.roomThemeId, RoomThemeIds.cyberNeon);
    expect(client.state.roomThemeId, RoomThemeIds.cyberNeon);
  });

  test('only the host can change the shared room theme', () async {
    final initialTheme = host.state.roomThemeId;
    await client.setRoomTheme(RoomThemeId.pubKroeg);
    await Future<void>.delayed(const Duration(milliseconds: 150));
    expect(host.state.roomThemeId, initialTheme);
    expect(client.state.roomThemeId, initialTheme);
  });

  test('a host sound reaches the client and is rate limited', () async {
    host.playSoundEffect(PartySound.airhorn);
    await _waitFor(
      () => client.state.lastSoundEffect?.sound == PartySound.airhorn,
    );
    final firstAt = host.state.lastSoundEffect!.atMs;

    host.playSoundEffect(PartySound.crickets);
    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect(host.state.lastSoundEffect!.atMs, firstAt);
    expect(client.state.lastSoundEffect!.sound, PartySound.airhorn);
  });

  test('any client sound reaches the host and stays synced', () async {
    client.playSoundEffect(PartySound.sadTrombone);
    await _waitFor(
      () => host.state.lastSoundEffect?.sound == PartySound.sadTrombone,
    );
    expect(host.state.lastSoundEffect!.playerId, 'p2');
    expect(client.state.lastSoundEffect!.sound, PartySound.sadTrombone);
  });
}

Future<void> _waitFor(
  bool Function() condition, {
  Duration timeout = const Duration(seconds: 10),
}) async {
  final deadline = DateTime.now().add(timeout);
  while (!condition()) {
    if (DateTime.now().isAfter(deadline)) {
      throw TimeoutException('condition not met within $timeout');
    }
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
}
