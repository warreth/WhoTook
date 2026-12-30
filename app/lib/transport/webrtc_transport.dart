import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:http/http.dart' as http;
import 'package:web_socket_channel/web_socket_channel.dart';

import '../core/models/models.dart';
import '../core/protocol/wire_message.dart';
import '../core/qr/invite_codec.dart';
import 'game_transport.dart';

/// Raised when the signaling server refused TURN for this IP and direct P2P
/// also failed, so the player has to move to the same Wi-Fi or a hotspot.
class TurnQuotaBlockedException implements Exception {
  const TurnQuotaBlockedException(this.notice);

  final TurnLimitNotice notice;

  @override
  String toString() => 'TurnQuotaBlockedException(${notice.reason})';
}

/// Direct P2P failed and no relay credentials were available. This is the
/// strict 5G / carrier-NAT case the lobby explains to the player.
class RelayRequiredException implements Exception {
  const RelayRequiredException({this.relayErrorCode});

  final String? relayErrorCode;

  @override
  String toString() => 'RelayRequiredException($relayErrorCode)';
}

class IceServerConfig {
  const IceServerConfig({required this.urls, this.username, this.credential});

  final List<String> urls;
  final String? username;
  final String? credential;

  Map<String, dynamic> toWebRtc() => <String, dynamic>{
    'urls': urls,
    if (username != null) 'username': username,
    if (credential != null) 'credential': credential,
  };

  static IceServerConfig fromJson(Map<String, dynamic> json) {
    final raw = json['urls'];
    final urls = raw is List
        ? raw.map((e) => e.toString()).toList()
        : <String>[raw.toString()];
    return IceServerConfig(
      urls: urls,
      username: json['username'] as String?,
      credential: json['credential'] as String?,
    );
  }
}

const String kDefaultStunServer = 'stun:stun.cloudflare.com:3478';

/// Pacing thresholds for chunked photo transfers over WebRTC DataChannels.
/// Keeping the SCTP buffer below 256 KB stops photo bursts from crowding out
/// control messages or overflowing mobile socket buffers.
const int kWebRtcHighWaterBytes = 256 * 1024;
const int kWebRtcLowWaterBytes = 64 * 1024;
const int _kBackpressurePayloadThreshold = 2048;
const Duration _kBackpressurePollInterval = Duration(milliseconds: 15);
const int _kMaxBackpressureWaitIterations = 200;

/// Waits briefly until [channel] drains below [highWaterBytes] before queueing
/// another large frame. Exposed for transport backpressure unit tests.
@visibleForTesting
Future<void> waitForDataChannelDrain({
  required int? Function() readBufferedAmount,
  required bool Function() isChannelOpen,
  Future<int?> Function()? readBufferedAmountAsync,
  int highWaterBytes = kWebRtcHighWaterBytes,
  Future<void> Function(Duration)? wait,
}) async {
  final pause = wait ?? Future<void>.delayed;
  Future<int> currentBuffered() async {
    if (readBufferedAmountAsync != null) {
      try {
        final asyncAmount = await readBufferedAmountAsync();
        if (asyncAmount != null) return asyncAmount;
      } on Object {
        // Fall back to the cached synchronous property below.
      }
    }
    return readBufferedAmount() ?? 0;
  }

  for (var i = 0; i < _kMaxBackpressureWaitIterations; i++) {
    if (!isChannelOpen()) return;
    final buffered = await currentBuffered();
    if (buffered <= highWaterBytes) return;
    await pause(_kBackpressurePollInterval);
  }
}

Future<void> _sendWithBackpressure(
  RTCDataChannel? channel,
  WireMessage message,
) async {
  if (channel == null ||
      channel.state != RTCDataChannelState.RTCDataChannelOpen) {
    throw const TransportException('not_connected', 'data channel is not open');
  }
  final encoded = message.encode();
  if (encoded.length >= _kBackpressurePayloadThreshold) {
    await waitForDataChannelDrain(
      readBufferedAmount: () => channel.bufferedAmount,
      readBufferedAmountAsync: () async => await channel.getBufferedAmount(),
      isChannelOpen: () =>
          channel.state == RTCDataChannelState.RTCDataChannelOpen,
    );
    if (channel.state != RTCDataChannelState.RTCDataChannelOpen) {
      throw const TransportException(
        'not_connected',
        'data channel closed during backpressure wait',
      );
    }
  }
  try {
    await channel.send(RTCDataChannelMessage(encoded));
  } on TransportException {
    rethrow;
  } on Object catch (error) {
    throw TransportException('send_failed', error.toString());
  }
}

Future<void> _tryRestartIce(
  RTCPeerConnection peer, {
  void Function(String type, Map<String, dynamic> payload)? sendOffer,
}) async {
  try {
    await peer.restartIce();
    if (sendOffer != null) {
      final offer = await peer.createOffer(<String, dynamic>{
        'iceRestart': true,
      });
      await peer.setLocalDescription(offer);
      sendOffer('offer', <String, dynamic>{
        'sdp': offer.sdp,
        'type': offer.type,
      });
    }
  } on Object {
    // Some platform implementations or closed states reject ICE restart.
  }
}

class IceConfig {
  const IceConfig({
    required this.turnAllowed,
    required this.iceServers,
    this.reason,
    this.dailyLimit = 3,
    this.usedToday = 0,
    this.remainingToday = 0,
    this.retryAtUtc,
    this.expiresAtUtc,
  });

  final bool turnAllowed;
  final List<IceServerConfig> iceServers;
  final String? reason;
  final int dailyLimit;
  final int usedToday;
  final int remainingToday;
  final DateTime? retryAtUtc;
  final DateTime? expiresAtUtc;

  Map<String, dynamic> toRtcConfiguration() => <String, dynamic>{
    'iceServers': iceServers.map((s) => s.toWebRtc()).toList(),
    'sdpSemantics': 'unified-plan',
  };

