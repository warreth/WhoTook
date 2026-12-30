import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/models.dart';
import '../../core/theme/game_skin.dart';
import '../../core/theme/room_theme.dart';
import '../../core/theme/whotook_theme.dart';
import '../../state/providers.dart';

/// Full-screen party backdrop split into two GPU-friendly `RepaintBoundary`
/// layers:
/// 1. Static scenic backdrop (aurora, synthwave sun, arcade grid, crescent
///    moon, coastal horizon, Edison string lights, film strip, ambient glows)
///    painted only when theme, mode, brightness, or size changes.
/// 2. Lightweight animated particles driven directly via `repaint: _drift`
///    (zero widget rebuilds, zero `Shader` allocations, zero `saveLayer`).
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
  bool _targetReduce = false;
  bool _syncScheduled = false;

  bool get _inWidgetTest =>
      !kIsWeb && Platform.environment['FLUTTER_TEST'] == 'true';

  @override
  void initState() {
    super.initState();
    if (_inWidgetTest) {
      _drift.value = 1;
      return;
    }
    _targetReduce = WidgetsBinding
        .instance
        .platformDispatcher
        .accessibilityFeatures
        .disableAnimations;
    if (!_targetReduce) _drift.repeat();
  }

  void _scheduleSyncAnimation(bool reduce) {
    if (_inWidgetTest) return;
    _targetReduce = reduce;
    if (_syncScheduled) return;
    _syncScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncScheduled = false;
      if (!mounted) return;
      if (_targetReduce && _drift.isAnimating) {
        _drift.stop();
      } else if (!_targetReduce && !_drift.isAnimating) {
        _drift.repeat();
      }
    });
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
        final enhanced = ref.watch(
          appSettingsProvider.select(
            (s) => s.value?.enhancedAnimations ?? true,
          ),
        );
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
    _scheduleSyncAnimation(reduce);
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
          child: CustomPaint(
            painter: _StaticThemeScenePainter(
              skin: effectiveSkin,
              roomTheme: roomTheme,
              themeBg: palette.bg,
              dark: dark,
              paper: widget.paper,
            ),
          ),
        ),
        RepaintBoundary(
          child: CustomPaint(
            painter: _AnimatedThemeParticlesPainter(
              animation: _drift,
              skin: effectiveSkin,
              roomTheme: roomTheme,
              dark: dark,
              enhanced: enhanced && !reduce,
              staticMode: reduce,
            ),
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
    required this.depth,
  });

  final double x;
  final double y;
  final int kind;
  final double phase;
  final double scale;
  final double baseAngle;
  final bool even;
  final double depth;
}

/// Static scenic art for each theme. Repaints only on theme/size changes.
class _StaticThemeScenePainter extends CustomPainter {
  const _StaticThemeScenePainter({
    required this.skin,
    required this.roomTheme,
    required this.themeBg,
    required this.dark,
    required this.paper,
  });

  final GameModeSkin skin;
  final RoomThemeId roomTheme;
  final Color themeBg;
  final bool dark;
  final bool paper;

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

    switch (roomTheme) {
      case RoomThemeId.winterChristmas:
        _paintWinterScene(canvas, size);
      case RoomThemeId.cyberNeon:
        _paintCyberScene(canvas, size);
      case RoomThemeId.midnightArcade:
        _paintArcadeScene(canvas, size);
      case RoomThemeId.spookyHalloween:
        _paintHalloweenScene(canvas, size);
      case RoomThemeId.summerVibes:
        _paintSummerScene(canvas, size);
      case RoomThemeId.pubKroeg:
        _paintPubScene(canvas, size);
      case RoomThemeId.retroPolaroid:
        _paintRetroScene(canvas, size);
      case RoomThemeId.classicParty:
        break;
    }

    // Soft ambient radial halos without expensive blur shaders.
    final glowCenterA = Offset(size.width * 0.14, size.height * 0.12);
    final glowRadiusA = size.width * 0.62;
    canvas.drawCircle(
      glowCenterA,
      glowRadiusA,
      Paint()
        ..shader = RadialGradient(
          colors: <Color>[
            skin.shapeA.withValues(
              alpha: hasRoomTheme ? 0.28 : (dark ? 0.20 : 0.36),
            ),
            skin.shapeA.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: glowCenterA, radius: glowRadiusA)),
    );
    final glowCenterB = Offset(size.width * 0.90, size.height * 0.36);
    final glowRadiusB = size.width * 0.50;
    canvas.drawCircle(
      glowCenterB,
      glowRadiusB,
      Paint()
        ..shader = RadialGradient(
          colors: <Color>[
            skin.shapeB.withValues(
              alpha: hasRoomTheme ? 0.22 : (dark ? 0.14 : 0.28),
            ),
            skin.shapeB.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: glowCenterB, radius: glowRadiusB)),
    );

