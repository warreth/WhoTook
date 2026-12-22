import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:whotook/core/constants.dart';
import 'package:whotook/core/models/models.dart';
import 'package:whotook/core/qr/invite_codec.dart';
import 'package:whotook/core/storage/settings_repository.dart';
import 'package:whotook/state/match_coordinator.dart';
import 'package:whotook/transport/game_transport.dart';
import 'package:whotook/transport/hybrid_connector.dart';
import 'package:whotook/transport/webrtc_transport.dart';

import '../support/test_photo_library.dart';

class _RelayFailingConnector extends HybridConnector {
  _RelayFailingConnector({this.relayErrorCode, this.quotaNotice});

  final String? relayErrorCode;
  final TurnLimitNotice? quotaNotice;
  int calls = 0;

  @override
  Future<ClientTransport> connect({
    required InvitePayload invite,
    required AppSettings settings,
    bool discoverLan = false,
  }) async {
    calls += 1;
    final notice = quotaNotice;
    if (notice != null) {
      throw TurnQuotaBlockedException(notice);
    }
    throw RelayRequiredException(relayErrorCode: relayErrorCode);
  }
}

String _invite() => encodeInviteUrl(
  const InvitePayload(
    roomId: 'room1234',
    hostId: 'host',
    secret: 'secret-AbCdEf0123456789',
    signalingUrl: 'https://signal.example',
  ),
  baseUrl: kInviteBaseUrl,
);

MatchCoordinator _coordinator({
  String? relayErrorCode,
  TurnLimitNotice? quotaNotice,
}) => MatchCoordinator(
  photos: TestPhotoLibrary(seed: 1),
  settings: SettingsRepository(),
  connector: _RelayFailingConnector(
    relayErrorCode: relayErrorCode,
    quotaNotice: quotaNotice,
  ),
  includeOnlineTransport: false,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  test('a strict firewall raises the friendly free options prompt', () async {
    final coordinator = _coordinator(relayErrorCode: 'ice_failed');
    addTearDown(coordinator.dispose);
    await coordinator.loadSettings();

    await coordinator.joinMatch(_invite());

    expect(coordinator.state.firewallPrompt, isTrue);
    expect(coordinator.state.firewallRelayErrorCode, 'ice_failed');
    expect(coordinator.state.errorMessage, isNull);
    expect(coordinator.state.loadingMessage, isNull);
  });

  test('TURN_UNAVAILABLE keeps its error message and prompts Wi-Fi/self-host', () async {
    final coordinator = _coordinator(relayErrorCode: 'TURN_UNAVAILABLE');
    addTearDown(coordinator.dispose);
    await coordinator.loadSettings();

    await coordinator.joinMatch(_invite());

    expect(coordinator.state.firewallPrompt, isTrue);
    expect(coordinator.state.firewallRelayErrorCode, 'TURN_UNAVAILABLE');
    expect(coordinator.state.errorMessage, isNotNull);
  });

  test('daily quota exceeded shows firewall prompt with reset notice', () async {
    final notice = TurnLimitNotice(
      reason: 'DAILY_TURN_LIMIT_REACHED',
      dailyLimit: 3,
      usedToday: 3,
      retryAtUtc: DateTime.utc(2026, 12, 21),
    );
    final coordinator = _coordinator(quotaNotice: notice);
    addTearDown(coordinator.dispose);
    await coordinator.loadSettings();

    await coordinator.joinMatch(_invite());

    expect(coordinator.state.firewallPrompt, isTrue);
    expect(coordinator.state.firewallRelayErrorCode, 'DAILY_TURN_LIMIT_REACHED');
    expect(coordinator.state.turnLimitNotice?.dailyLimit, 3);
    expect(coordinator.state.errorMessage, isNotNull);
  });

  test('a relay error keeps its code and retry re-runs the join', () async {
    final connector = _RelayFailingConnector(relayErrorCode: 'TURN_UNAVAILABLE');
    final coordinator = MatchCoordinator(
      photos: TestPhotoLibrary(seed: 1),
      settings: SettingsRepository(),
      connector: connector,
      includeOnlineTransport: false,
    );
    addTearDown(coordinator.dispose);
    await coordinator.loadSettings();
    await coordinator.joinMatch(_invite());

    expect(coordinator.state.firewallRelayErrorCode, 'TURN_UNAVAILABLE');
    expect(connector.calls, 1);

    await coordinator.retryPendingJoin();
    expect(connector.calls, 2);
    expect(coordinator.state.firewallPrompt, isTrue);
  });

  test('dismissing the prompt clears it', () async {
    final coordinator = _coordinator(relayErrorCode: 'ice_failed');
    addTearDown(coordinator.dispose);
    await coordinator.loadSettings();
    await coordinator.joinMatch(_invite());

    coordinator.dismissFirewallPrompt();
    expect(coordinator.state.firewallPrompt, isFalse);
  });
}