  factory IceConfig.fromJson(Map<String, dynamic> json) {
    final servers = <IceServerConfig>[];
    for (final entry in (json['iceServers'] as List<dynamic>? ?? const [])) {
      if (entry is Map<String, dynamic>) {
        servers.add(IceServerConfig.fromJson(entry));
      }
    }
    final retry = json['retryAtUtc'];
    final expires = json['expiresAtUtc'] ?? json['expiresAt'];
    final remaining = json['remainingToday'] ?? json['remainingMatchesToday'];
    return IceConfig(
      turnAllowed: json['turnAllowed'] as bool? ?? false,
      iceServers: servers,
      reason: json['reason'] as String?,
      dailyLimit: json['dailyLimit'] as int? ?? 3,
      usedToday: json['usedToday'] as int? ?? 0,
      remainingToday: remaining as int? ?? 0,
      retryAtUtc: retry is String ? DateTime.tryParse(retry) : null,
      expiresAtUtc: expires is String ? DateTime.tryParse(expires) : null,
    );
  }
}

/// Asks the signaling Worker for ICE servers (free rate-limited public TURN
/// or STUN-only when capped/unavailable). A custom TURN server from Settings
/// always wins so a self-hosted match does not depend on the shared pool.
class SignalingIceClient {
  SignalingIceClient({
    required this.signalingUrl,
    http.Client? httpClient,
    this.timeout = const Duration(seconds: 8),
  }) : _http = httpClient;

  final String signalingUrl;
  final Duration timeout;
  final http.Client? _http;

  Future<IceConfig> fetch({
    required String roomId,
    required String token,
    String? role,
    AppSettings settings = const AppSettings(),
  }) async {
    final custom = _customTurn(settings);
    if (custom != null) {
      // A self-hosted relay does not need our `/ice-config` contract.
      return IceConfig(
        turnAllowed: true,
        iceServers: <IceServerConfig>[
          const IceServerConfig(urls: <String>[kDefaultStunServer]),
          custom,
        ],
      );
    }
    // A `wss://` custom URL is common, but ICE config is a plain HTTPS call.
    final origin = signalingUrl
        .replaceFirst(RegExp(r'^ws://'), 'http://')
        .replaceFirst(RegExp(r'^wss://'), 'https://');
    final base = Uri.parse(origin);
    final endpoint = base.replace(
      path: '${base.path.replaceAll(RegExp(r'/+$'), '')}/ice-config',
      query: null,
      fragment: null,
    );
    final client = _http ?? http.Client();
    final http.Response response;
    try {
      response = await client
          .post(
            endpoint,
            headers: <String, String>{'Content-Type': 'application/json'},
            body: jsonEncode(<String, String>{
              'roomId': roomId,
              'token': token,
              'role': ?role,
            }),
          )
          .timeout(timeout);
    } finally {
      if (_http == null) client.close();
    }

    if (response.statusCode == 401) {
      String? error;
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic> && decoded['error'] is String) {
          error = decoded['error'] as String;
        }
      } on FormatException {
        // A plain 401 from an older Worker has no body to inspect.
      }
      if (error == 'NO_ROOM') {
        throw const TransportException(
          'room_not_ready',
          'host has not opened the room yet',
        );
      }
      throw const TransportException('unauthorized', 'room token rejected');
    }
    if (response.statusCode == 429) {
      String reason = 'rate_limited';
      DateTime? retryAtUtc;
      int dailyLimit = 3;
      int usedToday = 0;
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          if (decoded['reason'] is String) {
            reason = decoded['reason'] as String;
          } else if (decoded['error'] is String) {
            reason = decoded['error'] as String;
          }
          final retry = decoded['retryAtUtc'];
          if (retry is String) retryAtUtc = DateTime.tryParse(retry);
          if (decoded['dailyLimit'] is int) {
            dailyLimit = decoded['dailyLimit'] as int;
          }
          if (decoded['usedToday'] is int) {
            usedToday = decoded['usedToday'] as int;
          }
        }
      } on FormatException {
        // Fall back to default rate_limited STUN-only config.
      }
      return IceConfig(
        turnAllowed: false,
        reason: reason,
        dailyLimit: dailyLimit,
        usedToday: usedToday,
        remainingToday: 0,
        retryAtUtc: retryAtUtc,
        iceServers: const <IceServerConfig>[
          IceServerConfig(urls: <String>[kDefaultStunServer]),
        ],
      );
    }
    if (response.statusCode != 200) {
      throw TransportException(
        'ice_config_failed',
        'status ${response.statusCode}',
      );
    }
    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    return IceConfig.fromJson(decoded);
  }

  IceServerConfig? _customTurn(AppSettings settings) {
    final url = settings.customTurnUrl?.trim();
    if (url == null || url.isEmpty) return null;
    final username = settings.customTurnUsername?.trim();
    final credential = settings.customTurnCredential?.trim();
    return IceServerConfig(
      urls: <String>[url],
      username: (username == null || username.isEmpty) ? null : username,
      credential: (credential == null || credential.isEmpty)
          ? null
          : credential,
    );
  }
}

/// Shared WebSocket signaling + DataChannel plumbing for both roles.
abstract class _WebRtcTransportBase {
  _WebRtcTransportBase({required this.invite, required this.role});

  final InvitePayload invite;
  final String role;

  final StreamController<WireMessage> _messages =
      StreamController<WireMessage>.broadcast();
  final StreamController<void> _disconnected =
      StreamController<void>.broadcast();

  WebSocketChannel? _signaling;
  RTCPeerConnection? _peer;
  RTCDataChannel? _channel;
  StreamSubscription<dynamic>? _signalingSub;
  TurnLimitNotice? _turnNotice;
  bool _usesRelay = false;
  bool _disposed = false;
  bool _disconnectFired = false;
  bool _iceRestartAttempted = false;
  Timer? _disconnectGrace;
  Timer? _signalingKeepalive;

  Stream<WireMessage> get messages => _messages.stream;