    if (!paper) return;
    if (!roomTheme.isClassic) {
      // Crisp, light readability veil so scenic theme art stays vivid while
      // cards and foreground text retain high contrast.
      canvas.drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[
              themeBg.withValues(alpha: dark ? 0.18 : 0.20),
              themeBg.withValues(alpha: dark ? 0.30 : 0.34),
              themeBg.withValues(alpha: dark ? 0.38 : 0.36),
            ],
            stops: const <double>[0, 0.52, 1],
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
            wash.withValues(alpha: dark ? 0.72 : 0.58),
            wash.withValues(alpha: dark ? 0.86 : 0.80),
            wash.withValues(alpha: dark ? 0.91 : 0.86),
          ],
          stops: const <double>[0, 0.44, 1],
        ).createShader(rect),
    );
  }

  void _paintWinterScene(Canvas canvas, Size size) {
    // Twinkling alpine night sky stars.
    final starRng = math.Random(1225);
    final starPaint = Paint()..color = const Color(0xFFFFF8E7).withValues(alpha: 0.42);
    for (var i = 0; i < 34; i++) {
      final sx = starRng.nextDouble() * size.width;
      final sy = starRng.nextDouble() * size.height * 0.50;
      canvas.drawCircle(Offset(sx, sy), 0.9 + starRng.nextDouble() * 1.4, starPaint);
    }

    // Layered northern-lights aurora curtains.
    final auroraA = Path()
      ..moveTo(0, size.height * 0.22)
      ..cubicTo(
        size.width * 0.28,
        size.height * 0.04,
        size.width * 0.65,
        size.height * 0.34,
        size.width,
        size.height * 0.12,
      )
      ..lineTo(size.width, size.height * 0.32)
      ..cubicTo(
        size.width * 0.65,
        size.height * 0.50,
        size.width * 0.28,
        size.height * 0.20,
        0,
        size.height * 0.38,
      )
      ..close();
    canvas.drawPath(
      auroraA,
      Paint()
        ..shader = const LinearGradient(
          colors: <Color>[
            Color(0x004ADE80),
            Color(0x4656C596),
            Color(0x36F2C14E),
            Color(0x2867E8F9),
            Color(0x0056C596),
          ],
        ).createShader(Offset.zero & size),
    );
    final auroraB = Path()
      ..moveTo(0, size.height * 0.34)
      ..cubicTo(
        size.width * 0.38,
        size.height * 0.22,
        size.width * 0.72,
        size.height * 0.46,
        size.width,
        size.height * 0.26,
      )
      ..lineTo(size.width, size.height * 0.42)
      ..cubicTo(
        size.width * 0.72,
        size.height * 0.56,
        size.width * 0.38,
        size.height * 0.32,
        0,
        size.height * 0.48,
      )
      ..close();
    canvas.drawPath(
      auroraB,
      Paint()
        ..shader = const LinearGradient(
          colors: <Color>[
            Color(0x0056C596),
            Color(0x2834D399),
            Color(0x24F25C54),
            Color(0x0056C596),
          ],
        ).createShader(Offset.zero & size),
    );

    // Soft rolling snowdrifts behind pine forest.
    final farDrift = Path()
      ..moveTo(0, size.height * 0.88)
      ..quadraticBezierTo(size.width * 0.30, size.height * 0.80, size.width * 0.62, size.height * 0.87)
      ..quadraticBezierTo(size.width * 0.84, size.height * 0.92, size.width, size.height * 0.83)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(farDrift, Paint()..color = const Color(0x26EAF6F4));

    // Tiered snow-dusted pine tree forest silhouette at bottom.
    final treePaint = Paint()..color = const Color(0xFF0A1D19).withValues(alpha: 0.78);
    final snowCapPaint = Paint()..color = Colors.white.withValues(alpha: 0.34);
    final treeCount = (size.width / 74).ceil().clamp(5, 14);
    for (var i = 0; i < treeCount; i++) {
      final cx = size.width * ((i + 0.5) / treeCount);
      final h = 62.0 + (i % 3) * 24.0;
      final w = 38.0 + (i % 2) * 14.0;
      final base = size.height;
      // Lower tier
      final low = Path()
        ..moveTo(cx, base - h * 0.72)
        ..lineTo(cx + w * 0.62, base)
        ..lineTo(cx - w * 0.62, base)
        ..close();
      canvas.drawPath(low, treePaint);
      // Upper tier
      final top = Path()
        ..moveTo(cx, base - h)
        ..lineTo(cx + w * 0.44, base - h * 0.42)
        ..lineTo(cx - w * 0.44, base - h * 0.42)
        ..close();
      canvas.drawPath(top, treePaint);
      final cap = Path()
        ..moveTo(cx, base - h)
        ..lineTo(cx + w * 0.22, base - h * 0.66)
        ..lineTo(cx, base - h * 0.73)
        ..lineTo(cx - w * 0.22, base - h * 0.66)
        ..close();
      canvas.drawPath(cap, snowCapPaint);
    }

    // Scalloped pine garland + holly berries + glossy hanging ornaments along top edge.
    final garland = Path()
      ..moveTo(0, 10)
      ..quadraticBezierTo(size.width * 0.25, 44, size.width * 0.5, 16)
      ..quadraticBezierTo(size.width * 0.75, 44, size.width, 10);
    canvas.drawPath(
      garland,
      Paint()
        ..color = const Color(0xFF2D6A4F).withValues(alpha: 0.90)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6.5
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(
      garland,
      Paint()
        ..color = const Color(0xFFF2C14E).withValues(alpha: 0.50)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
    final cordPaint = Paint()
      ..color = const Color(0xFFF2C14E).withValues(alpha: 0.65)
      ..strokeWidth = 1.3;
    final shinePaint = Paint()..color = Colors.white.withValues(alpha: 0.62);
    final berryPaint = Paint()..color = const Color(0xFFF25C54).withValues(alpha: 0.90);
    for (var i = 1; i <= 5; i++) {
      final t = i / 6.0;
      final x = size.width * t;
      final y = 32.0 + (i.isEven ? 12.0 : 4.0);
      canvas.drawLine(Offset(x, y - 18), Offset(x, y - 8), cordPaint);
      // Mini holly cluster near garland knot.
      canvas.drawCircle(Offset(x - 3, y - 17), 2.4, berryPaint);
      canvas.drawCircle(Offset(x + 3, y - 17), 2.4, berryPaint);
      final bauble = i.isOdd ? const Color(0xFFF25C54) : const Color(0xFFF2C14E);
      canvas.drawCircle(
        Offset(x, y),
        9.0,
        Paint()..color = bauble.withValues(alpha: 0.88),
      );
      canvas.drawCircle(Offset(x - 2.8, y - 2.8), 2.5, shinePaint);
    }
  }

  void _paintCyberScene(Canvas canvas, Size size) {
    final horizonY = size.height * 0.56;
    // Deep cyber sky stars.
    final starRng = math.Random(2077);
    final starPaint = Paint()..color = const Color(0xFFF5E9FF).withValues(alpha: 0.48);
    for (var i = 0; i < 30; i++) {
      final sx = starRng.nextDouble() * size.width;
      final sy = starRng.nextDouble() * horizonY * 0.82;
      canvas.drawCircle(Offset(sx, sy), 0.9 + starRng.nextDouble() * 1.2, starPaint);
    }
    // Retro synthwave sun disc sliced with horizontal scanlines.
    final sunR = math.min(size.width * 0.28, 132.0);
    final sunCenter = Offset(size.width * 0.5, horizonY - sunR * 0.20);
    canvas.drawCircle(
      sunCenter,
      sunR * 1.45,
      Paint()
        ..shader = RadialGradient(
          colors: <Color>[
            const Color(0x44FF2E97),
            const Color(0x00FF2E97),
          ],
        ).createShader(Rect.fromCircle(center: sunCenter, radius: sunR * 1.45)),
    );
    canvas.save();
    canvas.clipPath(
      Path()..addOval(Rect.fromCircle(center: sunCenter, radius: sunR)),
    );
    canvas.drawRect(
      Rect.fromCircle(center: sunCenter, radius: sunR),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            Color(0xAAFFE066),
            Color(0xAAFF5D8F),
            Color(0xAAFF2E97),
          ],
        ).createShader(Rect.fromCircle(center: sunCenter, radius: sunR)),
    );
    final slicePaint = Paint()..color = skin.base.withValues(alpha: 0.88);
    for (var i = 0; i < 6; i++) {
      final sy = sunCenter.dy + sunR * (0.08 + i * 0.14);
      final h = 2.2 + i * 1.5;
      canvas.drawRect(
        Rect.fromLTWH(sunCenter.dx - sunR, sy, sunR * 2, h),
        slicePaint,
      );
    }
    canvas.restore();

    // Jagged Outrun mountain range silhouette along horizon.
    final peaks = Path()
      ..moveTo(0, horizonY)
      ..lineTo(size.width * 0.12, horizonY - 46)
      ..lineTo(size.width * 0.24, horizonY - 14)
      ..lineTo(size.width * 0.36, horizonY - 58)
      ..lineTo(size.width * 0.48, horizonY - 10)
      ..lineTo(size.width * 0.60, horizonY - 48)
      ..lineTo(size.width * 0.74, horizonY - 18)
      ..lineTo(size.width * 0.88, horizonY - 62)
      ..lineTo(size.width, horizonY - 16)
      ..lineTo(size.width, horizonY)
      ..close();
    canvas.drawPath(peaks, Paint()..color = const Color(0xFF140533).withValues(alpha: 0.85));
    canvas.drawPath(
      peaks,
      Paint()
        ..color = skin.shapeB.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );

    // Glowing horizon neon highway grid.
    final gridPaint = Paint()
      ..color = skin.shapeB.withValues(alpha: 0.30)
      ..strokeWidth = 1.25;
    canvas.drawLine(
      Offset(0, horizonY),
      Offset(size.width, horizonY),
      Paint()
        ..color = skin.shapeA.withValues(alpha: 0.70)
        ..strokeWidth = 2.6,
    );
    for (var i = 1; i <= 9; i++) {
      final t = math.pow(i / 9.0, 1.55).toDouble();
      final y = horizonY + (size.height - horizonY) * t;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
    final vp = Offset(size.width * 0.5, horizonY - 22);
    for (var i = -6; i <= 6; i++) {
      final bx = size.width * 0.5 + i * (size.width / 8.0);
      canvas.drawLine(
        Offset(vp.dx + (bx - vp.dx) * 0.20, horizonY),
        Offset(bx, size.height),
        gridPaint,
      );
    }
  }

  void _paintArcadeScene(Canvas canvas, Size size) {
    final horizonY = size.height * 0.58;
    // Star-studded cobalt sky.
    final rng = math.Random(1984);
    final starPaint = Paint()..color = Colors.white.withValues(alpha: 0.55);
    for (var i = 0; i < 42; i++) {
      final sx = rng.nextDouble() * size.width;
      final sy = rng.nextDouble() * horizonY;
      final r = 0.8 + rng.nextDouble() * 1.4;
      canvas.drawCircle(Offset(sx, sy), r, starPaint);
    }
    // Subtle retro CRT horizontal scanlines.
    final scan = Paint()
      ..color = Colors.black.withValues(alpha: 0.08)
      ..strokeWidth = 1.0;
    for (var y = 0.0; y < size.height; y += 6.0) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), scan);
    }
    // Horizon glow strip + crisp perspective arcade floor grid.
    canvas.drawRect(
      Rect.fromLTWH(0, horizonY - 14, size.width, 28),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            skin.shapeB.withValues(alpha: 0),
            skin.shapeB.withValues(alpha: 0.28),
            skin.shapeA.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromLTWH(0, horizonY - 14, size.width, 28)),
    );
    final gridPaint = Paint()
      ..color = skin.shapeA.withValues(alpha: 0.26)
      ..strokeWidth = 1.25;
    for (var i = 0; i <= 8; i++) {
      final t = math.pow(i / 8.0, 1.4).toDouble();
      final y = horizonY + (size.height - horizonY) * t;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
    for (var i = -5; i <= 5; i++) {
      final bx = size.width * 0.5 + i * (size.width / 7.2);
      canvas.drawLine(
        Offset(size.width * 0.5 + (bx - size.width * 0.5) * 0.26, horizonY),
        Offset(bx, size.height),
        gridPaint,
      );
    }
    // Subtle pixel invader accents floating in the upper sky.
    final invPaint = Paint()..color = skin.shapeB.withValues(alpha: 0.26);
    for (final origin in <Offset>[
      Offset(size.width * 0.14, size.height * 0.22),
      Offset(size.width * 0.80, size.height * 0.18),
    ]) {
      for (final p in const <Offset>[
        Offset(0, 0), Offset(4, 0), Offset(16, 0), Offset(20, 0),
        Offset(4, 4), Offset(8, 4), Offset(12, 4), Offset(16, 4),
        Offset(0, 8), Offset(8, 8), Offset(12, 8), Offset(20, 8),
        Offset(0, 12), Offset(4, 12), Offset(8, 12), Offset(12, 12), Offset(16, 12), Offset(20, 12),
      ]) {
        canvas.drawRect(Rect.fromLTWH(origin.dx + p.dx, origin.dy + p.dy, 3.2, 3.2), invPaint);
      }
    }
  }

  void _paintHalloweenScene(Canvas canvas, Size size) {
    // Eerie purple ground mist halo.
    final mistCenter = Offset(size.width * 0.5, size.height * 0.78);
    canvas.drawCircle(
      mistCenter,
      size.width * 0.65,
      Paint()
        ..shader = RadialGradient(
          colors: <Color>[
            const Color(0xFF9D4EDD).withValues(alpha: 0.28),
            const Color(0xFF9D4EDD).withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: mistCenter, radius: size.width * 0.65)),
    );
    // Crescent moon using PathOperation.difference — zero saveLayer overhead!
    final moonCenter = Offset(size.width * 0.82, 74);
    canvas.drawCircle(
      moonCenter,
      62,
      Paint()
        ..shader = RadialGradient(
          colors: <Color>[
            const Color(0xFFFFB703).withValues(alpha: 0.42),
            const Color(0xFFFFB703).withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: moonCenter, radius: 62)),
    );
    final outer = Path()
      ..addOval(Rect.fromCircle(center: moonCenter, radius: 24));
    final inner = Path()
      ..addOval(
        Rect.fromCircle(center: moonCenter.translate(-10, -6), radius: 21),
      );
    final crescent = Path.combine(PathOperation.difference, outer, inner);
    canvas.drawPath(
      crescent,
      Paint()..color = const Color(0xFFFFE599).withValues(alpha: 0.90),
    );

    // Layered eerie rolling hills silhouette at bottom.
    final farHill = Path()
      ..moveTo(0, size.height * 0.82)
      ..quadraticBezierTo(
        size.width * 0.28,
        size.height * 0.72,
        size.width * 0.56,
        size.height * 0.82,
      )
      ..quadraticBezierTo(
        size.width * 0.82,
        size.height * 0.89,
        size.width,
        size.height * 0.76,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      farHill,
      Paint()..color = const Color(0xFF1E0D36).withValues(alpha: 0.82),
    );
    final nearHill = Path()
      ..moveTo(0, size.height * 0.90)
      ..quadraticBezierTo(
        size.width * 0.38,
        size.height * 0.95,
        size.width * 0.68,
        size.height * 0.85,
      )
      ..quadraticBezierTo(
        size.width * 0.86,
        size.height * 0.81,
        size.width,
        size.height * 0.89,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      nearHill,
      Paint()..color = const Color(0xFF0A0412).withValues(alpha: 0.90),
    );
    // Glowing jack-o'-lanterns peeking over the dark hill.
    final glowEye = Paint()..color = const Color(0xFFFFF3B0).withValues(alpha: 0.92);
    for (final pt in <Offset>[
      Offset(size.width * 0.16, size.height * 0.90),
      Offset(size.width * 0.82, size.height * 0.87),
    ]) {
      canvas.drawCircle(pt, 22, Paint()..color = const Color(0x28FF7A1A));
      canvas.drawOval(
        Rect.fromCenter(center: pt, width: 28, height: 20),
        Paint()..color = const Color(0xCCFF7A1A),
      );
      canvas.drawRect(
        Rect.fromLTWH(pt.dx - 2, pt.dy - 14, 4, 6),
        Paint()..color = const Color(0xFF2B6B2E),
      );
      canvas.drawCircle(pt.translate(-5.5, -2.5), 2.5, glowEye);
      canvas.drawCircle(pt.translate(5.5, -2.5), 2.5, glowEye);
    }
  }

  void _paintSummerScene(Canvas canvas, Size size) {
    // Radiant top-left golden sun + warm god-rays.
    final sun = Offset(size.width * 0.16, 62);
    final rayPaint = Paint()..color = const Color(0x28FFE66D);
    for (var i = 0; i < 8; i++) {
      final a = i * (math.pi / 4);
      final ray = Path()
        ..moveTo(sun.dx, sun.dy)
        ..lineTo(sun.dx + math.cos(a - 0.12) * 190, sun.dy + math.sin(a - 0.12) * 190)
        ..lineTo(sun.dx + math.cos(a + 0.12) * 190, sun.dy + math.sin(a + 0.12) * 190)
        ..close();
      canvas.drawPath(ray, rayPaint);
    }
    canvas.drawCircle(
      sun,
      104,
      Paint()
        ..shader = RadialGradient(
          colors: <Color>[
            const Color(0xFFFFE66D).withValues(alpha: 0.72),
            const Color(0xFFFFB703).withValues(alpha: 0.22),
            const Color(0xFFFFE66D).withValues(alpha: 0),
          ],
          stops: const <double>[0, 0.45, 1],
        ).createShader(Rect.fromCircle(center: sun, radius: 104)),
    );
    canvas.drawCircle(
      sun,
      26,
      Paint()..color = const Color(0xFFFFF3B0).withValues(alpha: 0.90),
    );

    // Subtle palm-frond silhouette curving in from top-right corner.
    final frondPaint = Paint()..color = const Color(0xFF135E4B).withValues(alpha: 0.20);
    for (var i = 0; i < 5; i++) {
      final angle = 1.7 + i * 0.24;
      final tip = Offset(
        size.width + 10 + math.cos(angle) * 125,
        -10 + math.sin(angle) * 125,
      );
      final frond = Path()
        ..moveTo(size.width + 10, -10)
        ..quadraticBezierTo(
          (size.width + tip.dx) * 0.5 - 12,
          tip.dy * 0.5 + 14,
          tip.dx,
          tip.dy,
        )
        ..quadraticBezierTo(
          (size.width + tip.dx) * 0.5 + 10,
          tip.dy * 0.5 - 10,
          size.width + 10,
          -10,
        )
        ..close();
      canvas.drawPath(frond, frondPaint);
    }

    // Coastal turquoise sea horizon band.
    final seaTop = size.height * 0.79;
    canvas.drawRect(
      Rect.fromLTWH(0, seaTop, size.width, size.height - seaTop),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[Color(0x6600B4D8), Color(0x770077B6)],
        ).createShader(Rect.fromLTWH(0, seaTop, size.width, size.height - seaTop)),
    );
  }

  void _paintPubScene(Canvas canvas, Size size) {
    // Cozy warm fireplace amber glow rising from bottom center.
    final fire = Offset(size.width * 0.5, size.height * 0.96);
    canvas.drawCircle(
      fire,
      size.width * 0.72,
      Paint()
        ..shader = RadialGradient(
          colors: <Color>[
            const Color(0x38FF9F1C),
            const Color(0x18E07A2B),
            const Color(0x00FF9F1C),
          ],
          stops: const <double>[0, 0.45, 1],
        ).createShader(Rect.fromCircle(center: fire, radius: size.width * 0.72)),
    );
    // Warm overhead Edison festoon string-light wire & soft amber light cones.
    final wire = Path()
      ..moveTo(0, 18)
      ..quadraticBezierTo(size.width * 0.25, 48, size.width * 0.5, 22)
      ..quadraticBezierTo(size.width * 0.75, 48, size.width, 18);
    canvas.drawPath(
      wire,
      Paint()
        ..color = skin.shapeA.withValues(alpha: 0.48)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
    final bulbCore = Paint()..color = const Color(0xFFFFEEB3).withValues(alpha: 0.92);
    for (var i = 1; i <= 7; i++) {
      final t = i / 8.0;
      final x = size.width * t;
      final localT = (t <= 0.5 ? t * 2 : (t - 0.5) * 2) - 0.5;
      final arcY = 20 + (1 - localT * localT * 4).clamp(0.0, 1.0) * 19;
      final bulb = Offset(x, arcY + 4);
      canvas.drawCircle(
        bulb,
        30,
        Paint()
          ..shader = RadialGradient(
            colors: <Color>[
              const Color(0x4CFFCC66),
              const Color(0x00FFC857),
            ],
          ).createShader(Rect.fromCircle(center: bulb, radius: 30)),
      );
      canvas.drawCircle(bulb, 4.4, bulbCore);
    }
  }

  void _paintRetroScene(Canvas canvas, Size size) {
    // Classic diagonal 5-color Kodak/Polaroid rainbow stripe behind the sheet.
    const stripes = <Color>[
      Color(0xFFE63946),
      Color(0xFFF4A261),
      Color(0xFFE9C46A),
      Color(0xFF2A9D8F),
      Color(0xFF457B9D),
    ];
    canvas.save();
    canvas.translate(size.width * 0.5, size.height * 0.52);
    canvas.rotate(-0.42);
    final diagLen = size.width + size.height;
    for (var i = 0; i < stripes.length; i++) {
      canvas.drawRect(
        Rect.fromLTWH(-diagLen * 0.5, -40.0 + i * 16.0, diagLen, 16.0),
        Paint()..color = stripes[i].withValues(alpha: 0.14),
      );
    }
    canvas.restore();
    // Subtle vintage film-strip sprocket holes down left and right edges.
    final sprocketPaint = Paint()..color = skin.shapeA.withValues(alpha: 0.16);
    for (var y = 26.0; y < size.height; y += 44.0) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(6, y, 10, 16),
          const Radius.circular(2.5),
        ),
        sprocketPaint,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(size.width - 16, y, 10, 16),
          const Radius.circular(2.5),
        ),
        sprocketPaint,
      );
    }
    // Crisp analog viewfinder corner ticks.
    final tick = Paint()
      ..color = skin.shapeA.withValues(alpha: 0.30)
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.square;
    const m = 24.0;
    const len = 18.0;
    canvas.drawLine(const Offset(m, m), const Offset(m + len, m), tick);
    canvas.drawLine(const Offset(m, m), const Offset(m, m + len), tick);
    canvas.drawLine(
      Offset(size.width - m, m),
      Offset(size.width - m - len, m),
      tick,
    );
    canvas.drawLine(
      Offset(size.width - m, m),
      Offset(size.width - m, m + len),
      tick,
    );
    canvas.drawLine(
      Offset(m, size.height - m),
      Offset(m + len, size.height - m),
      tick,
    );
    canvas.drawLine(
      Offset(m, size.height - m),
      Offset(m, size.height - m - len),
      tick,
    );
    canvas.drawLine(
      Offset(size.width - m, size.height - m),
      Offset(size.width - m - len, size.height - m),
      tick,
    );
    canvas.drawLine(
      Offset(size.width - m, size.height - m),
      Offset(size.width - m, size.height - m - len),
      tick,
    );
  }

  @override
  bool shouldRepaint(covariant _StaticThemeScenePainter oldDelegate) =>
      oldDelegate.skin != skin ||
      oldDelegate.roomTheme != roomTheme ||
      oldDelegate.themeBg != themeBg ||
      oldDelegate.dark != dark ||
      oldDelegate.paper != paper;
}

