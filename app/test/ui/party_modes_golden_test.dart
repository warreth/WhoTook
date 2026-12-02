import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whotook/l10n/l10n.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:whotook/core/models/models.dart';
import 'package:whotook/core/theme/whotook_theme.dart';
import 'package:whotook/state/match_coordinator.dart';
import 'package:whotook/state/providers.dart';
import 'package:whotook/ui/screens/setup/mode_setup_screen.dart';

import '../support/test_photo_library.dart';

/// Marketing screenshot for the mode selector, with deterministic state.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(_loadFonts);

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final view =
        TestWidgetsFlutterBinding.instance.platformDispatcher.implicitView!;
    view.physicalSize = const Size(390, 844);
    view.devicePixelRatio = 1;
  });

  tearDown(() {
    final view =
        TestWidgetsFlutterBinding.instance.platformDispatcher.implicitView!;
    view.resetPhysicalSize();
    view.resetDevicePixelRatio();
  });

  testWidgets('mode selector', (tester) async {
    await _pump(tester, const ModeSetupScreen(), _lobbyModes());
    await expectLater(
      find.byType(ModeSetupScreen),
      matchesGoldenFile('marketing/modes.png'),
    );
  });
}

Future<void> _pump(
  WidgetTester tester,
  Widget screen,
  MatchUiState state, {
  Locale locale = const Locale('en'),
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appSettingsProvider.overrideWith(
          () => _FixedSettings(
            const AppSettings(nickname: 'Bram', onboardingCompleted: true),
          ),
        ),
        photoLibraryProvider.overrideWithValue(TestPhotoLibrary()),
        matchStateProvider.overrideWith(
          (ref) => Stream<MatchUiState>.value(state),
        ),
      ],
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        debugShowCheckedModeBanner: false,
        theme: buildWhoTookTheme(Brightness.light),
        home: screen,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

class _FixedSettings extends AppSettingsController {
  _FixedSettings(this._value);

  final AppSettings _value;

  @override
  Future<AppSettings> build() async => _value;
}

List<Player> _players() => <Player>[
  Player(id: 'host', name: 'Bram', avatar: 'rocket', isHost: true, score: 2410),
  Player(
    id: 'c1',
    name: 'Lotte',
    avatar: 'star',
    score: 3410,
    streak: 3,
    ready: true,
  ),
  Player(id: 'c2', name: 'Sam', avatar: 'music', score: 2740),
  Player(id: 'c3', name: 'Noor', avatar: 'plant', score: 3180),
];

MatchUiState _lobbyModes() => MatchUiState(
  isHosting: true,
  roomId: 'k8m2p9x4',
  inviteUrl: 'https://whotook.party/j#eyJ2IjoxLCJob3N0SWQiOiJob3N0Iiwicm9vbSI6Ims4bTJwOXg0In0',
  localPlayerId: 'host',
  players: _players(),
  config: const MatchConfig(
    roundsK: 10,
    roundSeconds: 8,
    mode: GameMode.makeItMeme,
  ),
  connectionMode: ConnectionMode.localLan,
);

Future<void> _loadFonts() async {
  final dmSans = FontLoader('DMSans')
    ..addFont(rootBundle.load('assets/fonts/DMSans.ttf'));
  final mono = FontLoader('JetBrainsMono')
    ..addFont(rootBundle.load('assets/fonts/JetBrainsMono.ttf'));
  final display = FontLoader('Fredoka')
    ..addFont(rootBundle.load('assets/fonts/Fredoka.ttf'));
  await Future.wait(<Future<void>>[dmSans.load(), mono.load(), display.load()]);
  final iconFont = File(
    '${Platform.environment['FLUTTER_ROOT'] ?? '/opt/flutter'}'
    '/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  );
  if (iconFont.existsSync()) {
    final loader = FontLoader('MaterialIcons')
      ..addFont(
        Future<ByteData>.value(
          ByteData.sublistView(iconFont.readAsBytesSync()),
        ),
      );
    await loader.load();
  }
}