  Stream<void> get disconnected => _disconnected.stream;

  TurnLimitNotice? get turnLimitNotice => _turnNotice;

  bool get usesRelay => _usesRelay;

  Uri get signalingUri {
    final base = invite.signalingUrl;
    if (base == null || base.isEmpty) {
      throw const TransportException(
        'no_signaling',
        'invite has no signaling url',
      );
    }
    final origin = base.replaceFirst(RegExp(r'^http'), 'ws');
    return Uri.parse(
      '${origin.replaceAll(RegExp(r'/+$'), '')}/room/${invite.roomId}'
      '?role=$role&token=${invite.secret}',
    );
  }

  Future<void> openSignaling() async {
    final channel = WebSocketChannel.connect(signalingUri);
    try {
      await channel.ready.timeout(
        const Duration(seconds: 8),
        onTimeout: () => throw const TransportException(
          'signaling_timeout',
          'server unreachable',
        ),
      );
    } on Object {
      await channel.sink.close().catchError((Object _) {});
      rethrow;
    }
    if (_disposed) {
      await channel.sink.close().catchError((Object _) {});
      return;
    }
    _signaling = channel;
    _signalingSub = channel.stream.listen(
      _onSignalingFrame,
      onDone: _onSignalingClosed,
      onError: (Object _) => _onSignalingClosed(),
      cancelOnError: true,
    );
    _startSignalingKeepalive();
  }

  void _startSignalingKeepalive() {
    _signalingKeepalive?.cancel();
    _signalingKeepalive = Timer.periodic(const Duration(seconds: 25), (_) {
      if (_disposed) return;
      final signaling = _signaling;
      if (signaling == null) return;
      try {
        signaling.sink.add('ping');
      } on Object {
        // Closed sinks trigger _onSignalingClosed via stream listeners.
      }
    });
  }

  void _stopSignalingKeepalive() {
    _signalingKeepalive?.cancel();
    _signalingKeepalive = null;
  }

  void _onSignalingClosed() {
    _stopSignalingKeepalive();
    _signaling = null;
    // Keep live P2P/TURN DataChannels intact if only the signaling WS drops.
    if (_channel?.state != RTCDataChannelState.RTCDataChannelOpen) {
      _fireDisconnected();
    }
  }

  void _onSignalingFrame(dynamic data) {
    final String raw;
    try {
      raw = data is String
          ? data
          : (data is List<int> ? utf8.decode(data) : '');
    } on FormatException {
      return;
    }
    if (raw.isEmpty || raw == 'pong' || raw == 'ping') return;
    final Map<String, dynamic> parsed;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return;
      parsed = decoded;
    } on FormatException {
      return;
    }
    switch (parsed['type']) {
      case 'welcome':
        onWelcome(parsed);
      case 'peer_joined':
        onPeerJoined(parsed);
      case 'offer':
        unawaited(onOffer(parsed).catchError((Object _) {}));
      case 'answer':
        unawaited(onAnswer(parsed).catchError((Object _) {}));
      case 'ice':
        unawaited(onRemoteIce(parsed).catchError((Object _) {}));
      case 'peer_left':
      case 'host_disconnected':
        // Keep the signaling socket and keepalive alive so a reconnecting host
        // can send a fresh offer without requiring the client to redial.
        break;
      case 'room_closed':
        // Real room exits travel over the open DataChannel; a stray signaling
        // close frame must not tear down a healthy live P2P link.
        if (_channel?.state != RTCDataChannelState.RTCDataChannelOpen) {
          _fireDisconnected();
        }
    }
  }

  void onWelcome(Map<String, dynamic> frame);

  void onPeerJoined(Map<String, dynamic> frame) {}

  Future<void> onOffer(Map<String, dynamic> frame);

  Future<void> onAnswer(Map<String, dynamic> frame);

  Future<void> onRemoteIce(Map<String, dynamic> frame);

  void sendSignal(String type, {String? to, Map<String, dynamic>? payload}) {
    final signaling = _signaling;
    if (signaling == null) return;
    try {
      signaling.sink.add(
        jsonEncode(<String, dynamic>{
          'type': type,
          'to': ?to,
          'payload': payload ?? const <String, dynamic>{},
        }),
      );
    } on Object {
      // Ignore send errors on a closing signaling channel.
    }
  }

  void attachChannel(RTCDataChannel channel, {void Function()? onOpen}) {
    _channel = channel;
    channel.onMessage = (message) {
      try {
        final decoded = WireMessage.decode(message.text);
        if (!_messages.isClosed) _messages.add(decoded);
      } on WireFormatException {
        // A malformed application frame never closes the peer connection.
      }
    };
    channel.onDataChannelState = (state) {
      if (state == RTCDataChannelState.RTCDataChannelOpen) {
        onOpen?.call();
        unawaited(_detectRelay());
      }
      if (state == RTCDataChannelState.RTCDataChannelClosed) {
        _fireDisconnected();
      }
    };
    if (channel.state == RTCDataChannelState.RTCDataChannelOpen) {
      onOpen?.call();
      unawaited(_detectRelay());
    }
  }

  Future<void> _detectRelay() async {
    final peer = _peer;
    if (peer == null) return;
    _usesRelay = await peerConnectionUsesRelay(peer);
  }

  Future<void> sendOverChannel(WireMessage message) =>
      _sendWithBackpressure(_channel, message);

  void _monitorPeerConnection(RTCPeerConnection peer) {
    void onTransientDisconnect() {
      if (_disposed || _disconnectFired) return;
      if (!_iceRestartAttempted) {
        _iceRestartAttempted = true;
        unawaited(_tryRestartIce(peer));
      }
      _disconnectGrace ??= Timer(
        const Duration(seconds: 8),
        _fireDisconnected,
      );
    }

    void onRecovered() {
      _iceRestartAttempted = false;
      _disconnectGrace?.cancel();
      _disconnectGrace = null;
    }

    peer.onConnectionState = (state) {
      if (state == RTCPeerConnectionState.RTCPeerConnectionStateFailed ||
          state == RTCPeerConnectionState.RTCPeerConnectionStateClosed) {
        _fireDisconnected();
      } else if (state ==
          RTCPeerConnectionState.RTCPeerConnectionStateDisconnected) {
        onTransientDisconnect();
      } else if (state ==
          RTCPeerConnectionState.RTCPeerConnectionStateConnected) {
        onRecovered();
      }
    };
    peer.onIceConnectionState = (state) {
      if (state == RTCIceConnectionState.RTCIceConnectionStateFailed ||
          state == RTCIceConnectionState.RTCIceConnectionStateClosed) {
        _fireDisconnected();
      } else if (state ==
          RTCIceConnectionState.RTCIceConnectionStateDisconnected) {
        onTransientDisconnect();
      } else if (state ==
              RTCIceConnectionState.RTCIceConnectionStateConnected ||
          state == RTCIceConnectionState.RTCIceConnectionStateCompleted) {
        onRecovered();
      }
    };
  }

  void _fireDisconnected() {
    if (_disconnectFired) return;
    _disconnectFired = true;
    _disconnectGrace?.cancel();
    _disconnectGrace = null;
    if (!_disconnected.isClosed) _disconnected.add(null);
  }

  Future<void> closeAll() async {
    _disposed = true;
    _stopSignalingKeepalive();
    _disconnectGrace?.cancel();
    _disconnectGrace = null;
    await _signalingSub?.cancel();
    _signalingSub = null;
    await _signaling?.sink.close();
    _signaling = null;
    await _channel?.close();
    _channel = null;
    await _peer?.close();
    _peer = null;
    await _messages.close();
    await _disconnected.close();
  }
}

