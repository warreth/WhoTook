import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whotook/core/theme/room_theme.dart';

double _ratio(Color a, Color b) {
  final l1 = a.computeLuminance();
  final l2 = b.computeLuminance();
  final high = l1 > l2 ? l1 : l2;
  final low = l1 > l2 ? l2 : l1;
  return (high + 0.05) / (low + 0.05);
}

void main() {
  test('wire ids are stable and unknown ids fall back safely', () {
    expect(RoomThemeId.values, hasLength(8));
    expect(RoomThemeId.classicParty.wireId, 'classic_party');
    expect(RoomThemeId.midnightArcade.wireId, 'midnight_arcade');
    expect(RoomThemeId.cyberNeon.wireId, 'cyber_neon');
    expect(RoomThemeId.retroPolaroid.wireId, 'retro_polaroid');
    expect(RoomThemeId.pubKroeg.wireId, 'pub_kroeg');
    expect(RoomThemeId.winterChristmas.wireId, 'winter_christmas');
    expect(RoomThemeId.spookyHalloween.wireId, 'spooky_halloween');
    expect(RoomThemeId.summerVibes.wireId, 'summer_vibes');
    expect(RoomThemeId.fromWire('nope'), RoomThemeId.classicParty);
    expect(RoomThemeId.fromWire(null), RoomThemeId.classicParty);
  });

  test('seasonalThemeForDate maps holidays and falls back to classic', () {
    expect(
      seasonalThemeForDate(DateTime(2026, 12, 25)),
      RoomThemeId.winterChristmas,
    );
    expect(
      seasonalThemeForDate(DateTime(2026, 10, 31)),
      RoomThemeId.spookyHalloween,
    );
    expect(
      seasonalThemeForDate(DateTime(2026, 7, 15)),
      RoomThemeId.summerVibes,
    );
    expect(
      seasonalThemeForDate(DateTime(2026, 4, 10)),
      RoomThemeId.classicParty,
    );
  });

  test('Classic follows system brightness and the others own their brightness', () {
    expect(RoomThemeId.classicParty.forcedBrightness, isNull);
    for (final theme in RoomThemeId.values.where((value) => !value.isClassic)) {
      expect(theme.forcedBrightness, isNotNull, reason: theme.wireId);
    }
  });

  test('every palette keeps readable text and button contrast', () {
    for (final theme in RoomThemeId.values) {
      final brightness = theme.forcedBrightness ?? Brightness.light;
      final palette = theme.palette(brightness);
      expect(
        _ratio(palette.ink, palette.bg),
        greaterThanOrEqualTo(4.5),
        reason: '${theme.wireId} ink on bg',
      );
      expect(
        _ratio(palette.ink, palette.card),
        greaterThanOrEqualTo(4.5),
        reason: '${theme.wireId} ink on card',
      );
      expect(
        _ratio(palette.onAccent, palette.accent),
        greaterThanOrEqualTo(4.5),
        reason: '${theme.wireId} onAccent on accent',
      );
      expect(
        _ratio(palette.onAccent2, palette.accent2),
        greaterThanOrEqualTo(4.5),
        reason: '${theme.wireId} onAccent2 on accent2',
      );
      expect(
        _ratio(palette.ink2, palette.card),
        greaterThanOrEqualTo(4.5),
        reason: '${theme.wireId} secondary text',
      );
      expect(
        _ratio(palette.ink3, palette.raised),
        greaterThanOrEqualTo(4.5),
        reason: '${theme.wireId} tertiary text on raised',
      );
      expect(
        _ratio(palette.ink3, palette.bg),
        greaterThanOrEqualTo(4.5),
        reason: '${theme.wireId} tertiary text on bg',
      );
      expect(
        _ratio(palette.accent, palette.card),
        greaterThanOrEqualTo(4.5),
        reason: '${theme.wireId} accent on card',
      );
      if (!theme.isClassic) {
        expect(
          _ratio(palette.accent, palette.raised),
          greaterThanOrEqualTo(4.5),
          reason: '${theme.wireId} accent on raised',
        );
      }
    }
  });

  test('the other room palettes are visually distinct from Classic', () {
    final classic = RoomThemeId.classicParty.palette(Brightness.light);
    for (final theme in RoomThemeId.values.where((value) => !value.isClassic)) {
      final palette = theme.palette(theme.forcedBrightness!);
      expect(palette.bg, isNot(classic.bg), reason: theme.wireId);
      expect(palette.accent, isNot(classic.accent), reason: theme.wireId);
    }
  });
}
