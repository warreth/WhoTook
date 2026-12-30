import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:whotook/core/audio/sound_effect.dart';
import 'package:whotook/core/models/models.dart';
import 'package:whotook/core/storage/settings_repository.dart';
import 'package:whotook/core/theme/room_theme.dart';
import 'package:whotook/core/theme/whotook_theme.dart';
import 'package:whotook/l10n/l10n.dart';
import 'package:whotook/state/match_coordinator.dart';
import 'package:whotook/state/providers.dart';
import 'package:whotook/ui/widgets/firewall_prompt.dart';
import 'package:whotook/ui/widgets/game_background.dart';
import 'package:whotook/ui/widgets/lobby_room_bar.dart';
import 'package:whotook/ui/widgets/room_theme_picker.dart';
import 'package:whotook/ui/widgets/soundboard_overlay.dart';

import '../support/test_photo_library.dart';

class _FixedSettings extends AppSettingsController {
  _FixedSettings(this.value);

  final AppSettings value;

  @override
  Future<AppSettings> build() async => value;
}

MatchUiState _lobby() => const MatchUiState(
  isHosting: true,
  roomId: 'k8m2p9x4',
  localPlayerId: 'host',
  connectionMode: ConnectionMode.localLan,
);

MatchUiState _round() => const MatchUiState(
  isHosting: true,
  roomId: 'k8m2p9x4',
  localPlayerId: 'host',
  phase: RoundPhase.guessing,
  connectionMode: ConnectionMode.webrtcTurn,
  lastSoundEffect: SoundEffectEvent(
    playerId: 'host',
    playerName: 'Bram',
    sound: PartySound.airhorn,
    atMs: 1,
  ),
);