/// Converts an HTTP(S) signaling origin to the matching WebSocket scheme.
String _toWebSocketOrigin(String url) {
  if (url.startsWith('https://')) return 'wss://${url.substring(8)}';
  if (url.startsWith('http://')) return 'ws://${url.substring(7)}';
  return url;
}

/// True when the selected ICE candidate pair relays through TURN.
Future<bool> peerConnectionUsesRelay(RTCPeerConnection peer) async {
  try {
    final reports = await peer.getStats();
    final candidateTypes = <String, String>{};
    StatsReport? selected;
    for (final report in reports) {
      if (report.type == 'local-candidate' ||
          report.type == 'remote-candidate') {
        final type = report.values['candidateType'];
        if (type is String) candidateTypes[report.id] = type;
      } else if (report.type == 'candidate-pair') {
        final state = report.values['state'];
        final nominated = report.values['nominated'];
        final selectedFlag = report.values['selected'];
        final isSelected =
            nominated == true ||
            nominated == 'true' ||
            selectedFlag == true ||
            selectedFlag == 'true';
        if (state == 'succeeded' && isSelected) selected = report;
      }
    }
    if (selected == null) return false;
    final local = candidateTypes[selected.values['localCandidateId']];
    final remote = candidateTypes[selected.values['remoteCandidateId']];
    return local == 'relay' || remote == 'relay';
  } on Object {
    return false;
  }
}

/// Host side of the online path. One peer connection per remote player is
/// created by the host when the signaling server reports a joiner.
class WebRtcHostTransport implements HostTransport {
  WebRtcHostTransport({
    required this.invite,
    required this.iceClient,
    this.settings = const AppSettings(),
  });

  final InvitePayload invite;
  final SignalingIceClient iceClient;
  final AppSettings settings;

  final StreamController<String> _connected =
      StreamController<String>.broadcast();
  final StreamController<String> _disconnected =
      StreamController<String>.broadcast();
  final StreamController<HostIncomingMessage> _messages =
      StreamController<HostIncomingMessage>.broadcast();
  final Map<String, WebRtcHostPeer> _peers = <String, WebRtcHostPeer>{};
  final Map<String, int> _peerGenerations = <String, int>{};

  WebSocketChannel? _signaling;
  StreamSubscription<dynamic>? _signalingSub;
  Timer? _signalingRetry;
  Timer? _signalingKeepalive;
  int _signalingAttempts = 0;
  IceConfig? _iceConfig;
  Future<IceConfig>? _iceFuture;
  bool _closed = false;

  @override
  Stream<String> get clientConnected => _connected.stream;

  @override
  Stream<String> get clientDisconnected => _disconnected.stream;

  @override
  Stream<HostIncomingMessage> get messages => _messages.stream;

  @override
  String? get localLanEndpoint => null;

  @override
  Set<String> get clientIds => _peers.entries
      .where((entry) => entry.value.isOpen)
      .map((entry) => entry.key)
      .toSet();

  @override
  bool isRelayed(String clientId) => _peers[clientId]?.usesRelay ?? false;

  @override
  Future<void> start() async {
    if (_closed || _signaling != null) return;
    final fromInvite = invite.signalingUrl?.trim();
    final rawBase = (fromInvite != null && fromInvite.isNotEmpty)
        ? fromInvite
        : iceClient.signalingUrl;
    final origin = _toWebSocketOrigin(rawBase);
    final uri = Uri.parse(
      '${origin.replaceAll(RegExp(r'/+$'), '')}'
      '/room/${invite.roomId}?role=host&token=${invite.secret}',
    );
    final channel = WebSocketChannel.connect(uri);
    try {
      await channel.ready.timeout(
        const Duration(seconds: 8),
        onTimeout: () => throw const TransportException(
          'signaling_timeout',
          'server unreachable',
        ),
      );
    } on Object {
      unawaited(channel.sink.close());
      rethrow;
    }
    if (_closed) {
      await channel.sink.close();
      return;
    }
    await _signalingSub?.cancel();
    _signaling = channel;
    _signalingAttempts = 0;
    _signalingSub = channel.stream.listen(
      _onFrame,
      onDone: () => _onSignalingClosed(channel),
      onError: (Object _) => _onSignalingClosed(channel),
      cancelOnError: true,
    );
    _startSignalingKeepalive();
  }

