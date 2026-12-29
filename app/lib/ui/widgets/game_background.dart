import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/models.dart';
import '../../core/theme/room_theme.dart';
import '../../core/theme/game_skin.dart';
import '../../core/theme/whotook_theme.dart';
import '../../state/providers.dart';

/// Full-screen party backdrop. A mode colour, theme-specific animated effects,
/// and a paper wash that keeps every word readable. Players can toggle
/// "Better animations" in Settings; reduced-motion users always get calm frames.
class GameBackdrop extends StatefulWidget {
  const GameBackdrop({
    super.key,
    required this.mode,
    required this.child,
    this.lobby = false,
    this.paper = true,
    this.accent = true,
  });

  final GameMode mode;
  final Widget child;
  final bool lobby;
  final bool paper;
  final bool accent;

  @override
  State<GameBackdrop> createState() => _GameBackdropState();
}

class _GameBackdropState extends State<GameBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _drift = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 12),
  );

  bool get _inWidgetTest =>
      !kIsWeb && Platform.environment['FLUTTER_TEST'] == 'true';

  @override
  void initState() {
    super.initState();
    if (_inWidgetTest) {
      // Golden tests must settle; the production backdrop keeps drifting.
      _drift.value = 1;
      return;
    }
    final reduce = WidgetsBinding
        .instance
        .platformDispatcher
        .accessibilityFeatures
        .disableAnimations;
    if (!reduce) _drift.repeat();
  }

  @override
  void dispose() {
    _drift.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    var hasScope = false;
    try {
      ProviderScope.containerOf(context, listen: false);
      hasScope = true;
    } on StateError {
      hasScope = false;
    }
    if (!hasScope) {
      return _buildBackdrop(context, true);
    }
    return Consumer(
      builder: (context, ref, _) {
        final enhanced =
            ref.watch(appSettingsProvider).value?.enhancedAnimations ?? true;
        return _buildBackdrop(context, enhanced);
      },
    );
  }

  Widget _buildBackdrop(BuildContext context, bool enhanced) {
    final skin = GameModeSkin.forMode(widget.mode, lobby: widget.lobby);
    final palette = WhoTookColors.of(context);
    final roomTheme = RoomThemeId.fromWire(palette.roomThemeWireId);
    final effectiveSkin = roomTheme.isClassic
        ? skin
        : GameModeSkin(
            id: skin.id,
            name: skin.name,
            base: roomTheme.backdropBase!,
            deep: roomTheme.backdropDeep!,
            accent: palette.accent,
            onAccent: palette.onAccent,
            shapeA: roomTheme.shapeA!,
            shapeB: roomTheme.shapeB!,
          );
    final dark = Theme.of(context).brightness == Brightness.dark;
    final reduce =
        !enhanced || (MediaQuery.maybeOf(context)?.disableAnimations ?? false);
    if (!_inWidgetTest) {
      if (reduce && _drift.isAnimating) {
        _drift.stop();
      } else if (!reduce && !_drift.isAnimating) {
        _drift.repeat();
      }
    }
    final theme = Theme.of(context);
    final themed = widget.accent && roomTheme.isClassic
        ? theme.copyWith(
            extensions: <ThemeExtension<dynamic>>[skinPalette(palette, skin)],
            colorScheme: theme.colorScheme.copyWith(
              primary: skin.accent,
              onPrimary: skin.onAccent,
            ),
          )
        : theme;
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        RepaintBoundary(
          child: AnimatedBuilder(
            animation: _drift,
            builder: (context, _) {
              final progress = reduce ? 1.0 : _drift.value;
              return CustomPaint(
                painter: _PartyBackdropPainter(
                  skin: effectiveSkin,
                  roomTheme: roomTheme,
                  themeBg: palette.bg,
                  dark: dark,
                  progress: progress,
                  enhanced: enhanced && !reduce,
                  paper: widget.paper,
                ),
              );
            },
          ),
        ),
        Theme(data: themed, child: widget.child),
      ],
    );
  }
}

