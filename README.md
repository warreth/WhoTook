# WhoTook

A free, open-source party photo game made in Europe for your camera roll. One phone opens a room, everyone scans the QR code, and the table guesses who took each photo, zooms out on clues, turns friends' photos into memes, or sabotages them with drawings and stickers. Play in English or Nederlands, and rejoin your last room after a restart.

[![CI](https://github.com/warreth/WhoTook/actions/workflows/ci.yml/badge.svg)](https://github.com/warreth/WhoTook/actions/workflows/ci.yml)
[![Release](https://github.com/warreth/WhoTook/actions/workflows/release.yml/badge.svg)](https://github.com/warreth/WhoTook/actions/workflows/release.yml)

| Round | Lobby | Make It Meme vault | Podium |
| --- | --- | --- | --- |
| <img src="docs/screenshots/round.webp" width="190" alt="A Classic round with a party dog photo and a round clock"> | <img src="docs/screenshots/lobby.webp" width="190" alt="Lobby with a QR code and the chosen setup"> | <img src="docs/screenshots/prepare.webp" width="190" alt="Make It Meme photo check with player photos"> | <img src="docs/screenshots/podium.webp" width="190" alt="Podium with the winning meme and match awards"> |

## Game modes

- **Classic:** guess who took the photo.
- **Zoom-Out:** a tight crop zooms out over 15 seconds. Guess early for up to 200 points; a wrong guess locks you out for the round.
- **Make It Meme:** everyone brings 6 to 12 photos, gets a friend's photo, builds a caption template, and votes up, meh, or down.
- **Foto-Sabotage:** draw and place stickers on a friend's photo, then vote for the best sabotage.
- **Mixed Party:** pick your favorite modes and shuffle them into one match.

| Pick a mode | Make It Meme | Vote |
| --- | --- | --- |
| <img src="docs/screenshots/modes.webp" width="190" alt="Setup screen with four game modes plus Mixed Party"> | <img src="docs/screenshots/meme-editor.webp" width="190" alt="Make It Meme editor with live text on a friend's photo"> | <img src="docs/screenshots/meme-vote.webp" width="190" alt="Anonymous meme voting screen"> |

## Download

- **Android (Google Play Closed Testing):** join the [tester group](https://groups.google.com/g/whotook-testers) first, then opt in on [Google Play](https://play.google.com/apps/testing/party.whotook.app).
- **Android (APK):** download [WhoTook.apk](https://github.com/warreth/WhoTook/releases/latest/download/WhoTook.apk) (Android 7.0+) or the smaller `arm64-v8a` APK from the release page. Add it to [Obtainium](https://apps.obtainium.imranr.dev/redirect?r=obtainium%3A%2F%2Fadd%2Fhttps%3A%2F%2Fgithub.com%2Fwarreth%2FWhoTook) for automatic updates.
- **iPhone & iPad:** join the [TestFlight beta](https://testflight.apple.com/join/J2VmHSS1). You can also sideload `WhoTook-unsigned.ipa` with SideStore or AltStore using `https://whotook.party/altstore.json`.
- **Website:** [whotook.party](https://whotook.party)
- **Support:** [hello@whotook.party](mailto:hello@whotook.party) or [whotook.party/support](https://whotook.party/support)

## How it plays

1. **Set the table.** Choose a mode, round count, and pace, then open the room and show the QR code (or share the short room code online).
2. **Fill the vault.** Join from your own phone, pick a name and avatar, and approve 6 to 12 photos.
3. **Play.** Guess, zoom out, caption, or sabotage. If someone drops out, they reconnect straight back into the round.
4. **Crown a winner.** View the top memes and sabotages, save your favorites, unlock profile badges, and play 5 more rounds or head back to the lobby.

Plays with 2 to 12 people. No accounts, no ads, and no analytics.

## Privacy and offline play

Photos resize and lose EXIF location data on your phone before leaving it, and live only in memory for the match.

On the same Wi-Fi or a phone hotspot (no 4G or internet needed, great for flights and holidays), the host phone runs the room and nothing leaves the local network. That local connection is unencrypted, so only play on a network you trust. Online play uses encrypted WebRTC and a small Cloudflare Worker for signaling.

See the [privacy notes](https://whotook.party/privacy) and [technical notes](https://whotook.party/technical).

## Build from source

```bash
cd app
flutter pub get
flutter run
```

Every mode, theme, and soundboard clip is free and unlocked. Local Wi-Fi and hotspot games have no limits. The hosted public online relay allows 3 relayed games per IP per UTC day to stay within free capacity caps. To run your own unlimited signaling server and `coturn` relay, see [SELF_HOSTING.md](SELF_HOSTING.md).

Licensed under [AGPLv3](LICENSE). The **WhoTook** name and viewfinder logo are trademarks; distributed forks need their own name and icon ([TRADEMARK.md](TRADEMARK.md)). Contributions are welcome at [github.com/warreth/WhoTook](https://github.com/warreth/WhoTook).

If you want to help keep the free public relay running, you can optionally [sponsor WhoTook on GitHub](https://github.com/sponsors/warreth).