  void _startSignalingKeepalive() {
    _signalingKeepalive?.cancel();
    _signalingKeepalive = Timer.periodic(const Duration(seconds: 25), (_) {
      if (_closed) return;
      final signaling = _signaling;
      if (signaling == null) return;
      try {
        signaling.sink.add('ping');
      } on Object {
        // Closed sinks trigger _onSignalingClosed via stream listeners.
      }
    });
  }

  void _stopSignalingKeepalive() {
    _signalingKeepalive?.cancel();
    _signalingKeepalive = null;
  }

  void _onSignalingClosed(WebSocketChannel channel) {
    if (_closed || !identical(_signaling, channel)) return;
    _stopSignalingKeepalive();
    _signaling = null;
    _scheduleSignalingRetry();
  }

  void _scheduleSignalingRetry() {
    if (_closed || _signalingRetry != null) return;
    final delay = switch (_signalingAttempts++) {
      0 => const Duration(seconds: 1),
      1 => const Duration(seconds: 2),
      2 => const Duration(seconds: 4),
      3 => const Duration(seconds: 8),
      _ => const Duration(seconds: 15),
    };
    _signalingRetry = Timer(delay, () {
      _signalingRetry = null;
      if (_closed) return;
      unawaited(_reconnectSignaling());
    });
  }

  Future<void> _reconnectSignaling() async {
    try {
      await start();
    } on Object {
      _scheduleSignalingRetry();
    }
  }

  Future<void> _onFrame(dynamic data) async {
    if (_closed) return;
    final String raw;
    try {
      raw = data is String
          ? data
          : (data is List<int> ? utf8.decode(data) : '');
    } on FormatException {
      return;
    }
    if (raw.isEmpty || raw == 'pong' || raw == 'ping') return;
    final Map<String, dynamic> frame;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return;
      frame = decoded;
    } on FormatException {
      return;
    }
    await handleSignalingFrame(frame);
  }

  /// Routes one signaling frame. Public so frame parsing can be unit tested
  /// without a live WebSocket or a native peer connection.
  Future<void> handleSignalingFrame(Map<String, dynamic> frame) async {
    if (_closed) return;
    switch (frame['type']) {
      case 'peer_joined':
        final peerId = frame['peerId'] as String?;
        if (peerId == null) return;
        if (_peers[peerId]?.isOpen == true) return;
        final gen = (_peerGenerations[peerId] ?? 0) + 1;
        _peerGenerations[peerId] = gen;
        final existing = _peers.remove(peerId);
        if (existing != null) await existing.close();
        final config = await _ensureIce();
        if (_closed || _peerGenerations[peerId] != gen) return;
        final peer = _createPeer(peerId, config);
        _peers[peerId] = peer;
        try {
          await peer.createOffer();
        } finally {
          if (_closed || _peerGenerations[peerId] != gen) {
            if (_peers[peerId] == peer) _peers.remove(peerId);
            await peer.close();
          }
        }
      case 'answer':
        final from = frame['from'] as String?;
        final payload = frame['payload'] as Map<String, dynamic>?;
        if (from == null || payload == null) return;
        await _peers[from]?.onAnswer(
          RTCSessionDescription(
            payload['sdp'] as String?,
            payload['type'] as String?,
          ),
        );
      case 'ice':
        final from = frame['from'] as String?;
        final payload = frame['payload'] as Map<String, dynamic>?;
        final candidate = payload?['candidate'] as String?;
        if (from == null || candidate == null) return;
        await _peers[from]?.onRemoteIce(
          RTCIceCandidate(
            candidate,
            payload!['sdpMid'] as String?,
            payload['sdpMLineIndex'] as int?,
          ),
        );
      case 'peer_left':
        final peerId = frame['peerId'] as String?;
        if (peerId == null) return;
        final peer = _peers[peerId];
        if (peer != null && peer.isOpen) return;
        _peers.remove(peerId);
        await peer?.close();
        if (!_disconnected.isClosed) _disconnected.add(peerId);
    }
  }

  WebRtcHostPeer _createPeer(String peerId, IceConfig config) => WebRtcHostPeer(
    peerId: peerId,
    configuration: config.toRtcConfiguration(),
    sendSignal: (type, payload) => _sendSignal(type, peerId, payload),
    onMessage: (message) {
      if (!_messages.isClosed) {
        _messages.add(HostIncomingMessage(clientId: peerId, message: message));
      }
    },
    onOpen: () {
      if (!_connected.isClosed) _connected.add(peerId);
    },
    onClosed: () {
      _peers.remove(peerId);
      if (!_disconnected.isClosed) _disconnected.add(peerId);
    },
  );

  /// Fetches ICE once, on the first remote peer, so a LAN-only match never
  /// asks the signalling server for TURN credentials.
  Future<IceConfig> _ensureIce() {
    final existing = _iceConfig;
    if (existing != null) {
      final expires = existing.expiresAtUtc;
      if (expires == null ||
          expires.isAfter(
            DateTime.now().toUtc().add(const Duration(minutes: 3)),
          )) {
        return Future.value(existing);
      }
      _iceConfig = null;
    }
    final pending = _iceFuture;
    if (pending != null) return pending;
    final future = _loadIce();
    _iceFuture = future;
    return future;
  }

  Future<IceConfig> _loadIce() async {
    try {
      final config = await iceClient.fetch(
        roomId: invite.roomId,
        token: invite.secret,
        role: 'host',
        settings: settings,
      );
      // Only cache credentials with a real relay grant, expiry, or a clean
      // STUN-only response; transient failures/denials stay uncached so
      // subsequent peers can retry TURN.
      if (config.turnAllowed ||
          config.expiresAtUtc != null ||
          config.reason == null) {
        _iceConfig = config;
      }
      return config;
    } on Object {
      // A missing relay must not block a direct connection, and transient
      // failures must not permanently stick on STUN-only fallback.
      return const IceConfig(
        turnAllowed: false,
        iceServers: <IceServerConfig>[
          IceServerConfig(urls: <String>[kDefaultStunServer]),
        ],
      );
    } finally {
      _iceFuture = null;
    }
  }

  @visibleForTesting
  Future<IceConfig> fetchIceForTest() => _ensureIce();

  void _sendSignal(String type, String to, Map<String, dynamic> payload) {
    final signaling = _signaling;
    if (signaling == null) return;
    try {
      signaling.sink.add(
        jsonEncode(<String, dynamic>{'type': type, 'to': to, 'payload': payload}),
      );
    } on Object {
      // Ignore send errors while signaling is reconnecting.
    }
  }

  @override
  Future<void> sendToClient(String clientId, WireMessage message) async {
    final peer = _peers[clientId];
    if (peer == null) {
      throw TransportException('unknown_client', 'no peer for $clientId');
    }
    await peer.send(message);
  }

  @override
  Future<void> broadcast(WireMessage message) async {
    final peers = List<WebRtcHostPeer>.of(_peers.values)
        .where((peer) => peer.isOpen)
        .toList(growable: false);
    if (peers.isEmpty) return;
    await Future.wait(
      peers.map((peer) async {
        try {
          await peer.send(message);
        } on TransportException {
          // A peer that is closing must not abort delivery to healthy peers.
        }
      }),
    );
  }

  @override
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    _stopSignalingKeepalive();
    _signalingRetry?.cancel();
    _signalingRetry = null;
    await _signalingSub?.cancel();
    _signalingSub = null;
    for (final peer in _peers.values) {
      await peer.close();
    }
    _peers.clear();
    try {
      await _signaling?.sink.close(1000, 'host closed');
    } on Object {
      // Ignore close errors on already-closed signaling sinks.
    }
    _signaling = null;
    await _connected.close();
    await _disconnected.close();
    await _messages.close();
  }
}