class _BackdropShapeSpec {
  const _BackdropShapeSpec({
    required this.x,
    required this.y,
    required this.kind,
    required this.phase,
    required this.scale,
    required this.baseAngle,
    required this.even,
  });

  final double x;
  final double y;
  final int kind;
  final double phase;
  final double scale;
  final double baseAngle;
  final bool even;
}

class _PartyBackdropPainter extends CustomPainter {
  _PartyBackdropPainter({
    required this.skin,
    required this.roomTheme,
    required this.themeBg,
    required this.dark,
    required this.progress,
    required this.enhanced,
    required this.paper,
  });

  final GameModeSkin skin;
  final RoomThemeId roomTheme;
  final Color themeBg;
  final bool dark;
  final double progress;
  final bool enhanced;
  final bool paper;

  static const int _shapeCount = 22;
  static final List<_BackdropShapeSpec> _shapes = _buildShapes();

  static List<_BackdropShapeSpec> _buildShapes() {
    final random = math.Random(27);
    return List<_BackdropShapeSpec>.generate(_shapeCount, (i) {
      final x = random.nextDouble();
      final y = random.nextDouble();
      final phase = random.nextDouble() * math.pi * 2;
      final scale = 0.7 + random.nextDouble() * 0.9;
      final baseAngle = (random.nextDouble() - 0.5) * 0.7;
      return _BackdropShapeSpec(
        x: x,
        y: y,
        kind: i % 4,
        phase: phase,
        scale: scale,
        baseAngle: baseAngle,
        even: i.isEven,
      );
    }, growable: false);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final hasRoomTheme = !roomTheme.isClassic;
    final base = dark && !hasRoomTheme
        ? Color.alphaBlend(Colors.black.withValues(alpha: 0.42), skin.deep)
        : skin.base;
    final deep = dark && !hasRoomTheme
        ? Color.alphaBlend(Colors.black.withValues(alpha: 0.72), skin.deep)
        : skin.deep;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[base, deep],
        ).createShader(rect),
    );

    if (roomTheme == RoomThemeId.midnightArcade) {
      final gridPaint = Paint()
        ..color = skin.shapeA.withValues(alpha: 0.14)
        ..strokeWidth = 1;
      for (var y = size.height * 0.55; y < size.height; y += 28) {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
      }
      for (var x = 0.0; x < size.width; x += 36) {
        canvas.drawLine(
          Offset(size.width * 0.5 + (x - size.width * 0.5) * 0.35, size.height * 0.55),
          Offset(x, size.height),
          gridPaint,
        );
      }
    } else if (roomTheme == RoomThemeId.cyberNeon) {
      final beam = Paint()
        ..color = skin.shapeA.withValues(alpha: 0.14)
        ..strokeWidth = 3;
      for (var x = -size.height * 0.4; x < size.width * 1.2; x += 72) {
        canvas.drawLine(
          Offset(x, size.height),
          Offset(x + size.height * 0.55, 0),
          beam,
        );
      }
    } else if (roomTheme == RoomThemeId.pubKroeg) {
      // Warm overhead string-light wire & softly glowing bulbs along top edge.
      final wire = Path()
        ..moveTo(0, 18)
        ..quadraticBezierTo(size.width * 0.25, 42, size.width * 0.5, 22)
        ..quadraticBezierTo(size.width * 0.75, 42, size.width, 18);
      canvas.drawPath(
        wire,
        Paint()
          ..color = skin.shapeA.withValues(alpha: 0.22)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );
      for (var i = 1; i <= 7; i++) {
        final t = i / 8.0;
        final x = size.width * t;
        final arcY = t <= 0.5
            ? 18 + (1 - math.pow(2 * t - 0.5, 2).toDouble() * 4).clamp(0.0, 1.0) * 18
            : 18 + (1 - math.pow(2 * (t - 0.5) - 0.5, 2).toDouble() * 4).clamp(0.0, 1.0) * 18;
        final bulb = Offset(x, arcY + 4);
        canvas.drawCircle(
          bulb,
          14,
          Paint()
            ..shader = RadialGradient(
              colors: <Color>[
                const Color(0xFFFFD166).withValues(alpha: 0.28),
                const Color(0xFFFFD166).withValues(alpha: 0),
              ],
            ).createShader(Rect.fromCircle(center: bulb, radius: 14)),
        );
        canvas.drawCircle(
          bulb,
          3.4,
          Paint()..color = const Color(0xFFFFE599).withValues(alpha: 0.65),
        );
      }
    } else if (roomTheme == RoomThemeId.winterChristmas) {
      // Festive garland wire & hanging ornaments along top edge.
      final garland = Path()
        ..moveTo(0, 12)
        ..quadraticBezierTo(size.width * 0.28, 40, size.width * 0.5, 16)
        ..quadraticBezierTo(size.width * 0.72, 40, size.width, 12);
      canvas.drawPath(
        garland,
        Paint()
          ..color = const Color(0xFFF2C14E).withValues(alpha: 0.28)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );
      for (var i = 1; i <= 5; i++) {
        final t = i / 6.0;
        final x = size.width * t;
        final y = 26.0 + (i.isEven ? 12.0 : 4.0);
        canvas.drawLine(
          Offset(x, y - 14),
          Offset(x, y - 6),
          Paint()
            ..color = const Color(0xFFF2C14E).withValues(alpha: 0.35)
            ..strokeWidth = 1.2,
        );
        canvas.drawCircle(
          Offset(x, y),
          7,
          Paint()
            ..color = (i.isOdd
                    ? const Color(0xFFD64545)
                    : const Color(0xFFF2C14E))
                .withValues(alpha: 0.38),
        );
      }
    } else if (roomTheme == RoomThemeId.spookyHalloween) {
      // Glowing crescent moon in top-right sky.
      final moonCenter = Offset(size.width * 0.84, 58);
      canvas.drawCircle(
        moonCenter,
        34,
        Paint()
          ..shader = RadialGradient(
            colors: <Color>[
              const Color(0xFFFFB703).withValues(alpha: 0.28),
              const Color(0xFFFFB703).withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: moonCenter, radius: 34)),
      );
      canvas.saveLayer(rect, Paint());
      canvas.drawCircle(
        moonCenter,
        16,
        Paint()..color = const Color(0xFFFFE599).withValues(alpha: 0.55),
      );
      canvas.drawCircle(
        moonCenter.translate(-6, -4),
        14,
        Paint()..blendMode = BlendMode.clear,
      );
      canvas.restore();
    } else if (roomTheme == RoomThemeId.summerVibes) {
      // Soft diagonal sunburst rays from top-left corner.
      final sun = Offset(size.width * 0.14, 42);
      canvas.drawCircle(
        sun,
        78,
        Paint()
          ..shader = RadialGradient(
            colors: <Color>[
              const Color(0xFFFFE66D).withValues(alpha: 0.50),
              const Color(0xFFFFE66D).withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: sun, radius: 78)),
      );
      final wavePaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.22)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3;
      for (var row = 0; row < 2; row++) {
        final y = size.height * (0.82 + row * 0.06);
        final wave = Path()..moveTo(0, y);
        for (var x = 0.0; x <= size.width; x += 48) {
          wave.quadraticBezierTo(x + 12, y - 10, x + 24, y);
          wave.quadraticBezierTo(x + 36, y + 10, x + 48, y);
        }
        canvas.drawPath(wave, wavePaint);
      }
    } else if (roomTheme == RoomThemeId.retroPolaroid) {
      // Subtle vintage viewfinder corner ticks.
      final tick = Paint()
        ..color = skin.shapeA.withValues(alpha: 0.20)
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.square;
      const m = 18.0;
      const len = 18.0;
      canvas.drawLine(const Offset(m, m), const Offset(m + len, m), tick);
      canvas.drawLine(const Offset(m, m), const Offset(m, m + len), tick);
      canvas.drawLine(Offset(size.width - m, m), Offset(size.width - m - len, m), tick);
      canvas.drawLine(Offset(size.width - m, m), Offset(size.width - m, m + len), tick);
      canvas.drawLine(Offset(m, size.height - m), Offset(m + len, size.height - m), tick);
      canvas.drawLine(Offset(m, size.height - m), Offset(m, size.height - m - len), tick);
      canvas.drawLine(Offset(size.width - m, size.height - m), Offset(size.width - m - len, size.height - m), tick);
      canvas.drawLine(Offset(size.width - m, size.height - m), Offset(size.width - m, size.height - m - len), tick);
    }

    // Soft radial gradients produce the warm halo glow without expensive
    // per-frame GPU Gaussian blur shaders.
    final glowCenterA = Offset(size.width * 0.12, size.height * 0.10);
    final glowRadiusA = size.width * 0.62;
    canvas.drawCircle(
      glowCenterA,
      glowRadiusA,
      Paint()
        ..shader = RadialGradient(
          colors: <Color>[
            skin.shapeA.withValues(alpha: hasRoomTheme ? 0.34 : (dark ? 0.20 : 0.36)),
            skin.shapeA.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: glowCenterA, radius: glowRadiusA)),
    );
    final glowCenterB = Offset(size.width * 0.92, size.height * 0.38);
    final glowRadiusB = size.width * 0.48;
    canvas.drawCircle(
      glowCenterB,
      glowRadiusB,
      Paint()
        ..shader = RadialGradient(
          colors: <Color>[
            skin.shapeB.withValues(alpha: hasRoomTheme ? 0.28 : (dark ? 0.14 : 0.28)),
            skin.shapeB.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: glowCenterB, radius: glowRadiusB)),
    );

    for (final shape in _shapes) {
      final isSnowTheme = roomTheme == RoomThemeId.winterChristmas;
      final isPubTheme = roomTheme == RoomThemeId.pubKroeg;
      final isHalloween = roomTheme == RoomThemeId.spookyHalloween;
      final isSummer = roomTheme == RoomThemeId.summerVibes;
      final drift = math.sin(progress * math.pi * 2 + shape.phase);
      final rise = math.cos(progress * math.pi * 2 + shape.phase);
      final fallTravel = isSnowTheme
          ? (shape.y + progress * (0.65 + (shape.scale * 0.35))) % 1.0
          : (isPubTheme
                ? (shape.y - progress * (0.45 + (shape.scale * 0.25)) + 2.0) %
                      1.0
                : (isHalloween && shape.kind == 1
                      ? shape.y * 0.45
                      : (shape.y + progress * (enhanced ? 0.32 : 0.04)) % 1.0));
      final horizTravel = isHalloween && shape.kind == 1
          ? (shape.x + progress) % 1.0
          : shape.x;
      final centre = Offset(
        (horizTravel * size.width + drift * (isSnowTheme ? 22 : 16)) %
                (size.width + 60) -
            30,
        (fallTravel * (size.height + 60) + (isSnowTheme ? 0 : rise * 14)) %
                (size.height + 60) -
            30,
      );
      final color = (shape.even ? skin.shapeA : skin.shapeB).withValues(
        alpha: hasRoomTheme
            ? (dark ? 0.24 : 0.28)
            : (dark ? 0.14 : (isSummer ? 0.28 : 0.24)),
      );
      canvas.save();
      canvas.translate(centre.dx, centre.dy);
      canvas.rotate(
        shape.baseAngle +
            (isSnowTheme || enhanced ? progress * math.pi * (shape.even ? 0.5 : -0.5) : 0.0),
      );
      if (roomTheme == RoomThemeId.midnightArcade) {
        switch (shape.kind) {
          case 0:
            _arcadeCross(canvas, color, 15 * shape.scale);
          case 1:
            _focusRing(canvas, color, 17 * shape.scale);
          case 2:
            _star(canvas, color, 10 * shape.scale);
          default:
            canvas.drawRect(
              Rect.fromCenter(
                center: Offset.zero,
                width: 6 * shape.scale,
                height: 6 * shape.scale,
              ),
              Paint()..color = color,
            );
        }
      } else if (roomTheme == RoomThemeId.cyberNeon) {
        switch (shape.kind) {
          case 0:
            _neonTriangle(canvas, color, 16 * shape.scale);
          case 1:
            _neonDiamond(canvas, color, 14 * shape.scale);
          case 2:
            _star(canvas, color, 11 * shape.scale);
          default:
            canvas.drawCircle(
              Offset.zero,
              3.5 * shape.scale,
              Paint()..color = color,
            );
        }
      } else if (roomTheme == RoomThemeId.winterChristmas) {
        switch (shape.kind) {
          case 0:
          case 1:
            _snowflake(
              canvas,
              Colors.white.withValues(alpha: enhanced ? 0.52 : 0.34),
              (enhanced ? 10.0 : 8.5) * shape.scale,
            );
          case 2:
            _star(canvas, color, 10.0 * shape.scale);
          default:
            canvas.drawCircle(
              Offset.zero,
              (enhanced ? 4.2 : 3.2) * shape.scale,
              Paint()
                ..color = Colors.white.withValues(alpha: enhanced ? 0.48 : 0.32),
            );
        }
      } else if (roomTheme == RoomThemeId.spookyHalloween) {
        switch (shape.kind) {
          case 0:
            _star(canvas, color, 10 * shape.scale);
          case 1:
            _batWing(canvas, color, 16 * shape.scale);
          case 2:
            _neonDiamond(canvas, color, 11 * shape.scale);
          default:
            canvas.drawCircle(
              Offset.zero,
              3.5 * shape.scale,
              Paint()..color = color,
            );
        }
      } else if (roomTheme == RoomThemeId.summerVibes) {
        switch (shape.kind) {
          case 0:
            _star(canvas, color, 9.5 * shape.scale);
          case 1:
            canvas.drawCircle(
              Offset.zero,
              11 * shape.scale,
              Paint()
                ..color = color
                ..style = PaintingStyle.stroke
                ..strokeWidth = 2.2,
            );
          default:
            canvas.drawCircle(
              Offset.zero,
              4.2 * shape.scale,
              Paint()..color = color,
            );
        }
      } else if (roomTheme == RoomThemeId.pubKroeg) {
        switch (shape.kind) {
          case 0:
            canvas.drawCircle(
              Offset.zero,
              13 * shape.scale,
              Paint()
                ..color = color
                ..style = PaintingStyle.stroke
                ..strokeWidth = 2.4,
            );
          case 1:
            _neonDiamond(canvas, color, 13 * shape.scale);
          case 2:
            _star(canvas, color, 10 * shape.scale);
          default:
            canvas.drawCircle(
              Offset.zero,
              5.5 * shape.scale,
              Paint()..color = color.withValues(alpha: color.a * 0.65),
            );
        }
      } else if (skin.id == 'zoom-out') {
        switch (shape.kind) {
          case 0:
            _magnifier(canvas, color, 17 * shape.scale);
          case 1:
            _focusRing(canvas, color, 20 * shape.scale);
          case 2:
            _shutter(canvas, color, 15 * shape.scale);
          default:
            canvas.drawCircle(
              Offset.zero,
              3.5 * shape.scale,
              Paint()..color = color,
            );
        }
      } else if (skin.id == 'photo-sabotage') {
        switch (shape.kind) {
          case 0:
            _brush(canvas, color, 24 * shape.scale);
          case 1:
            _star(canvas, color, 11 * shape.scale);
          case 2:
            _polaroid(canvas, color, 22 * shape.scale);
          default:
            canvas.drawCircle(
              Offset.zero,
              3.5 * shape.scale,
              Paint()..color = color,
            );
        }
      } else if (skin.id == 'caption-match') {
        switch (shape.kind) {
          case 0:
            _speechBubble(canvas, color, 26 * shape.scale);
          case 1:
            _quoteCard(canvas, color, 24 * shape.scale);
          case 2:
            _star(canvas, color, 11 * shape.scale);
          default:
            canvas.drawCircle(
              Offset.zero,
              3.5 * shape.scale,
              Paint()..color = color,
            );
        }
      } else {
        switch (shape.kind) {
          case 0:
            _polaroid(canvas, color, 28 * shape.scale);
          case 1:
            _shutter(canvas, color, 18 * shape.scale);
          case 2:
            _star(canvas, color, 11 * shape.scale);
          default:
            canvas.drawCircle(
              Offset.zero,
              3.5 * shape.scale,
              Paint()..color = color,
            );
        }
      }
      canvas.restore();
    }

    if (!paper) return;
    if (!roomTheme.isClassic) {
      canvas.drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[
              themeBg.withValues(alpha: dark ? 0.46 : 0.56),
              themeBg.withValues(alpha: dark ? 0.72 : 0.78),
              themeBg.withValues(alpha: dark ? 0.84 : 0.88),
            ],
            stops: const <double>[0, 0.48, 1],
          ).createShader(rect),
      );
      return;
    }
    final sheet =
        ThemeData.estimateBrightnessForColor(skin.deep) == Brightness.dark
        ? const Color(0xFFF8F4E9)
        : Colors.white;
    final wash = Color.alphaBlend(
      skin.base.withValues(alpha: dark ? 0.10 : 0.16),
      dark ? const Color(0xFF1B1917) : sheet,
    );
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            wash.withValues(alpha: dark ? 0.74 : 0.62),
            wash.withValues(alpha: dark ? 0.88 : 0.84),
            wash.withValues(alpha: dark ? 0.93 : 0.90),
          ],
          stops: const <double>[0, 0.42, 1],
        ).createShader(rect),
    );
  }

  void _snowflake(Canvas canvas, Color color, double r) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 3; i++) {
      final a = i * math.pi / 3;
      final dx = math.cos(a) * r;
      final dy = math.sin(a) * r;
      canvas.drawLine(Offset(-dx, -dy), Offset(dx, dy), paint);
    }
  }

  void _batWing(Canvas canvas, Color color, double size) {
    final path = Path()
      ..moveTo(-size, 0)
      ..quadraticBezierTo(-size * 0.45, -size * 0.55, 0, -size * 0.08)
      ..quadraticBezierTo(size * 0.45, -size * 0.55, size, 0)
      ..quadraticBezierTo(size * 0.45, -size * 0.12, 0, size * 0.18)
      ..quadraticBezierTo(-size * 0.45, -size * 0.12, -size, 0)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  void _arcadeCross(Canvas canvas, Color color, double size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.square;
    canvas.drawLine(Offset(-size * 0.5, 0), Offset(size * 0.5, 0), paint);
    canvas.drawLine(Offset(0, -size * 0.5), Offset(0, size * 0.5), paint);
  }

  void _neonTriangle(Canvas canvas, Color color, double size) {
    final path = Path()
      ..moveTo(0, -size * 0.65)
      ..lineTo(size * 0.6, size * 0.48)
      ..lineTo(-size * 0.6, size * 0.48)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeJoin = StrokeJoin.round,
    );
  }

  void _neonDiamond(Canvas canvas, Color color, double size) {
    final path = Path()
      ..moveTo(0, -size * 0.7)
      ..lineTo(size * 0.55, 0)
      ..lineTo(0, size * 0.7)
      ..lineTo(-size * 0.55, 0)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2,
    );
  }

  void _polaroid(Canvas canvas, Color color, double size) {
    final body = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: size, height: size * 1.18),
      const Radius.circular(3),
    );
    canvas.drawRRect(body, Paint()..color = color);
    canvas.drawRect(
      Rect.fromLTWH(-size * 0.36, -size * 0.38, size * 0.72, size * 0.58),
      Paint()..color = color.withValues(alpha: 0.55),
    );
  }

  void _shutter(Canvas canvas, Color color, double radius) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2;
    canvas.drawCircle(Offset.zero, radius, paint);
    for (var i = 0; i < 6; i++) {
      final angle = i * math.pi / 3;
      final start = Offset(
        math.cos(angle) * radius * 0.36,
        math.sin(angle) * radius * 0.36,
      );
      final end = Offset(
        math.cos(angle + 0.35) * radius,
        math.sin(angle + 0.35) * radius,
      );
      canvas.drawLine(start, end, paint);
    }
  }

  void _magnifier(Canvas canvas, Color color, double size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(Offset(-size * 0.18, -size * 0.18), size * 0.58, paint);
    canvas.drawLine(
      Offset(size * 0.25, size * 0.25),
      Offset(size * 0.72, size * 0.72),
      paint,
    );
  }

  void _focusRing(Canvas canvas, Color color, double size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2;
    canvas.drawCircle(Offset.zero, size * 0.62, paint);
    for (var i = 0; i < 4; i++) {
      final angle = i * math.pi / 2;
      canvas.drawLine(
        Offset(math.cos(angle) * size * 0.3, math.sin(angle) * size * 0.3),
        Offset(math.cos(angle) * size * 0.85, math.sin(angle) * size * 0.85),
        paint,
      );
    }
  }

  void _brush(Canvas canvas, Color color, double size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 4.2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(-size * 0.45, size * 0.55),
      Offset(size * 0.45, -size * 0.5),
      paint,
    );
    canvas.drawLine(
      Offset(size * 0.45, -size * 0.5),
      Offset(size * 0.65, -size * 0.72),
      paint..strokeWidth = 1.8,
    );
    canvas.drawCircle(
      Offset(-size * 0.52, size * 0.7),
      size * 0.1,
      Paint()..color = color,
    );
  }

  void _speechBubble(Canvas canvas, Color color, double size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeJoin = StrokeJoin.round;
    final body = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: size * 1.15, height: size * 0.78),
      Radius.circular(size * 0.24),
    );
    canvas.drawRRect(body, paint);
    final tail = Path()
      ..moveTo(-size * 0.25, size * 0.39)
      ..lineTo(-size * 0.42, size * 0.65)
      ..lineTo(-size * 0.02, size * 0.39);
    canvas.drawPath(tail, paint);
  }

  void _quoteCard(Canvas canvas, Color color, double size) {
    final fill = Paint()..color = color.withValues(alpha: 0.75);
    final rect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: size * 1.1, height: size * 0.85),
      const Radius.circular(4),
    );
    canvas.drawRRect(rect, fill);
    canvas.drawLine(
      Offset(-size * 0.32, -size * 0.12),
      Offset(size * 0.32, -size * 0.12),
      Paint()
        ..color = color
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawLine(
      Offset(-size * 0.32, size * 0.14),
      Offset(size * 0.16, size * 0.14),
      Paint()
        ..color = color
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round,
    );
  }

  void _star(Canvas canvas, Color color, double radius) {
    final path = Path();
    for (var i = 0; i < 8; i++) {
      final angle = i * math.pi / 4 - math.pi / 2;
      final r = i.isEven ? radius : radius * 0.34;
      final point = Offset(math.cos(angle) * r, math.sin(angle) * r);
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _PartyBackdropPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.skin != skin ||
      oldDelegate.roomTheme != roomTheme ||
      oldDelegate.themeBg != themeBg ||
      oldDelegate.dark != dark ||
      oldDelegate.paper != paper;
}

/// Tilted sticker used for round counters and small status labels.
class StickerBadge extends StatelessWidget {
  const StickerBadge({
    super.key,
    required this.label,
    this.background,
    this.foreground,
    this.angle = -0.05,
    this.icon,
  });

  final String label;
  final Color? background;
  final Color? foreground;
  final double angle;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final colors = WhoTookColors.of(context);
    final bg = background ?? colors.accent;
    final fg = foreground ?? colors.onAccent;
    return Transform.rotate(
      angle: angle,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: colors.ink, width: 2),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: colors.shadow,
              offset: const Offset(0, 3),
              blurRadius: 0,
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (icon != null) ...<Widget>[
              Icon(icon, size: 13, color: fg),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: gameDisplay(
                size: 11,
                weight: FontWeight.w700,
                color: fg,
                letterSpacing: 0.3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
