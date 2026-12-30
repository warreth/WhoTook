import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:bonsoir/bonsoir.dart';
import 'package:flutter/foundation.dart';

import '../core/models/models.dart';
import '../core/protocol/wire_message.dart';
import 'game_transport.dart';

/// Service type advertised over mDNS so a player on the same network can find
/// the host without reading an IP out of the QR payload.
const String kWhotookMdnsType = '_whotook._tcp';

/// Advertises a room over mDNS. Kept behind an interface because multicast is
/// unavailable in unit tests and on some networks, and a failed advertisement
/// must never abort the match.
abstract class MdnsAdvertiser {
  Future<void> advertise({required String roomId, required int port});

  Future<void> stop();
}

class BonsoirMdnsAdvertiser implements MdnsAdvertiser {
  BonsoirBroadcast? _broadcast;

  @override
  Future<void> advertise({required String roomId, required int port}) async {
    await stop();
    try {
      final broadcast = BonsoirBroadcast(
        service: BonsoirService(
          name: 'WhoTook-$roomId',
          type: kWhotookMdnsType,
          port: port,
          attributes: <String, String>{'room': roomId},
        ),
      );
      await broadcast.initialize();
      await broadcast.start();
      _broadcast = broadcast;
    } on Exception {
      _broadcast = null;
    }
  }

  @override
  Future<void> stop() async {
    final broadcast = _broadcast;
    _broadcast = null;
    if (broadcast == null) return;
    try {
      await broadcast.stop();
    } on Exception {
      // Shutting down a half started broadcast is not worth surfacing.
    }
  }
}

class NoopMdnsAdvertiser implements MdnsAdvertiser {
  @override
  Future<void> advertise({required String roomId, required int port}) async {}

  @override
  Future<void> stop() async {}
}

/// Discovers a room advertised over mDNS so guests can locate a host on LAN
/// even after a host migration changed the host's IP/port.
abstract class MdnsDiscoverer {
  const MdnsDiscoverer();

  Future<List<String>> discover({
    required String roomId,
    Duration timeout = const Duration(seconds: 3),
  });
}

class NoopMdnsDiscoverer extends MdnsDiscoverer {
  const NoopMdnsDiscoverer();

  @override
  Future<List<String>> discover({
    required String roomId,
    Duration timeout = const Duration(seconds: 3),
  }) async => const <String>[];
}

class BonsoirMdnsDiscoverer extends MdnsDiscoverer {
  const BonsoirMdnsDiscoverer();

  @override
  Future<List<String>> discover({
    required String roomId,
    Duration timeout = const Duration(seconds: 3),
  }) async {
    final endpoints = <String>[];
    final completer = Completer<List<String>>();
    BonsoirDiscovery? discovery;
    StreamSubscription<BonsoirDiscoveryEvent>? sub;
    Timer? timer;
    Timer? settleTimer;

    bool matches(BonsoirService service) =>
        service.name == 'WhoTook-$roomId' ||
        service.name.startsWith('WhoTook-$roomId ') ||
        service.attributes['room'] == roomId;

    void finish() {
      settleTimer?.cancel();
      if (!completer.isCompleted) {
        completer.complete(List<String>.unmodifiable(endpoints));
      }
    }

    try {
      discovery = BonsoirDiscovery(type: kWhotookMdnsType);
      await discovery.initialize();
      timer = Timer(timeout, finish);
      sub = discovery.eventStream?.listen((event) {
        switch (event) {
          case BonsoirDiscoveryServiceFoundEvent(:final service):
            if (matches(service)) {
              discovery?.serviceResolver.resolveService(service);
            }
          case BonsoirDiscoveryServiceResolvedEvent(:final service):
          case BonsoirDiscoveryServiceUpdatedEvent(:final service):
            if (!matches(service) || service.port <= 0) break;
            for (final rawHost in service.hostAddresses) {
              final host = rawHost.trim();
              if (host.isEmpty || host.contains(':') || host == '127.0.0.1' || host.startsWith('169.254.')) {
                continue;
              }
              final candidate = '$host:${service.port}';
              if (!endpoints.contains(candidate)) {
                endpoints.add(candidate);
              }
            }
            if (endpoints.isNotEmpty) {
              settleTimer ??= Timer(const Duration(milliseconds: 350), finish);
            }
          default:
            break;
        }
      });
      await discovery.start();
      return await completer.future;
    } on Object {
      return List<String>.unmodifiable(endpoints);
    } finally {
      timer?.cancel();
      settleTimer?.cancel();
      await sub?.cancel();
      try {
        await discovery?.stop();
      } on Object {
        // Ignore mDNS teardown errors on exit.
      }
    }
  }
}