/// Host end of one remote player.
class WebRtcHostPeer {
  WebRtcHostPeer({
    required this.peerId,
    required this.configuration,
    required this.sendSignal,
    required this.onMessage,
    required this.onOpen,
    required this.onClosed,
  });

  final String peerId;
  final Map<String, dynamic> configuration;
  final void Function(String type, Map<String, dynamic> payload) sendSignal;
  final void Function(WireMessage message) onMessage;
  final void Function() onOpen;
  final void Function() onClosed;

  RTCPeerConnection? _peer;
  RTCDataChannel? _channel;
  bool _usesRelay = false;
  bool _remoteDescriptionSet = false;
  bool _closedNotified = false;
  bool _iceRestartAttempted = false;
  Timer? _disconnectGrace;
  final List<RTCIceCandidate> _pendingRemoteIce = <RTCIceCandidate>[];

  bool get isOpen => _channel?.state == RTCDataChannelState.RTCDataChannelOpen;

  bool get usesRelay => _usesRelay;

  void _notifyClosed() {
    if (_closedNotified) return;
    _closedNotified = true;
    _disconnectGrace?.cancel();
    _disconnectGrace = null;
    onClosed();
  }

  Future<void> createOffer() async {
    final peer = await createPeerConnection(configuration);
    _peer = peer;
    final channel = await peer.createDataChannel(
      'game',
      RTCDataChannelInit()..ordered = true,
    );
    _channel = channel;
    _bindChannel(channel);
    void onTransientDisconnect() {
      if (_closedNotified) return;
      if (!_iceRestartAttempted) {
        _iceRestartAttempted = true;
        unawaited(_tryRestartIce(peer, sendOffer: sendSignal));
      }
      _disconnectGrace ??= Timer(const Duration(seconds: 8), _notifyClosed);
    }

    void onRecovered() {
      _iceRestartAttempted = false;
      _disconnectGrace?.cancel();
      _disconnectGrace = null;
    }

    peer.onConnectionState = (state) {
      if (state == RTCPeerConnectionState.RTCPeerConnectionStateFailed ||
          state == RTCPeerConnectionState.RTCPeerConnectionStateClosed) {
        _notifyClosed();
      } else if (state ==
          RTCPeerConnectionState.RTCPeerConnectionStateDisconnected) {
        onTransientDisconnect();
      } else if (state ==
          RTCPeerConnectionState.RTCPeerConnectionStateConnected) {
        onRecovered();
      }
    };
    peer.onIceConnectionState = (state) {
      if (state == RTCIceConnectionState.RTCIceConnectionStateFailed ||
          state == RTCIceConnectionState.RTCIceConnectionStateClosed) {
        _notifyClosed();
      } else if (state ==
          RTCIceConnectionState.RTCIceConnectionStateDisconnected) {
        onTransientDisconnect();
      } else if (state ==
              RTCIceConnectionState.RTCIceConnectionStateConnected ||
          state == RTCIceConnectionState.RTCIceConnectionStateCompleted) {
        onRecovered();
      }
    };

    peer.onIceCandidate = (candidate) {
      if (candidate.candidate == null) return;
      sendSignal('ice', <String, dynamic>{
        'candidate': candidate.candidate,
        'sdpMid': candidate.sdpMid,
        'sdpMLineIndex': candidate.sdpMLineIndex,
      });
    };

    final offer = await peer.createOffer();
    await peer.setLocalDescription(offer);
    sendSignal('offer', <String, dynamic>{
      'sdp': offer.sdp,
      'type': offer.type,
    });
  }

  Future<void> onAnswer(RTCSessionDescription answer) async {
    final peer = _peer;
    if (peer == null) return;
    await peer.setRemoteDescription(answer);
    _remoteDescriptionSet = true;
    for (final candidate in List<RTCIceCandidate>.from(_pendingRemoteIce)) {
      await peer.addCandidate(candidate);
    }
    _pendingRemoteIce.clear();
  }