Widget _app(
  Widget child, {
  MatchUiState? match,
  AppSettings settings = const AppSettings(nickname: 'Bram'),
}) {
  return ProviderScope(
    overrides: [
      appSettingsProvider.overrideWith(() => _FixedSettings(settings)),
      matchStateProvider.overrideWith(
        (ref) => Stream<MatchUiState>.value(match ?? _lobby()),
      ),
      matchCoordinatorProvider.overrideWith((ref) {
        final coordinator = MatchCoordinator(
          photos: TestPhotoLibrary(seed: 1),
          settings: SettingsRepository(),
          platformServices: false,
        );
        ref.onDispose(coordinator.dispose);
        return coordinator;
      }),
    ],
    child: MaterialApp(
      theme: buildWhoTookTheme(Brightness.light),
      locale: const Locale('en'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: Scaffold(body: child),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  testWidgets('lobby bar shows free theme, soundboard, and relay state', (
    tester,
  ) async {
    await tester.pumpWidget(_app(const LobbyRoomBar()));
    await tester.pumpAndSettle();

    expect(find.text('Theme'), findsOneWidget);
    expect(find.text('Classic Party'), findsOneWidget);
    expect(find.text('Soundboard'), findsOneWidget);
    expect(find.text('Ready'), findsOneWidget);
    expect(find.text('Same Wi-Fi'), findsOneWidget);
    expect(find.textContaining('Party Pass'), findsNothing);
    expect(find.textContaining('2.99'), findsNothing);
  });

  testWidgets('the soundboard expands with all six sounds for everyone', (
    tester,
  ) async {
    await tester.pumpWidget(_app(const SoundboardPill(), match: _round()));
    await tester.pumpAndSettle();

    expect(find.bySemanticsLabel('Show soundboard'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.graphic_eq));
    await tester.pumpAndSettle();

    for (final label in <String>[
      'Vine Boom',
      'Airhorn',
      'Crickets',
      'Sad Trombone',
      'Drumroll',
      'Ba-Dum-Tss!',
    ]) {
      expect(find.text(label), findsOneWidget);
    }
    expect(find.text('Tap a sound. Everyone hears it.'), findsOneWidget);
    expect(find.text('PREVIEW'), findsNothing);
  });

  testWidgets('soundboard pill hides on lobby', (tester) async {
    await tester.pumpWidget(
      _app(
        const SoundboardPill(),
        match: _round().copyWith(phase: RoundPhase.lobby),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Soundboard'), findsNothing);
  });

  testWidgets('soundboard pill hides in waiting room', (tester) async {
    await tester.pumpWidget(
      _app(
        const SoundboardPill(),
        match: _round().copyWith(
          phase: RoundPhase.guessing,
          waitingForMatch: true,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Show soundboard'), findsNothing);
  });

  testWidgets('soundboard pill shows on podium', (tester) async {
    await tester.pumpWidget(
      _app(
        const SoundboardPill(),
        match: _round().copyWith(phase: RoundPhase.podium),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Soundboard'), findsOneWidget);
  });

  testWidgets('lobby soundboard chip opens live pads without paywall', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_app(const LobbyRoomBar()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Soundboard'));
    await tester.pumpAndSettle();
    expect(find.text('Live Soundboard'), findsOneWidget);
    expect(find.text('PREVIEW'), findsNothing);
    expect(find.textContaining('Party Pass'), findsNothing);

    await tester.tap(find.text('Airhorn'));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('the blocked-network prompt offers only free options', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _app(
        const Stack(children: <Widget>[FirewallPromptOverlay()]),
        match: _lobby().copyWith(firewallPrompt: true),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Could not connect directly'), findsOneWidget);
    expect(find.text('FREE'), findsOneWidget);
    expect(find.text('Same Wi-Fi or hotspot'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    expect(find.text('Self-hosted relay'), findsOneWidget);
    expect(find.text('Use self-hosted relay'), findsOneWidget);
    expect(find.textContaining('Party Pass'), findsNothing);
  });

  testWidgets('a daily quota denial shows quota copy and reset time', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _app(
        const Stack(children: <Widget>[FirewallPromptOverlay()]),
        match: _lobby().copyWith(
          firewallPrompt: true,
          firewallRelayErrorCode: 'DAILY_TURN_LIMIT_REACHED',
          turnLimitNotice: TurnLimitNotice(
            reason: 'DAILY_TURN_LIMIT_REACHED',
            dailyLimit: 3,
            usedToday: 3,
            retryAtUtc: DateTime.utc(2026, 11, 17, 12),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Daily online limit reached'), findsOneWidget);
    expect(find.textContaining('Next allowance:'), findsOneWidget);
    expect(find.text('Same Wi-Fi or hotspot'), findsOneWidget);
    expect(find.text('Use self-hosted relay'), findsOneWidget);
    expect(find.textContaining('Party Pass'), findsNothing);
  });

  testWidgets('a global relay cap denial shows capacity copy and reset time', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _app(
        const Stack(children: <Widget>[FirewallPromptOverlay()]),
        match: _lobby().copyWith(
          firewallPrompt: true,
          firewallRelayErrorCode: 'GLOBAL_TURN_LIMIT_REACHED',
          turnLimitNotice: TurnLimitNotice(
            reason: 'GLOBAL_TURN_LIMIT_REACHED',
            dailyLimit: 3,
            usedToday: 0,
            retryAtUtc: DateTime.utc(2026, 12, 1, 0),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Online relay limit reached'), findsOneWidget);
    expect(find.textContaining('Next allowance:'), findsOneWidget);
    expect(find.text('Use self-hosted relay'), findsOneWidget);
  });

  testWidgets('the theme picker scrolls at large text on a small phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(_app(const RoomThemePickerSheet()));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Room theme'), findsOneWidget);
    expect(find.byType(SingleChildScrollView), findsWidgets);
    expect(find.textContaining('Party Pass'), findsNothing);
  });

  testWidgets('every theme previews live and exposes Apply for everyone', (
    tester,
  ) async {
    await tester.pumpWidget(_app(const RoomThemePickerSheet()));
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(RoomThemePickerSheet)),
    );
    expect(container.read(roomThemePreviewProvider), isNull);

    await tester.tap(find.text('Cyber Neon'));
    await tester.pumpAndSettle();

    expect(container.read(roomThemePreviewProvider), RoomThemeId.cyberNeon);
    expect(find.textContaining('Apply Theme'), findsOneWidget);
    expect(find.textContaining('Unlock'), findsNothing);
    expect(find.textContaining('Revert'), findsNothing);
  });

  testWidgets('the lobby bar opens the theme picker with all five themes', (
    tester,
  ) async {
    await tester.pumpWidget(_app(const LobbyRoomBar()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Classic Party'));
    await tester.pumpAndSettle();
    expect(find.text('Room theme'), findsOneWidget);
    expect(find.text('Midnight Arcade'), findsOneWidget);
    expect(find.text('Cyber Neon'), findsOneWidget);
    expect(find.text('Retro Polaroid 90s'), findsOneWidget);
    expect(find.text('Pub / Kroeg Mode'), findsOneWidget);
  });

  testWidgets(
    'theme preview can collapse to full-screen inspect dock and return',
    (tester) async {
      await tester.pumpWidget(_app(const RoomThemePickerSheet()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Midnight Arcade'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Full screen'));
      await tester.pumpAndSettle();

      expect(find.text('Show themes'), findsOneWidget);
      expect(find.text('Cyber Neon'), findsNothing);

      await tester.tap(find.text('Show themes'));
      await tester.pumpAndSettle();
      expect(find.text('Cyber Neon'), findsOneWidget);
    },
  );

  testWidgets(
    'GameBackdrop keeps selected room theme accent instead of overriding with skin accent',
    (tester) async {
      final cyber = RoomThemeId.cyberNeon.palette(Brightness.dark);
      Color? resolvedAccent;
      await tester.pumpWidget(
        MaterialApp(
          theme: buildWhoTookTheme(Brightness.dark, palette: cyber),
          home: GameBackdrop(
            mode: GameMode.classic,
            lobby: true,
            child: Builder(
              builder: (context) {
                resolvedAccent = WhoTookColors.of(context).accent;
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );
      expect(resolvedAccent, RoomThemeId.cyberNeon.accent);
    },
  );
}
