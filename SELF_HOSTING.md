# Self-hosting WhoTook

WhoTook plays over a direct local socket when every phone is on the same
Wi-Fi or hotspot, and over WebRTC when that is not possible. The public
repository ships the app only. The hosted signaling and relay deployment lives
in a separate private repository and is not required to play locally.

This document describes the public protocol so you can run your own signaling
server and TURN relay.

## 1. Local play (no server)

The host opens a WebSocket on the LAN and puts its address in the invite QR
code. Players connect directly to that socket. Nothing leaves the network and
no account, telemetry or relay is involved. This path is always free, in every
build.

## 2. Online play: signaling protocol

The app connects to a WebSocket endpoint:

```
wss://your-signal.example/room/<roomId>?role=host|client&token=<roomSecret>
```

`roomId` is 4-32 characters from `[A-Za-z0-9_-]`. The first host connection
registers `<roomSecret>` in that room; every later connection (host or client)
must present the same secret. Hosts and clients exchange these JSON frames:

| Frame | Direction | Meaning |
| --- | --- | --- |
| `{"type":"welcome","peerId":"host","role":"host"}` | server → client | Connection accepted. |
| `{"type":"peer_joined","peerId":"c_ab12cd34","role":"client"}` | server → host | A player joined; the host creates an offer for that peer. |
| `{"type":"offer","from":"host","to":"c_ab12cd34","payload":{"sdp":"...","type":"offer"}}` | host → server → client | WebRTC offer. |
| `{"type":"answer","from":"c_ab12cd34","to":"host","payload":{"sdp":"...","type":"answer"}}` | client → server → host | WebRTC answer. |
| `{"type":"ice","from":"...","to":"...","payload":{"candidate":"...","sdpMid":"0","sdpMLineIndex":0}}` | either | ICE candidate. |
| `{"type":"peer_left","peerId":"c_ab12cd34"}` | server → host | A player disconnected. |
| `{"type":"room_closed","reason":"..."}` | server → clients | The host closed the room. |

The server only relays `offer`, `answer` and `ice`; it must not inspect the
photo or game payloads. A reference implementation limits messages to 64 KB,
rooms to 12 players, and closes idle rooms after two hours.

After the data channel opens, the app sends its own envelope inside it:

```json
{"type": "round_show", "seq": 12, "payload": {"roundNumber": 3}}
```

Messages are host-authoritative. Clients send intents (`submit_guess`,
`caption_submit`, `sound_effect`, ...) and the host broadcasts the resulting
state. The complete list of application message names is in
`app/lib/core/protocol/wire_message.dart`.

## 3. Online play: your own TURN relay

A strict mobile carrier NAT (for example 5G without IPv6) can block direct
WebRTC. A TURN server relays the encrypted media and data channel. WhoTook does
not bundle relay credentials; use a standard `coturn` deployment:

```conf
# /etc/turnserver.conf
listening-port=3478
tls-listening-port=5349
fingerprint
lt-cred-mech
user=whotook:REPLACE_WITH_A_LONG_PASSWORD
realm=turn.example.com
cert=/etc/letsencrypt/live/turn.example.com/fullchain.pem
pkey=/etc/letsencrypt/live/turn.example.com/privkey.pem
no-multicast-peers
no-cli
```

Open UDP/TCP 3478 and TCP 5349, and the relay port range you configure
(`min-port`/`max-port`). Then open **Settings → Online relay → Self-hosted
relay** in WhoTook:

- **TURN URI**: one URL, for example
  `turn:turn.example.com:3478?transport=udp`. Use
  `turns:turn.example.com:5349?transport=tcp` instead when your relay has a
  trusted TLS certificate; the form accepts one URI.
- **Username** and **Password**: the static `user=` entry from your `coturn`
  configuration. The official relay uses short-lived HMAC credentials
  instead; a self-hosted static user does not need to generate them.

When a custom TURN URI is configured, the app uses it directly with public
STUN and does not call `/ice-config` or the official relay. Every phone that
joins the room must enter the same custom TURN URI and credentials; relay
settings are not propagated with the room.

If you run a signaling server without a custom TURN entry, it may receive
`POST /ice-config` with `{roomId, token}`; answer `200` with
`{"turnAllowed":false,"iceServers":[{"urls":"stun:stun.cloudflare.com:3478"}]}`
or `401` for a bad room token. Without a custom TURN URI, the app calls this
endpoint for STUN.

## 4. Hosted relay fair-use limits

Every build the project distributes is completely free with no in-app purchases,
subscriptions, or paywalls. All six game modes, the live soundboard, and all
shared room themes are unlocked for every player.

Local Wi-Fi and hotspot matches have no server dependency and no limits. When
direct WebRTC is blocked by a strict mobile network, the hosted signaling
server's `POST /ice-config` endpoint issues free short-lived TURN credentials
under fair-use limits (3 relayed games per IP per UTC day, IPv6 normalized to
`/64`, plus global daily/monthly room and egress caps so the shared relay stays
within its free monthly allowance). Reconnects and ICE restarts in the same room
reuse the existing daily slot.

If you need unlimited online relay capacity, configure your own `coturn` relay
in **Settings → Advanced settings → Online relay → Self-hosted relay**.