  Future<void> onRemoteIce(RTCIceCandidate candidate) async {
    final peer = _peer;
    if (peer == null || !_remoteDescriptionSet) {
      _pendingRemoteIce.add(candidate);
      return;
    }
    await peer.addCandidate(candidate);
  }

  void _bindChannel(RTCDataChannel channel) {
    channel.onDataChannelState = (state) {
      if (state == RTCDataChannelState.RTCDataChannelOpen) {
        onOpen();
        unawaited(_detectRelay());
      }
      if (state == RTCDataChannelState.RTCDataChannelClosed) _notifyClosed();
    };
    channel.onMessage = (message) {
      try {
        onMessage(WireMessage.decode(message.text));
      } on WireFormatException {
        // Ignore malformed frames rather than tearing down a healthy peer.
      }
    };
  }

  Future<void> _detectRelay() async {
    final peer = _peer;
    if (peer == null) return;
    _usesRelay = await peerConnectionUsesRelay(peer);
  }

  Future<void> send(WireMessage message) =>
      _sendWithBackpressure(_channel, message);

  Future<void> close() async {
    _disconnectGrace?.cancel();
    _disconnectGrace = null;
    _closedNotified = true;
    _remoteDescriptionSet = false;
    _pendingRemoteIce.clear();
    await _channel?.close();
    _channel = null;
    await _peer?.close();
    _peer = null;
  }
}

