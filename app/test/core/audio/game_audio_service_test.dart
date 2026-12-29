import 'package:flutter_test/flutter_test.dart';
import 'package:whotook/core/audio/game_audio_service.dart';
import 'package:whotook/core/audio/soundboard_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() {
    GameAudioService.instance.resetForTest();
  });

  test('background music defaults to off', () {
    final audio = GameAudioService.instance;
    audio.resetForTest();
    expect(audio.userMusicForTest, isFalse);
    expect(audio.musicEnabled, isFalse);
  });

  test('guest room music toggle preserves persisted user preference', () {
    final audio = GameAudioService.instance;
    audio.configure(sfx: true, music: true);
    expect(audio.userMusicForTest, isTrue);

    audio.applyRoomRole(isHost: false, inRoom: true);
    audio.setMusicEnabled(false);

    expect(audio.musicEnabled, isFalse);
    expect(audio.userMusicForTest, isTrue);

    audio.applyRoomRole(isHost: false, inRoom: false);
    expect(audio.userMusicForTest, isTrue);
  });

  test('stopMusic clears ducking state', () async {
    final audio = GameAudioService.instance;
    audio.configure(sfx: true, music: true);
    await audio.setDucking(true);
    expect(audio.isDuckingForTest, isTrue);

    await audio.stopMusic();
    expect(audio.isDuckingForTest, isFalse);
    expect(audio.isPanicActiveForTest, isFalse);
  });

  test('disabling SFX syncs SoundboardService enabled flag', () {
    final audio = GameAudioService.instance;
    final soundboard = SoundboardService.instance;

    soundboard.enabled = true;
    audio.enabled = false;
    expect(soundboard.enabled, isFalse);

    audio.enabled = true;
    expect(soundboard.enabled, isTrue);
  });
}