/// Serves the match over a plain WebSocket on the local network. This is the
/// zero server path: the host phone is the server.
class LocalWsHostTransport implements HostTransport {
  LocalWsHostTransport({
    required this.roomId,
    required this.secret,
    MdnsAdvertiser? advertiser,
    int port = 0,
  }) : _advertiser = advertiser ?? NoopMdnsAdvertiser(),
       _requestedPort = port;

  static const String path = '/ws';

  final String roomId;
  final String secret;
  final MdnsAdvertiser _advertiser;
  final int _requestedPort;

  final StreamController<String> _connected =
      StreamController<String>.broadcast();
  final StreamController<String> _disconnected =
      StreamController<String>.broadcast();
  final StreamController<HostIncomingMessage> _messages =
      StreamController<HostIncomingMessage>.broadcast();
  final Map<String, WebSocket> _sockets = <String, WebSocket>{};
  final Map<String, StreamSubscription<dynamic>> _socketSubs =
      <String, StreamSubscription<dynamic>>{};
  final List<StreamSubscription<dynamic>> _subscriptions =
      <StreamSubscription<dynamic>>[];

  HttpServer? _server;
  List<String> _addresses = const <String>[];
  int _nextPeer = 0;
  bool _closed = false;

  int get port => _server?.port ?? 0;

  List<String> get lanAddresses => _addresses;

  @override
  Stream<String> get clientConnected => _connected.stream;

  @override
  Stream<String> get clientDisconnected => _disconnected.stream;

  @override
  Stream<HostIncomingMessage> get messages => _messages.stream;

  @override
  String? get localLanEndpoint {
    if (_server == null || _addresses.isEmpty) return null;
    return '${_addresses.first}:$port';
  }

  @override
  Set<String> get clientIds => _sockets.keys.toSet();

  @override
  bool isRelayed(String clientId) => false;

  /// Every non loopback IPv4 address the host currently has, so a phone with
  /// both Wi-Fi and a hotspot offers both to the QR payload, ordered with real
  /// Wi-Fi / hotspot interfaces first and tunnel/cellular interfaces excluded.
  Future<List<String>> refreshLanAddresses() async {
    final interfaces = await NetworkInterface.list(
      type: InternetAddressType.IPv4,
      includeLoopback: false,
    );
    final entries = <({String interfaceName, String address})>[
      for (final interface in interfaces)
        for (final address in interface.addresses)
          if (!address.isLoopback)
            (interfaceName: interface.name, address: address.address),
    ];
    _addresses = List<String>.unmodifiable(prioritizeLanAddresses(entries));
    return _addresses;
  }

  @override
  Future<void> start() async {
    if (_server != null) return;
    final server = await HttpServer.bind(
      InternetAddress.anyIPv4,
      _requestedPort,
    );
    server.autoCompress = false;
    _server = server;
    _subscriptions.add(server.listen(_handleRequest, onError: (Object _) {}));
    await refreshLanAddresses();
    await _advertiser.advertise(roomId: roomId, port: server.port);
  }

  static const int maxClients = 16;
  static const int maxFrameBytes = 256 * 1024;