/// Player side of the online path.
class WebRtcClientTransport extends _WebRtcTransportBase
    implements ClientTransport {
  WebRtcClientTransport({
    required super.invite,
    required this.iceClient,
    this.settings = const AppSettings(),
    this.iceTimeout = const Duration(seconds: 20),
  }) : super(role: 'client');

  final SignalingIceClient iceClient;
  final AppSettings settings;
  final Duration iceTimeout;

  IceConfig? _config;
  Completer<void>? _channelOpen;
  bool _remoteDescriptionSet = false;
  final List<RTCIceCandidate> _pendingRemoteIce = <RTCIceCandidate>[];

  @override
  ConnectionMode get mode =>
      _usesRelay ? ConnectionMode.webrtcTurn : ConnectionMode.webrtcP2p;

  @override
  Uri get signalingUri {
    final fromInvite = invite.signalingUrl?.trim();
    final base = (fromInvite != null && fromInvite.isNotEmpty)
        ? fromInvite
        : iceClient.signalingUrl;
    if (base.isEmpty) {
      throw const TransportException(
        'no_signaling',
        'invite has no signaling url',
      );
    }
    final origin = base.replaceFirst(RegExp(r'^http'), 'ws');
    return Uri.parse(
      '${origin.replaceAll(RegExp(r'/+$'), '')}/room/${invite.roomId}'
      '?role=$role&token=${invite.secret}',
    );
  }

  Object _connectFailureException({bool timedOut = false}) {
    final notice = _turnNotice;
    if (notice != null && notice.reason.isNotEmpty) {
      return TurnQuotaBlockedException(notice);
    }
    final reason = _config?.reason;
    if (reason == 'TURN_NOT_CONFIGURED' || reason == 'TURN_UNAVAILABLE') {
      return const TransportException(
        'relay_unavailable',
        'the relay is not available',
      );
    }
    if (timedOut) {
      final relayFailure = relayRequiredForTimeout(_config);
      if (relayFailure != null) return relayFailure;
      return const TransportException('ice_failed', 'peer connection failed');
    }
    return const TransportException('disconnected', 'connection closed');
  }

  @override
  Future<void> connect() async {
    _remoteDescriptionSet = false;
    _pendingRemoteIce.clear();
    _channelOpen = Completer<void>();
    try {
      _config = await _fetchIce();
      if (_disposed) return;
      final reason = _config!.reason;
      if (!_config!.turnAllowed &&
          (reason == 'DAILY_TURN_LIMIT_REACHED' ||
              reason == 'GLOBAL_TURN_LIMIT_REACHED')) {
        _turnNotice = TurnLimitNotice(
          reason: reason!,
          dailyLimit: _config!.dailyLimit,
          usedToday: _config!.usedToday,
          retryAtUtc: _config!.retryAtUtc ?? DateTime.now().toUtc(),
        );
      } else if (_config!.dailyLimit > 0) {
        _turnNotice = TurnLimitNotice(
          reason: '',
          dailyLimit: _config!.dailyLimit,
          usedToday: _config!.usedToday,
          retryAtUtc: _config!.retryAtUtc ?? DateTime.now().toUtc(),
        );
      }
      await openSignaling();
      if (_disposed) return;
      await _channelOpen!.future.timeout(
        iceTimeout,
        onTimeout: () => throw _connectFailureException(timedOut: true),
      );
    } on Object {
      await close();
      rethrow;
    }
  }

  /// Distinguishes a missing/unavailable relay from a generic ICE timeout so
  /// the lobby can show the Wi-Fi / self-hosted relay prompt.
  RelayRequiredException? relayRequiredForTimeout(IceConfig? config) {
    if (config == null) return null;
    if (!config.turnAllowed) {
      return RelayRequiredException(relayErrorCode: config.reason ?? 'ice_failed');
    }
    return null;
  }

  /// The host seeds the room right before it shows the QR code, so a fast
  /// scanner can arrive a moment early.
  Future<IceConfig> _fetchIce() async {
    const delays = <Duration>[
      Duration.zero,
      Duration(seconds: 1),
      Duration(seconds: 2),
      Duration(seconds: 4),
    ];
    Object? lastError;
    for (final delay in delays) {
      if (_disposed) {
        throw const TransportException('disposed', 'client closed');
      }
      if (delay > Duration.zero) await Future<void>.delayed(delay);
      if (_disposed) {
        throw const TransportException('disposed', 'client closed');
      }
      try {
        return await iceClient.fetch(
          roomId: invite.roomId,
          token: invite.secret,
          role: 'client',
          settings: settings,
        );
      } on TransportException catch (error) {
        lastError = error;
        if (error.code != 'room_not_ready') rethrow;
      }
    }
    if (lastError is TransportException) throw lastError;
    throw const TransportException('room_not_ready', 'room is not open yet');
  }

  @override
  void onWelcome(Map<String, dynamic> frame) {}

  @override
  Future<void> onOffer(Map<String, dynamic> frame) async {
    if (_disposed) return;
    final payload = frame['payload'] as Map<String, dynamic>? ?? const {};
    final existingPeer = _peer;
    final existingChannel = _channel;
    if (existingPeer != null &&
        existingChannel != null &&
        existingChannel.state == RTCDataChannelState.RTCDataChannelOpen) {
      try {
        await existingPeer.setRemoteDescription(
          RTCSessionDescription(
            payload['sdp'] as String?,
            payload['type'] as String?,
          ),
        );
        if (_disposed) return;
        _remoteDescriptionSet = true;
        for (final candidate in List<RTCIceCandidate>.from(_pendingRemoteIce)) {
          await existingPeer.addCandidate(candidate);
        }
        _pendingRemoteIce.clear();
        final answer = await existingPeer.createAnswer();
        if (_disposed) return;
        await existingPeer.setLocalDescription(answer);
        sendSignal(
          'answer',
          to: 'host',
          payload: <String, dynamic>{'sdp': answer.sdp, 'type': answer.type},
        );
        unawaited(_detectRelay());
        return;
      } on Object {
        // Fall through to full peer recreation below.
      }
    }

    final oldChannel = _channel;
    final oldPeer = _peer;
    _channel = null;
    _peer = null;
    _remoteDescriptionSet = false;
    _iceRestartAttempted = false;
    _pendingRemoteIce.clear();
    if (oldChannel != null) {
      oldChannel.onDataChannelState = null;
      oldChannel.onMessage = null;
    }
    if (oldPeer != null) {
      oldPeer.onConnectionState = null;
      oldPeer.onIceConnectionState = null;
      oldPeer.onIceCandidate = null;
      oldPeer.onDataChannel = null;
    }
    await oldChannel?.close();
    await oldPeer?.close();
    if (_disposed) return;

    final peer = await createPeerConnection(
      (_config ??
              const IceConfig(
                turnAllowed: false,
                iceServers: <IceServerConfig>[
                  IceServerConfig(urls: <String>[kDefaultStunServer]),
                ],
              ))
          .toRtcConfiguration(),
    );
    if (_disposed) {
      await peer.close();
      return;
    }
    _peer = peer;
    _monitorPeerConnection(peer);

    peer.onDataChannel = (channel) {
      attachChannel(
        channel,
        onOpen: () {
          unawaited(() async {
            try {
              await _detectRelay().timeout(const Duration(milliseconds: 500));
            } on Object {
              // Best-effort relay detection must not stall channel open.
            }
            final open = _channelOpen;
            if (open != null && !open.isCompleted) open.complete();
          }());
        },
      );
    };
    peer.onIceCandidate = (candidate) {
      if (candidate.candidate == null || _disposed) return;
      sendSignal(
        'ice',
        to: 'host',
        payload: <String, dynamic>{
          'candidate': candidate.candidate,
          'sdpMid': candidate.sdpMid,
          'sdpMLineIndex': candidate.sdpMLineIndex,
        },
      );
    };

    await peer.setRemoteDescription(
      RTCSessionDescription(
        payload['sdp'] as String?,
        payload['type'] as String?,
      ),
    );
    if (_disposed) return;
    _remoteDescriptionSet = true;
    for (final candidate in List<RTCIceCandidate>.from(_pendingRemoteIce)) {
      await peer.addCandidate(candidate);
    }
    _pendingRemoteIce.clear();
    final answer = await peer.createAnswer();
    if (_disposed) return;
    await peer.setLocalDescription(answer);
    sendSignal(
      'answer',
      to: 'host',
      payload: <String, dynamic>{'sdp': answer.sdp, 'type': answer.type},
    );
  }

  @override
  Future<void> onAnswer(Map<String, dynamic> frame) async {
    final peer = _peer;
    if (peer == null) return;
    final payload = frame['payload'] as Map<String, dynamic>? ?? const {};
    await peer.setRemoteDescription(
      RTCSessionDescription(
        payload['sdp'] as String?,
        payload['type'] as String?,
      ),
    );
    _remoteDescriptionSet = true;
    for (final candidate in List<RTCIceCandidate>.from(_pendingRemoteIce)) {
      await peer.addCandidate(candidate);
    }
    _pendingRemoteIce.clear();
  }

  @override
  Future<void> onRemoteIce(Map<String, dynamic> frame) async {
    final payload = frame['payload'] as Map<String, dynamic>? ?? const {};
    final candidate = payload['candidate'] as String?;
    if (candidate == null) return;
    final rtcCandidate = RTCIceCandidate(
      candidate,
      payload['sdpMid'] as String?,
      payload['sdpMLineIndex'] as int?,
    );
    final peer = _peer;
    if (peer == null || !_remoteDescriptionSet) {
      _pendingRemoteIce.add(rtcCandidate);
      return;
    }
    await peer.addCandidate(rtcCandidate);
  }

  @override
  void onPeerJoined(Map<String, dynamic> frame) {}

  @override
  Future<void> send(WireMessage message) => sendOverChannel(message);

  @override
  void _fireDisconnected() {
    final open = _channelOpen;
    if (open != null && !open.isCompleted) {
      open.completeError(_connectFailureException());
    }
    super._fireDisconnected();
  }

  @override
  Future<void> close() {
    _remoteDescriptionSet = false;
    _pendingRemoteIce.clear();
    final open = _channelOpen;
    if (open != null && !open.isCompleted) {
      open.completeError(
        const TransportException('disposed', 'client closed'),
      );
    }
    return closeAll();
  }
}
