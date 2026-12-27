# WhoTook

A free, open-source, private party game made in Europe for your camera roll. One phone starts a room, everyone joins with a
QR code, and the table guesses photos, zooms out on clues, makes memes from each
other's camera rolls, and sabotages photos. Choose an avatar, play in English or
Nederlands, and rejoin your last room after a restart.

[![CI](https://github.com/warreth/WhoTook/actions/workflows/ci.yml/badge.svg)](https://github.com/warreth/WhoTook/actions/workflows/ci.yml)
[![Release](https://github.com/warreth/WhoTook/actions/workflows/release.yml/badge.svg)](https://github.com/warreth/WhoTook/actions/workflows/release.yml)

| Round | Lobby | Make It Meme vault | Podium |
| --- | --- | --- | --- |
| <img src="docs/screenshots/round.webp" width="190" alt="A Classic round with a party dog photo and a round clock"> | <img src="docs/screenshots/lobby.webp" width="190" alt="Lobby with a QR code and the chosen setup"> | <img src="docs/screenshots/prepare.webp" width="190" alt="Make It Meme photo check with player photos"> | <img src="docs/screenshots/podium.webp" width="190" alt="Podium with the winning meme and match awards"> |

## Game modes

- **Classic:** guess who took the photo.
- **Zoom-Out:** a tiny detail zooms out over 15 seconds. Guess early for up to 1000 points; a wrong guess locks you out for the round.
- **Make It Meme:** everyone brings six to twelve photos, you get one from someone else, build a template with live text on the photo, then vote up, meh or down.
- **Foto-Sabotage:** draw and place stickers on a friend's photo, then vote for the best sabotage.
- **Mixed Party:** customize and shuffle your favorite modes into one match.

| Pick a mode | Make It Meme | Vote |
| --- | --- | --- |
| <img src="docs/screenshots/modes.webp" width="190" alt="Setup screen with four game modes plus Mixed Party"> | <img src="docs/screenshots/meme-editor.webp" width="190" alt="Make It Meme editor with live text on a friend's photo"> | <img src="docs/screenshots/meme-vote.webp" width="190" alt="Anonymous meme voting screen"> |

## Download

- **Android:** [WhoTook.apk](https://github.com/warreth/WhoTook/releases/latest/download/WhoTook.apk) is the universal build, Android 7.0 and newer. Most phones can use the smaller `WhoTook-<version>-arm64-v8a.apk` from the release page.
- **Automatic updates:** [Add to Obtainium](https://apps.obtainium.imranr.dev/redirect?r=obtainium%3A%2F%2Fadd%2Fhttps%3A%2F%2Fgithub.com%2Fwarreth%2FWhoTook), or paste the repository URL in Obtainium.
- **iPhone:** join the public TestFlight beta at [testflight.apple.com/join/J2VmHSS1](https://testflight.apple.com/join/J2VmHSS1). You can also sideload `WhoTook-<version>-unsigned.ipa` (or the stable `WhoTook-unsigned.ipa`) with SideStore or AltStore, or build from source. The App Store release is coming.
  Add the source in the app: `https://whotook.party/altstore.json`.
- **Website:** [whotook.party](https://whotook.party).
- **Support:** [hello@whotook.party](mailto:hello@whotook.party) or [whotook.party/support](https://whotook.party/support).

## How it plays

1. **Set the table.** Pick a game mode, the rounds and the pace. Open the room and show the QR code.
2. **Join and fill the vault.** Everyone joins from their own phone, picks a name and avatar, then approves their photos (six to twelve, depending on the mode and rounds). A selfie, a gallery photo or an icon all work as an avatar.
3. **Guess, zoom out, meme or sabotage.** Classic asks who took it. Zoom-Out starts on one detail and zooms out. Make It Meme gives you a friend's photo, seven templates and five swaps every round. Foto-Sabotage hands you markers and stickers. If a connection drops, the phone reconnects to the same room and picks up the round.
4. **Crown a winner.** The podium shows the top memes and sabotages, hands out awards and saves the best creations. Play five more rounds, head back to the lobby to change the game or add players, or skip a stuck round from the host menu.

Two to twelve players. Completely free, open source (AGPLv3), private, and made in Europe. No accounts, no ads, no analytics.

## Privacy

Photos are resized and stripped of EXIF on the phone that owns them, shared only
with the players in the match, and held in memory. On the same Wi-Fi or hotspot,
the host phone runs the game and nothing leaves the network. That local
connection is not encrypted, so use a network you trust. Online play uses an
encrypted WebRTC connection and a small Cloudflare Worker for signaling.

Read the [privacy notes](https://whotook.party/privacy) or the
[technical notes](https://whotook.party/technical).

## Build it

```bash
cd app
flutter pub get
flutter run
```

WhoTook is completely free and open source — every game mode, the live
soundboard, and all shared room themes are unlocked for everyone with no
in-app purchases or subscriptions. Local Wi-Fi/hotspot play is unlimited and
needs no server — even offline on a plane or holiday (one phone turns on its
personal hotspot with no mobile data needed). For online play across strict
networks, the hosted public relay is free under fair-use limits (3 relayed
games per IP per UTC day, plus global monthly capacity caps). To run online
play against your own signaling server and `coturn` relay with no limits, read
[SELF_HOSTING.md](SELF_HOSTING.md).

The code is [AGPLv3](LICENSE). The **WhoTook** name and the viewfinder logo are
trademarks: forks are welcome, but a distributed fork needs its own name and
icon. See [TRADEMARK.md](TRADEMARK.md). Issues and pull requests are welcome at
[github.com/warreth/WhoTook](https://github.com/warreth/WhoTook).

If you enjoy WhoTook and want to help keep the free public relay running, you can
[support WhoTook on GitHub Sponsors](https://github.com/sponsors/warreth) (100% optional).