  Future<void> _handleRequest(HttpRequest request) async {
    final token = request.uri.queryParameters['token'];
    final authorized =
        request.uri.path == path &&
        token != null &&
        secureCompare(token, secret) &&
        WebSocketTransformer.isUpgradeRequest(request);

    if (!authorized) {
      request.response.statusCode = token == null ? 401 : 404;
      await request.response.close();
      return;
    }

    if (_sockets.length >= maxClients) {
      request.response.statusCode = 409;
      await request.response.close();
      return;
    }

    final socket = await WebSocketTransformer.upgrade(request);
    socket.pingInterval = const Duration(seconds: 5);
    final peerId = 'c_lan${_nextPeer++}';
    _sockets[peerId] = socket;

    _socketSubs[peerId] = socket.listen(
      (data) {
        final byteLength = data is String
            ? utf8.encode(data).length
            : (data is List<int> ? data.length : 0);
        if (byteLength > maxFrameBytes) {
          socket.close(4400, 'message too large');
          return;
        }
        final String raw;
        try {
          raw = data is String ? data : _decodeBytes(data);
          final message = WireMessage.decode(raw);
          if (!_messages.isClosed) {
            _messages.add(
              HostIncomingMessage(clientId: peerId, message: message),
            );
          }
        } on Object {
          socket.close(4400, 'bad frame');
        }
      },
      onDone: () => _dropPeer(peerId),
      onError: (Object _) => _dropPeer(peerId),
      cancelOnError: true,
    );
    if (!_connected.isClosed) _connected.add(peerId);
  }

  void _dropPeer(String peerId) {
    final sub = _socketSubs.remove(peerId);
    if (sub != null) {
      unawaited(sub.cancel());
    }
    if (_sockets.remove(peerId) == null) return;
    if (!_disconnected.isClosed) _disconnected.add(peerId);
  }

  @override
  Future<void> sendToClient(String clientId, WireMessage message) async {
    final socket = _sockets[clientId];
    if (socket == null) {
      throw TransportException('unknown_client', 'no socket for $clientId');
    }
    try {
      socket.add(message.encode());
    } on Object catch (error) {
      _dropPeer(clientId);
      throw TransportException('send_failed', error.toString());
    }
  }

  @override
  Future<void> broadcast(WireMessage message) async {
    final frame = message.encode();
    for (final entry in _sockets.entries.toList()) {
      try {
        entry.value.add(frame);
      } on Object {
        // Drop dead sockets so healthy peers still receive frames cleanly.
        _dropPeer(entry.key);
      }
    }
  }

  @override
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    _subscriptions.clear();
    final socketSubs = _socketSubs.values.toList(growable: false);
    _socketSubs.clear();
    for (final sub in socketSubs) {
      await sub.cancel();
    }
    final sockets = _sockets.values.toList(growable: false);
    _sockets.clear();
    for (final socket in sockets) {
      try {
        await socket
            .close(1001, 'host closed')
            .timeout(const Duration(milliseconds: 500));
      } on Object {
        // Ignore timeouts or already-closed peer sockets during shutdown.
      }
    }
    await _advertiser.stop();
    await _server?.close(force: true);
    _server = null;
    await _connected.close();
    await _disconnected.close();
    await _messages.close();
  }
}

/// Dialled by a player. [endpoint] is the `host:port` pair from the QR payload.
class LocalWsClientTransport implements ClientTransport {
  LocalWsClientTransport({
    required this.endpoint,
    required this.secret,
    this.connectTimeout = const Duration(milliseconds: 1500),
  });

  final String endpoint;
  final String secret;
  final Duration connectTimeout;

  final StreamController<WireMessage> _messages =
      StreamController<WireMessage>.broadcast();
  final StreamController<void> _disconnected =
      StreamController<void>.broadcast();

  WebSocket? _socket;
  StreamSubscription<dynamic>? _subscription;
  bool _closed = false;

  @override
  ConnectionMode get mode => ConnectionMode.localLan;

  @override
  bool get usesRelay => false;

  @override
  TurnLimitNotice? get turnLimitNotice => null;

  @override
  Stream<WireMessage> get messages => _messages.stream;

  @override
  Stream<void> get disconnected => _disconnected.stream;