/// Lightweight animated particles driven directly by `repaint: animation`.
class _AnimatedThemeParticlesPainter extends CustomPainter {
  _AnimatedThemeParticlesPainter({
    required this.animation,
    required this.skin,
    required this.roomTheme,
    required this.dark,
    required this.enhanced,
    required this.staticMode,
  }) : super(repaint: animation);

  final Animation<double> animation;
  final GameModeSkin skin;
  final RoomThemeId roomTheme;
  final bool dark;
  final bool enhanced;
  final bool staticMode;

  static const int _shapeCount = 26;
  static final List<_BackdropShapeSpec> _shapes = _buildShapes();

  static List<_BackdropShapeSpec> _buildShapes() {
    final random = math.Random(27);
    return List<_BackdropShapeSpec>.generate(_shapeCount, (i) {
      final depth = 0.45 + (i % 3) * 0.28;
      return _BackdropShapeSpec(
        x: random.nextDouble(),
        y: random.nextDouble(),
        kind: i % 4,
        phase: random.nextDouble() * math.pi * 2,
        scale: (0.65 + random.nextDouble() * 0.75) * (0.72 + depth * 0.4),
        baseAngle: (random.nextDouble() - 0.5) * 0.7,
        even: i.isEven,
        depth: depth,
      );
    }, growable: false);
  }

