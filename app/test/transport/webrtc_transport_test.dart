import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:whotook/core/models/models.dart';
import 'package:whotook/core/qr/invite_codec.dart';
import 'package:whotook/transport/game_transport.dart';
import 'package:whotook/transport/webrtc_transport.dart';

const InvitePayload _invite = InvitePayload(
  roomId: 'room1234',
  hostId: 'host',
  secret: 'secret-AbCdEf0123456789',
  signalingUrl: 'wss://signal.whotook.party',
);

void main() {
  group('SignalingIceClient url schemes', () {
    test('posts to https when the custom url is wss', () async {
      Uri? requested;
      final client = SignalingIceClient(
        signalingUrl: 'wss://signal.whotook.party',
        httpClient: MockClient((request) async {
          requested = request.url;
          return http.Response('{"turnAllowed":false,"iceServers":[]}', 200);
        }),
      );

      await client.fetch(roomId: 'room1234', token: 'secret');

      expect(requested.toString(), 'https://signal.whotook.party/ice-config');
    });

    test('posts to http when the custom url is ws', () async {
      Uri? requested;
      final client = SignalingIceClient(
        signalingUrl: 'ws://192.168.1.5:8787',
        httpClient: MockClient((request) async {
          requested = request.url;
          return http.Response('{"turnAllowed":false,"iceServers":[]}', 200);
        }),
      );

      await client.fetch(roomId: 'room1234', token: 'secret');

      expect(requested.toString(), 'http://192.168.1.5:8787/ice-config');
    });

    test('posts the role when given', () async {
      String? body;
      final client = SignalingIceClient(
        signalingUrl: 'https://signal.whotook.party',
        httpClient: MockClient((request) async {
          body = request.body;
          return http.Response('{"turnAllowed":false,"iceServers":[]}', 200);
        }),
      );

      await client.fetch(roomId: 'room1234', token: 'secret', role: 'host');

      expect(jsonDecode(body!), containsPair('role', 'host'));
    });
  });

  group('SignalingIceClient room errors', () {
    SignalingIceClient clientReturning(int status, String body) =>
        SignalingIceClient(
          signalingUrl: 'https://signal.whotook.party',
          httpClient: MockClient(
            (request) async => http.Response(body, status),
          ),
        );

    test('maps NO_ROOM to room_not_ready', () async {
      final client = clientReturning(401, '{"error":"NO_ROOM"}');

      await expectLater(
        client.fetch(roomId: 'room1234', token: 'secret'),
        throwsA(
          isA<TransportException>().having(
            (error) => error.code,
            'code',
            'room_not_ready',
          ),
        ),
      );
    });

    test('maps a bad token to unauthorized', () async {
      final client = clientReturning(401, '{"error":"BAD_TOKEN"}');

      await expectLater(
        client.fetch(roomId: 'room1234', token: 'secret'),
        throwsA(
          isA<TransportException>().having(
            (error) => error.code,
            'code',
            'unauthorized',
          ),
        ),
      );
    });
  });

  group('Free relay ICE parsing', () {
    test('parses TURN credentials, expiry, and remaining daily quota', () async {
      final expiry = DateTime.utc(2026, 11, 16, 13);
      final client = SignalingIceClient(
        signalingUrl: 'https://signal.example',
        httpClient: MockClient(
          (_) async => http.Response(
            jsonEncode(<String, dynamic>{
              'turnAllowed': true,
              'dailyLimit': 3,
              'usedToday': 1,
              'remainingToday': 2,
              'expiresAtUtc': expiry.toIso8601String(),
              'iceServers': <Map<String, dynamic>>[
                <String, dynamic>{'urls': 'stun:stun.cloudflare.com:3478'},
                <String, dynamic>{
                  'urls': 'turn:turn.example:3478',
                  'username': '1700000000:wt_abc',
                  'credential': 'hmac',
                },
              ],
            }),
            200,
          ),
        ),
      );

      final config = await client.fetch(
        roomId: 'room1234',
        token: 'secret',
        settings: const AppSettings(),
      );

      expect(config.turnAllowed, isTrue);
      expect(config.dailyLimit, 3);
      expect(config.usedToday, 1);
      expect(config.remainingToday, 2);
      expect(config.expiresAtUtc, expiry);
      expect(config.iceServers, hasLength(2));
      expect(config.iceServers.last.username, '1700000000:wt_abc');
    });

    test('parses global monthly limit denial with retryAtUtc', () async {
      final retryAt = DateTime.utc(2026, 12, 1);
      final client = SignalingIceClient(
        signalingUrl: 'https://signal.example',
        httpClient: MockClient(
          (_) async => http.Response(
            jsonEncode(<String, dynamic>{
              'turnAllowed': false,
              'reason': 'GLOBAL_TURN_LIMIT_REACHED',
              'retryAtUtc': retryAt.toIso8601String(),
              'iceServers': <Map<String, dynamic>>[
                <String, dynamic>{'urls': 'stun:stun.cloudflare.com:3478'},
              ],
            }),
            200,
          ),
        ),
      );

      final config = await client.fetch(roomId: 'room1234', token: 'secret');
      expect(config.turnAllowed, isFalse);
      expect(config.reason, 'GLOBAL_TURN_LIMIT_REACHED');
      expect(config.retryAtUtc, retryAt);
      expect(config.iceServers, hasLength(1));
    });

    test('parses legacy expiresAt and remainingMatchesToday fields', () async {
      final expiry = DateTime.utc(2026, 11, 16, 14);
      final client = SignalingIceClient(
        signalingUrl: 'https://signal.example',
        httpClient: MockClient(
          (_) async => http.Response(
            jsonEncode(<String, dynamic>{
              'turnAllowed': true,
              'remainingMatchesToday': 2,
              'expiresAt': expiry.toIso8601String(),
              'iceServers': <Map<String, dynamic>>[
                <String, dynamic>{
                  'urls': 'turn:turn.example:3478',
                  'username': 'u',
                  'credential': 'c',
                },
              ],
            }),
            200,
          ),
        ),
      );

      final config = await client.fetch(roomId: 'room1234', token: 'secret');
      expect(config.remainingToday, 2);
      expect(config.expiresAtUtc, expiry);
    });
  });

  test('client ICE timeout covers the host relay setup window', () {
    final transport = WebRtcClientTransport(
      invite: _invite,
      iceClient: SignalingIceClient(
        signalingUrl: 'https://signal.whotook.party',
      ),
    );
    expect(
      transport.iceTimeout,
      greaterThanOrEqualTo(const Duration(seconds: 20)),
    );
  });

  test('a denied or unavailable relay timeout maps to the relay prompt', () {
    final transport = WebRtcClientTransport(
      invite: _invite,
      iceClient: SignalingIceClient(
        signalingUrl: 'https://signal.whotook.party',
      ),
    );
    final denied = transport.relayRequiredForTimeout(
      const IceConfig(
        turnAllowed: false,
        reason: 'TURN_UNAVAILABLE',
        iceServers: <IceServerConfig>[],
      ),
    );
    expect(denied, isNotNull);
    expect(denied!.relayErrorCode, 'TURN_UNAVAILABLE');

    final granted = transport.relayRequiredForTimeout(
      const IceConfig(turnAllowed: true, iceServers: <IceServerConfig>[]),
    );
    expect(granted, isNull);
  });

  group('WebRtcHostTransport signaling frames', () {
    late WebRtcHostTransport transport;

    setUp(() {
      transport = WebRtcHostTransport(
        invite: _invite,
        iceClient: SignalingIceClient(
          signalingUrl: 'https://signal.whotook.party',
        ),
      );
    });

    tearDown(() async {
      await transport.close();
    });

    test('ignores signaling after close', () async {
      await transport.close();
      await transport.handleSignalingFrame(<String, dynamic>{
        'type': 'peer_joined',
        'peerId': 'late-peer',
      });
    });

    test('close is idempotent', () async {
      await transport.close();
      await transport.close();
    });

    test('ignores answers and ice for a peer it does not know', () async {
      await transport.handleSignalingFrame(<String, dynamic>{
        'type': 'answer',
        'from': 'ghost',
        'payload': <String, dynamic>{'sdp': 'v=0', 'type': 'answer'},
      });
      await transport.handleSignalingFrame(<String, dynamic>{
        'type': 'ice',
        'from': 'ghost',
        'payload': <String, dynamic>{
          'candidate': 'candidate:1',
          'sdpMid': '0',
          'sdpMLineIndex': 0,
        },
      });
    });

    test('tolerates frames with missing fields', () async {
      await transport.handleSignalingFrame(<String, dynamic>{
        'type': 'peer_joined',
      });
      await transport.handleSignalingFrame(<String, dynamic>{
        'type': 'answer',
        'payload': <String, dynamic>{},
      });
      await transport.handleSignalingFrame(<String, dynamic>{
        'type': 'ice',
        'from': 'ghost',
        'payload': <String, dynamic>{},
      });
      await transport.handleSignalingFrame(<String, dynamic>{'type': 'left'});
    });

    test('peer_left reports the disconnected peer id', () async {
      final gone = <String>[];
      final subscription = transport.clientDisconnected.listen(gone.add);
      addTearDown(subscription.cancel);

      await transport.handleSignalingFrame(<String, dynamic>{
        'type': 'peer_left',
        'peerId': 'c_loop0',
      });
      await Future<void>.delayed(Duration.zero);

      expect(gone, contains('c_loop0'));
    });

    test('fetches ICE on demand and reuses it', () async {
      var fetches = 0;
      final lazy = WebRtcHostTransport(
        invite: _invite,
        iceClient: SignalingIceClient(
          signalingUrl: 'https://signal.whotook.party',
          httpClient: MockClient((request) async {
            fetches += 1;
            return http.Response(
              '{"turnAllowed":false,"iceServers":[{"urls":"stun:stun.cloudflare.com:3478"}]}',
              200,
            );
          }),
        ),
      );
      addTearDown(lazy.close);

      expect(fetches, 0);
      final first = await lazy.fetchIceForTest();
      expect(first.iceServers, isNotEmpty);
      expect(fetches, 1);

      final second = await lazy.fetchIceForTest();
      expect(identical(first, second), isTrue);
      expect(fetches, 1);
    });

    test('re-fetches ICE when near expiry and does not cache error fallback', () async {
      var fetches = 0;
      final soon = DateTime.now().toUtc().add(const Duration(minutes: 2));
      final later = DateTime.now().toUtc().add(const Duration(minutes: 40));
      final transport = WebRtcHostTransport(
        invite: _invite,
        iceClient: SignalingIceClient(
          signalingUrl: 'https://signal.whotook.party',
          httpClient: MockClient((_) async {
            fetches += 1;
            if (fetches == 1) {
              return http.Response('error', 500);
            }
            final expiry = fetches == 2 ? soon : later;
            return http.Response(
              jsonEncode(<String, dynamic>{
                'turnAllowed': true,
                'dailyLimit': 3,
                'usedToday': 1,
                'remainingToday': 2,
                'expiresAtUtc': expiry.toIso8601String(),
                'iceServers': <Map<String, dynamic>>[
                  <String, dynamic>{'urls': 'stun:stun.cloudflare.com:3478'},
                  <String, dynamic>{
                    'urls': 'turn:turn.example:3478',
                    'username': 'u',
                    'credential': 'c',
                  },
                ],
              }),
              200,
            );
          }),
        ),
      );
      addTearDown(transport.close);

      final firstFallback = await transport.fetchIceForTest();
      expect(firstFallback.turnAllowed, isFalse);
      final second = await transport.fetchIceForTest();
      expect(second.turnAllowed, isTrue);
      expect(fetches, 2);

      // Soon-expiring credentials (2m left < 10m buffer) trigger a refresh.
      final third = await transport.fetchIceForTest();
      expect(fetches, 3);
      expect(third.expiresAtUtc, later);
    });
  });

  group('WebRtcHostTransport signaling reconnect', () {
    test('opens a new socket after the signaling connection drops', () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      final sockets = <WebSocket>[];
      var connections = 0;

      server.listen((request) async {
        if (!WebSocketTransformer.isUpgradeRequest(request)) {
          request.response.statusCode = 404;
          await request.response.close();
          return;
        }
        final socket = await WebSocketTransformer.upgrade(request);
        sockets.add(socket);
        connections += 1;
        socket.add(
          jsonEncode(<String, dynamic>{
            'type': 'welcome',
            'peerId': 'host',
            'role': 'host',
          }),
        );
        if (connections == 1) {
          await Future<void>.delayed(const Duration(milliseconds: 100));
          await socket.close();
        }
      });

      final transport = WebRtcHostTransport(
        invite: InvitePayload(
          roomId: 'room1234',
          hostId: 'host',
          secret: 'secret-AbCdEf0123456789',
          signalingUrl: 'ws://127.0.0.1:${server.port}',
        ),
        iceClient: SignalingIceClient(
          signalingUrl: 'https://signal.whotook.party',
        ),
      );
      addTearDown(() async {
        await transport.close();
        for (final socket in sockets) {
          await socket.close();
        }
      });

      await transport.start();
      final deadline = DateTime.now().add(const Duration(seconds: 4));
      while (connections < 2 && DateTime.now().isBefore(deadline)) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }

      expect(connections, greaterThanOrEqualTo(2));
    });
  });

  group('WebRTC data channel backpressure', () {
    test('waits until buffered amount drops below the high-water mark', () async {
      var buffered = kWebRtcHighWaterBytes + 4096;
      var waits = 0;
      await waitForDataChannelDrain(
        readBufferedAmount: () => buffered,
        isChannelOpen: () => true,
        wait: (_) async {
          waits += 1;
          if (waits >= 2) buffered = kWebRtcLowWaterBytes;
        },
      );
      expect(waits, 2);
    });

    test('stops waiting immediately if the channel closes mid-transfer', () async {
      var waits = 0;
      var open = true;
      await waitForDataChannelDrain(
        readBufferedAmount: () => kWebRtcHighWaterBytes + 1024,
        isChannelOpen: () => open,
        wait: (_) async {
          waits += 1;
          open = false;
        },
      );
      expect(waits, 1);
    });
  });
}