  @override
  Future<void> connect() async {
    final uri = Uri.parse(
      'ws://$endpoint${LocalWsHostTransport.path}?token=$secret',
    );
    final socket = await WebSocket.connect(uri.toString()).timeout(
      connectTimeout,
      onTimeout: () => throw const TransportException(
        'connect_timeout',
        'LAN host unreachable',
      ),
    );
    if (_closed) {
      await socket.close(1000, 'bye').catchError((Object _) {});
      return;
    }
    socket.pingInterval = const Duration(seconds: 5);
    _socket = socket;
    _subscription = socket.listen(
      (data) {
        try {
          final raw = data is String ? data : _decodeBytes(data);
          final message = WireMessage.decode(raw);
          if (!_messages.isClosed) _messages.add(message);
        } on Object {
          // A malformed frame ends the round, not the app.
        }
      },
      onDone: _fireDisconnected,
      onError: (Object _) => _fireDisconnected(),
      cancelOnError: true,
    );
  }

  void _fireDisconnected() {
    if (!_disconnected.isClosed) _disconnected.add(null);
  }

  @override
  Future<void> send(WireMessage message) async {
    final socket = _socket;
    if (socket == null) {
      throw const TransportException('not_connected', 'call connect first');
    }
    try {
      socket.add(message.encode());
    } on Object catch (error) {
      _fireDisconnected();
      throw TransportException('send_failed', error.toString());
    }
  }

  @override
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    await _subscription?.cancel();
    _subscription = null;
    await _socket?.close(1000, 'bye').catchError((Object _) {});
    _socket = null;
    await _messages.close();
    await _disconnected.close();
  }
}

String _decodeBytes(Object data) {
  if (data is String) return data;
  if (data is List<int>) return utf8.decode(data);
  throw const FormatException('unexpected websocket frame type');
}

const List<String> _tunnelOrCellularPrefixes = <String>[
  'pdp_ip',
  'rmnet',
  'ccmni',
  'utun',
  'tun',
  'tap',
  'wg',
  'ipsec',
  'lo',
  'awdl',
  'llw',
];

bool _isTunnelOrCellular(String interfaceName) {
  final lower = interfaceName.trim().toLowerCase();
  return _tunnelOrCellularPrefixes.any(lower.startsWith);
}

int _lanInterfaceRank(String interfaceName, String address) {
  final lower = interfaceName.trim().toLowerCase();
  if (lower == 'en0' ||
      lower.startsWith('wlan') ||
      lower.contains('wi-fi') ||
      lower.contains('wifi')) {
    return 0;
  }
  if (lower.startsWith('bridge') ||
      lower.startsWith('ap') ||
      lower.startsWith('swlan')) {
    return 1;
  }
  if (_isPrivateRfc1918(address)) return 2;
  return 3;
}

bool _isPrivateRfc1918(String address) {
  if (address.startsWith('192.168.') || address.startsWith('10.')) return true;
  if (address.startsWith('172.')) {
    final parts = address.split('.');
    if (parts.length == 4) {
      final second = int.tryParse(parts[1]);
      if (second != null && second >= 16 && second <= 31) return true;
    }
  }
  return false;
}

/// Orders host LAN IPv4 addresses with Wi-Fi and hotspot interfaces first,
/// skipping loopback, link-local, and cellular/VPN tunnels when a local
/// interface exists.
@visibleForTesting
List<String> prioritizeLanAddresses(
  List<({String interfaceName, String address})> entries,
) {
  final usable = entries.where((entry) {
    final addr = entry.address.trim();
    if (addr.isEmpty ||
        addr.startsWith('127.') ||
        addr.startsWith('169.254.')) {
      return false;
    }
    return true;
  }).toList();
  final nonTunnel = usable
      .where((entry) => !_isTunnelOrCellular(entry.interfaceName))
      .toList();
  final pool = nonTunnel.isNotEmpty ? nonTunnel : usable;
  final indexed = pool.asMap().entries.toList()
    ..sort((a, b) {
      final rankCmp = _lanInterfaceRank(
        a.value.interfaceName,
        a.value.address,
      ).compareTo(_lanInterfaceRank(b.value.interfaceName, b.value.address));
      if (rankCmp != 0) return rankCmp;
      return a.key.compareTo(b.key);
    });
  final result = <String>[];
  final seen = <String>{};
  for (final item in indexed) {
    final addr = item.value.address.trim();
    if (seen.add(addr)) result.add(addr);
  }
  return result;
}