  // Reused paints to avoid GC churn every frame.
  final Paint _fill = Paint();
  final Paint _stroke = Paint()..style = PaintingStyle.stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final progress = staticMode ? 1.0 : animation.value;
    final hasRoomTheme = !roomTheme.isClassic;
    final isSnow = roomTheme == RoomThemeId.winterChristmas;
    final isPub = roomTheme == RoomThemeId.pubKroeg;
    final isHalloween = roomTheme == RoomThemeId.spookyHalloween;
    final isSummer = roomTheme == RoomThemeId.summerVibes;

    // Animated ocean foam waves on Summer Vibes.
    if (isSummer) {
      final waveColor = Colors.white.withValues(alpha: enhanced ? 0.40 : 0.24);
      _stroke
        ..color = waveColor
        ..strokeWidth = 2.8
        ..strokeCap = StrokeCap.round;
      for (var row = 0; row < 2; row++) {
        final baseY = size.height * (0.81 + row * 0.065);
        final shift = progress * 96.0 * (row.isEven ? 1 : -1);
        final path = Path();
        for (var x = -96.0; x <= size.width + 96.0; x += 48.0) {
          final px = x + (shift % 96.0);
          if (x == -96.0) {
            path.moveTo(px, baseY);
          } else {
            path.quadraticBezierTo(px - 24, baseY - 8, px, baseY);
          }
        }
        canvas.drawPath(path, _stroke);
      }
    }

    final count = enhanced ? _shapeCount : 16;
    for (var i = 0; i < count; i++) {
      final shape = _shapes[i];
      final drift = math.sin(progress * math.pi * 2 + shape.phase);
      final rise = math.cos(progress * math.pi * 2 + shape.phase);

      final fallTravel = isSnow
          ? (shape.y + progress * (0.55 + shape.depth * 0.45)) % 1.0
          : (isPub
                ? (shape.y - progress * (0.40 + shape.depth * 0.35) + 2.0) %
                      1.0
                : (isHalloween && shape.kind == 1
                      ? shape.y * 0.48
                      : (shape.y + progress * (enhanced ? 0.26 : 0.04)) % 1.0));
      final horizTravel = isHalloween && shape.kind == 1
          ? (shape.x + progress) % 1.0
          : shape.x;

      final centre = Offset(
        (horizTravel * size.width + drift * (isSnow ? 24 * shape.depth : 14)) %
                (size.width + 60) -
            30,
        (fallTravel * (size.height + 60) + (isSnow ? 0 : rise * 12)) %
                (size.height + 60) -
            30,
      );

      final baseAlpha = hasRoomTheme
          ? (dark ? 0.28 : 0.32)
          : (dark ? 0.16 : 0.26);
      final color = (shape.even ? skin.shapeA : skin.shapeB).withValues(
        alpha: (baseAlpha * (0.65 + shape.depth * 0.45)).clamp(0.10, 0.52),
      );
      canvas.save();
      canvas.translate(centre.dx, centre.dy);
      canvas.rotate(
        shape.baseAngle +
            (isSnow || enhanced
                ? progress * math.pi * (shape.even ? 0.5 : -0.5)
                : 0.0),
      );

      switch (roomTheme) {
        case RoomThemeId.winterChristmas:
          if (shape.kind <= 1) {
            _snowflake(
              canvas,
              Colors.white.withValues(alpha: (0.28 + shape.depth * 0.34).clamp(0.2, 0.72)),
              (enhanced ? 9.0 : 7.5) * shape.scale,
            );
          } else if (shape.kind == 2) {
            _star(canvas, color, 8.5 * shape.scale);
          } else {
            _fill.color = Colors.white.withValues(alpha: 0.36 + shape.depth * 0.2);
            canvas.drawCircle(Offset.zero, 3.6 * shape.scale, _fill);
          }
        case RoomThemeId.cyberNeon:
          if (shape.kind == 0) {
            _neonTriangle(canvas, color, 15 * shape.scale);
          } else if (shape.kind == 1) {
            _neonDiamond(canvas, color, 13 * shape.scale);
          } else if (shape.kind == 2) {
            _star(canvas, color, 9 * shape.scale);
          } else {
            _fill.color = color;
            canvas.drawCircle(Offset.zero, 3.2 * shape.scale, _fill);
          }
        case RoomThemeId.midnightArcade:
          if (shape.kind == 0) {
            _arcadeCross(canvas, color, 13 * shape.scale);
          } else if (shape.kind == 1) {
            _focusRing(canvas, color, 15 * shape.scale);
          } else if (shape.kind == 2) {
            _star(canvas, color, 9 * shape.scale);
          } else {
            _fill.color = color;
            canvas.drawRect(
              Rect.fromCenter(
                center: Offset.zero,
                width: 6 * shape.scale,
                height: 6 * shape.scale,
              ),
              _fill,
            );
          }
        case RoomThemeId.spookyHalloween:
          if (shape.kind == 1) {
            final flap = 0.65 + 0.35 * math.sin(progress * math.pi * 8 + shape.phase);
            _batWing(canvas, color, 15 * shape.scale, flap);
          } else if (shape.kind == 0) {
            _star(canvas, color, 9 * shape.scale);
          } else if (shape.kind == 2) {
            _neonDiamond(canvas, color, 10 * shape.scale);
          } else {
            _fill.color = color;
            canvas.drawCircle(Offset.zero, 3.4 * shape.scale, _fill);
          }
        case RoomThemeId.summerVibes:
          if (shape.kind == 0) {
            _star(canvas, color, 9 * shape.scale);
          } else if (shape.kind == 1) {
            _stroke
              ..color = color
              ..strokeWidth = 2.0;
            canvas.drawCircle(Offset.zero, 9.5 * shape.scale, _stroke);
          } else {
            _fill.color = color;
            canvas.drawCircle(Offset.zero, 4.0 * shape.scale, _fill);
          }
        case RoomThemeId.pubKroeg:
          if (shape.kind == 0) {
            _stroke
              ..color = color
              ..strokeWidth = 2.0;
            canvas.drawCircle(Offset.zero, 10 * shape.scale, _stroke);
          } else if (shape.kind == 1) {
            _fill.color = const Color(0xFFFFD166).withValues(alpha: color.a * 0.72);
            canvas.drawCircle(Offset.zero, 5.2 * shape.scale, _fill);
          } else {
            _fill.color = color.withValues(alpha: color.a * 0.6);
            canvas.drawCircle(Offset.zero, 3.4 * shape.scale, _fill);
          }
        case RoomThemeId.retroPolaroid:
          if (shape.kind == 0) {
            _polaroid(canvas, color, 24 * shape.scale);
          } else if (shape.kind == 1) {
            _shutter(canvas, color, 14 * shape.scale);
          } else {
            _fill.color = color;
            canvas.drawCircle(Offset.zero, 3.2 * shape.scale, _fill);
          }
        case RoomThemeId.classicParty:
          _paintClassicShape(canvas, shape, color);
      }
      canvas.restore();
    }
  }

  void _paintClassicShape(Canvas canvas, _BackdropShapeSpec shape, Color color) {
    if (skin.id == 'zoom-out') {
      switch (shape.kind) {
        case 0:
          _magnifier(canvas, color, 16 * shape.scale);
        case 1:
          _focusRing(canvas, color, 18 * shape.scale);
        case 2:
          _shutter(canvas, color, 14 * shape.scale);
        default:
          _fill.color = color;
          canvas.drawCircle(Offset.zero, 3.5 * shape.scale, _fill);
      }
    } else if (skin.id == 'photo-sabotage') {
      switch (shape.kind) {
        case 0:
          _brush(canvas, color, 22 * shape.scale);
        case 1:
          _star(canvas, color, 10 * shape.scale);
        case 2:
          _polaroid(canvas, color, 20 * shape.scale);
        default:
          _fill.color = color;
          canvas.drawCircle(Offset.zero, 3.5 * shape.scale, _fill);
      }
    } else if (skin.id == 'caption-match') {
      switch (shape.kind) {
        case 0:
          _speechBubble(canvas, color, 24 * shape.scale);
        case 1:
          _quoteCard(canvas, color, 22 * shape.scale);
        case 2:
          _star(canvas, color, 10 * shape.scale);
        default:
          _fill.color = color;
          canvas.drawCircle(Offset.zero, 3.5 * shape.scale, _fill);
      }
    } else {
      switch (shape.kind) {
        case 0:
          _polaroid(canvas, color, 24 * shape.scale);
        case 1:
          _shutter(canvas, color, 16 * shape.scale);
        case 2:
          _star(canvas, color, 10 * shape.scale);
        default:
          _fill.color = color;
          canvas.drawCircle(Offset.zero, 3.5 * shape.scale, _fill);
      }
    }
  }

  void _snowflake(Canvas canvas, Color color, double r) {
    _stroke
      ..color = color
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 3; i++) {
      final a = i * math.pi / 3;
      final cx = math.cos(a);
      final sy = math.sin(a);
      final dx = cx * r;
      final dy = sy * r;
      canvas.drawLine(Offset(-dx, -dy), Offset(dx, dy), _stroke);
      // Tiny crystal branches on larger flakes.
      if (r >= 8.0) {
        for (final sign in const <double>[-1.0, 1.0]) {
          final bx = cx * r * 0.56 * sign;
          final by = sy * r * 0.56 * sign;
          final bl = r * 0.30;
          final a1 = a + 0.72;
          final a2 = a - 0.72;
          canvas.drawLine(
            Offset(bx, by),
            Offset(bx + math.cos(a1) * bl * sign, by + math.sin(a1) * bl * sign),
            _stroke,
          );
          canvas.drawLine(
            Offset(bx, by),
            Offset(bx + math.cos(a2) * bl * sign, by + math.sin(a2) * bl * sign),
            _stroke,
          );
        }
      }
    }
  }

  void _batWing(Canvas canvas, Color color, double size, double flap) {
    _fill.color = color;
    final wingY = -size * 0.52 * flap;
    final path = Path()
      ..moveTo(-size, 0)
      ..quadraticBezierTo(-size * 0.45, wingY, 0, -size * 0.08)
      ..quadraticBezierTo(size * 0.45, wingY, size, 0)
      ..quadraticBezierTo(size * 0.45, -size * 0.12, 0, size * 0.18)
      ..quadraticBezierTo(-size * 0.45, -size * 0.12, -size, 0)
      ..close();
    canvas.drawPath(path, _fill);
  }

  void _arcadeCross(Canvas canvas, Color color, double size) {
    _stroke
      ..color = color
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.square;
    canvas.drawLine(Offset(-size * 0.5, 0), Offset(size * 0.5, 0), _stroke);
    canvas.drawLine(Offset(0, -size * 0.5), Offset(0, size * 0.5), _stroke);
  }

  void _neonTriangle(Canvas canvas, Color color, double size) {
    final path = Path()
      ..moveTo(0, -size * 0.65)
      ..lineTo(size * 0.6, size * 0.48)
      ..lineTo(-size * 0.6, size * 0.48)
      ..close();
    _stroke
      ..color = color
      ..strokeWidth = 2.0
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, _stroke);
  }

  void _neonDiamond(Canvas canvas, Color color, double size) {
    final path = Path()
      ..moveTo(0, -size * 0.7)
      ..lineTo(size * 0.55, 0)
      ..lineTo(0, size * 0.7)
      ..lineTo(-size * 0.55, 0)
      ..close();
    _stroke
      ..color = color
      ..strokeWidth = 2.0;
    canvas.drawPath(path, _stroke);
  }

  void _polaroid(Canvas canvas, Color color, double size) {
    _fill.color = color;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: size, height: size * 1.18),
        const Radius.circular(3),
      ),
      _fill,
    );
    _fill.color = color.withValues(alpha: color.a * 0.55);
    canvas.drawRect(
      Rect.fromLTWH(-size * 0.36, -size * 0.38, size * 0.72, size * 0.58),
      _fill,
    );
  }

  void _shutter(Canvas canvas, Color color, double radius) {
    _stroke
      ..color = color
      ..strokeWidth = 2.0;
    canvas.drawCircle(Offset.zero, radius, _stroke);
    for (var i = 0; i < 6; i++) {
      final angle = i * math.pi / 3;
      canvas.drawLine(
        Offset(math.cos(angle) * radius * 0.36, math.sin(angle) * radius * 0.36),
        Offset(math.cos(angle + 0.35) * radius, math.sin(angle + 0.35) * radius),
        _stroke,
      );
    }
  }

  void _magnifier(Canvas canvas, Color color, double size) {
    _stroke
      ..color = color
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(Offset(-size * 0.18, -size * 0.18), size * 0.58, _stroke);
    canvas.drawLine(
      Offset(size * 0.25, size * 0.25),
      Offset(size * 0.72, size * 0.72),
      _stroke,
    );
  }

  void _focusRing(Canvas canvas, Color color, double size) {
    _stroke
      ..color = color
      ..strokeWidth = 2.0;
    canvas.drawCircle(Offset.zero, size * 0.62, _stroke);
    for (var i = 0; i < 4; i++) {
      final angle = i * math.pi / 2;
      canvas.drawLine(
        Offset(math.cos(angle) * size * 0.3, math.sin(angle) * size * 0.3),
        Offset(math.cos(angle) * size * 0.85, math.sin(angle) * size * 0.85),
        _stroke,
      );
    }
  }

  void _brush(Canvas canvas, Color color, double size) {
    _stroke
      ..color = color
      ..strokeWidth = 4.0
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(-size * 0.45, size * 0.55),
      Offset(size * 0.45, -size * 0.5),
      _stroke,
    );
    _stroke.strokeWidth = 1.8;
    canvas.drawLine(
      Offset(size * 0.45, -size * 0.5),
      Offset(size * 0.65, -size * 0.72),
      _stroke,
    );
    _fill.color = color;
    canvas.drawCircle(Offset(-size * 0.52, size * 0.7), size * 0.1, _fill);
  }

  void _speechBubble(Canvas canvas, Color color, double size) {
    _stroke
      ..color = color
      ..strokeWidth = 2.0
      ..strokeJoin = StrokeJoin.round;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset.zero,
          width: size * 1.15,
          height: size * 0.78,
        ),
        Radius.circular(size * 0.24),
      ),
      _stroke,
    );
    final tail = Path()
      ..moveTo(-size * 0.25, size * 0.39)
      ..lineTo(-size * 0.42, size * 0.65)
      ..lineTo(-size * 0.02, size * 0.39);
    canvas.drawPath(tail, _stroke);
  }

  void _quoteCard(Canvas canvas, Color color, double size) {
    _fill.color = color.withValues(alpha: color.a * 0.75);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset.zero,
          width: size * 1.1,
          height: size * 0.85,
        ),
        const Radius.circular(4),
      ),
      _fill,
    );
    _stroke
      ..color = color
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(-size * 0.32, -size * 0.12),
      Offset(size * 0.32, -size * 0.12),
      _stroke,
    );
    canvas.drawLine(
      Offset(-size * 0.32, size * 0.14),
      Offset(size * 0.16, size * 0.14),
      _stroke,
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
    _fill.color = color;
    canvas.drawPath(path, _fill);
  }

  @override
  bool shouldRepaint(covariant _AnimatedThemeParticlesPainter oldDelegate) =>
      oldDelegate.skin != skin ||
      oldDelegate.roomTheme != roomTheme ||
      oldDelegate.dark != dark ||
      oldDelegate.enhanced != enhanced ||
      oldDelegate.staticMode != staticMode;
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
