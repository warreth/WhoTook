import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/audio/game_audio_service.dart';
import '../../core/models/models.dart';
import '../../core/theme/room_theme.dart';
import '../../core/theme/whotook_theme.dart';
import '../../l10n/l10n.dart';
import '../../state/providers.dart';
import 'game_widgets.dart';

Future<void> showRoomThemePicker(BuildContext context) {
  final container = ProviderScope.containerOf(context, listen: false);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    barrierColor: Colors.black.withValues(alpha: 0.24),
    backgroundColor: Colors.transparent,
    builder: (_) => UncontrolledProviderScope(
      container: container,
      child: const RoomThemePickerSheet(),
    ),
  );
}

class RoomThemePickerSheet extends ConsumerStatefulWidget {
  const RoomThemePickerSheet({super.key});

  @override
  ConsumerState<RoomThemePickerSheet> createState() =>
      _RoomThemePickerSheetState();
}

class _RoomThemePickerSheetState extends ConsumerState<RoomThemePickerSheet> {
  RoomThemeId? _preview;
  bool _applied = false;
  bool _inspectingFullScreen = false;
  late final RoomThemePreview _previewNotifier;

  @override
  void initState() {
    super.initState();
    _previewNotifier = ref.read(roomThemePreviewProvider.notifier);
  }

  @override
  void dispose() {
    if (!_applied) {
      // Closing the sheet without applying always puts the room back on its
      // real theme, deferred cleanly so teardown never mutates providers
      // during a widget tree rebuild/unmount.
      final notifier = _previewNotifier;
      Future<void>.microtask(() {
        try {
          notifier.set(null);
        } on Object {
          // Container may already be disposed during test teardown.
        }
      });
    }
    super.dispose();
  }

  void _showPreview(RoomThemeId theme) {
    unawaited(GameAudioService.instance.tap());
    _previewNotifier.set(theme);
    setState(() => _preview = theme);
  }

  Future<void> _revert() async {
    _previewNotifier.set(null);
    if (mounted) {
      setState(() {
        _preview = null;
        _inspectingFullScreen = false;
      });
    }
  }

  Future<void> _apply(RoomThemeId theme) async {
    final coordinator = ref.read(matchCoordinatorProvider);
    _applied = true;
    _previewNotifier.set(null);
    await coordinator.setRoomTheme(theme);
    if (!mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(context.l10n.roomThemeApplied)));
  }

  @override
  Widget build(BuildContext context) {
    final colors = WhoTookColors.of(context);
    final l10n = context.l10n;
    final coordinator = ref.read(matchCoordinatorProvider);
    final state = ref.watch(matchStateProvider).value ?? coordinator.state;
    final selected = RoomThemeId.fromWire(state.roomThemeId);
    final preview = _preview;
    final canEdit = state.isHosting || state.roomId == null;

    ref.listen(matchStateProvider, (previous, next) {
      final value = next.value;
      if (_preview == null || value == null) return;
      if (value.roomId != null && value.phase != RoundPhase.lobby) {
        unawaited(_revert());
        if (mounted) Navigator.of(context).maybePop();
      }
    });

    if (preview != null && _inspectingFullScreen) {
      return _FullscreenPreviewDock(
        theme: preview,
        onShowList: () => setState(() => _inspectingFullScreen = false),
        onApply: () => _apply(preview),
      );
    }

    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(
          AppSpacing.s12,
          0,
          AppSpacing.s12,
          AppSpacing.s12,
        ),
        decoration: BoxDecoration(
          color: colors.card,
          borderRadius: BorderRadius.circular(AppRadii.rModal),
          border: Border.all(color: colors.ink, width: 2.5),
          boxShadow: <BoxShadow>[
            BoxShadow(color: colors.shadow, offset: const Offset(0, 5)),
          ],
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.9,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(AppSpacing.s20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              l10n.roomThemePickerTitle,
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.5,
                                color: colors.ink,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: l10n.close,
                            onPressed: () => Navigator.of(context).pop(),
                            icon: const Icon(Icons.close, size: 22),
                          ),
                        ],
                      ),
                      Text(
                        l10n.roomThemePickerBody,
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.4,
                          color: colors.ink2,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.s8),
                      Text(
                        canEdit
                            ? l10n.roomThemePreviewHint
                            : l10n.roomThemeHostOnlyHint,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: canEdit ? colors.accent : colors.ink2,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.s12),
                      SizedBox(
                        height: 244,
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          clipBehavior: Clip.none,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              for (final theme
                                  in RoomThemeId.values) ...<Widget>[
                                _ThemePreviewCard(
                                  theme: theme,
                                  selected: theme == selected,
                                  previewing: theme == preview,
                                  onTap: canEdit
                                      ? () => _showPreview(theme)
                                      : () {},
                                ),
                                if (theme != RoomThemeId.values.last)
                                  const SizedBox(width: AppSpacing.s12),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (canEdit && preview != null)
                _PreviewBanner(
                  theme: preview,
                  onInspectFullScreen: () =>
                      setState(() => _inspectingFullScreen = true),
                  onApply: () => _apply(preview),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ThemePreviewCard extends StatelessWidget {
  const _ThemePreviewCard({
    required this.theme,
    required this.selected,
    required this.previewing,
    required this.onTap,
  });

  final RoomThemeId theme;
  final bool selected;
  final bool previewing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final brightness = theme.forcedBrightness ?? Theme.of(context).brightness;
    final palette = theme.palette(brightness);
    final active = previewing || selected;
    final shadow = brightness == Brightness.dark ? Colors.black : palette.ink;
    return Semantics(
      button: true,
      selected: active,
      label: [
        roomThemeLabel(l10n, theme),
        l10n.roomThemeFree,
        if (selected) l10n.roomThemeSelected,
      ].join(', '),
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          width: 178,
          decoration: BoxDecoration(
            color: palette.bg,
            borderRadius: BorderRadius.circular(AppRadii.rControl),
            border: Border.all(
              color: active ? palette.accent : palette.ink,
              width: active ? 3 : 2,
            ),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: shadow,
                offset: Offset(0, active ? 5 : 3),
                blurRadius: 0,
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    CustomPaint(
                      painter: _ThemePatternPainter(
                        theme: theme,
                        background: theme.backdropBase ?? palette.bg,
                        deep: theme.backdropDeep ?? palette.raised,
                        accent: palette.accent,
                        accent2: palette.accent2,
                        raised: palette.raised,
                      ),
                    ),
                    Positioned(
                      left: 12,
                      right: 12,
                      top: 26,
                      bottom: 22,
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: palette.card,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: palette.ink, width: 1.8),
                          boxShadow: <BoxShadow>[
                            BoxShadow(
                              color: shadow,
                              offset: const Offset(0, 3),
                              blurRadius: 0,
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Row(
                              children: <Widget>[
                                Container(
                                  width: 16,
                                  height: 16,
                                  decoration: BoxDecoration(
                                    color: palette.accent,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: palette.ink,
                                      width: 1.2,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 5),
                                Expanded(
                                  child: Container(
                                    height: 6,
                                    decoration: BoxDecoration(
                                      color: palette.ink,
                                      borderRadius: BorderRadius.circular(2),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Container(
                              height: 5,
                              width: 72,
                              decoration: BoxDecoration(
                                color: palette.ink2,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              height: 4,
                              width: 50,
                              decoration: BoxDecoration(
                                color: palette.raised,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                            const Spacer(),
                            Row(
                              children: <Widget>[
                                Expanded(
                                  child: Container(
                                    height: 14,
                                    decoration: BoxDecoration(
                                      color: palette.accent,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 5),
                                Expanded(
                                  child: Container(
                                    height: 14,
                                    decoration: BoxDecoration(
                                      color: palette.accent2,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      top: 7,
                      right: 7,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: active ? palette.accent : palette.card,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: palette.ink, width: 1.4),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Icon(
                              Icons.check,
                              size: 11,
                              color: active ? palette.onAccent : palette.ink,
                            ),
                            if (active) ...<Widget>[
                              const SizedBox(width: 3),
                              Text(
                                previewing
                                    ? l10n.roomThemePreviewBadge
                                    : l10n.roomThemeSelected,
                                style: TextStyle(
                                  fontFamily: 'JetBrainsMono',
                                  fontSize: 9,
                                  fontWeight: FontWeight.w800,
                                  color: palette.onAccent,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 9),
                decoration: BoxDecoration(
                  color: palette.card,
                  border: Border(
                    top: BorderSide(color: palette.ink, width: 1.8),
                  ),
                ),
                child: Row(
                  children: <Widget>[
                    Container(
                      width: 26,
                      height: 26,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: palette.raised,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: palette.hairline),
                      ),
                      child: Icon(theme.icon, size: 15, color: palette.accent),
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            roomThemeLabel(l10n, theme),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: palette.ink,
                            ),
                          ),
                          Text(
                            theme.isClassic
                                ? l10n.roomThemeFree
                                : roomThemeBlurb(l10n, theme),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10,
                              height: 1.25,
                              color: palette.ink2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ThemePatternPainter extends CustomPainter {
  const _ThemePatternPainter({
    required this.theme,
    required this.background,
    required this.deep,
    required this.accent,
    required this.accent2,
    required this.raised,
  });

  final RoomThemeId theme;
  final Color background;
  final Color deep;
  final Color accent;
  final Color accent2;
  final Color raised;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[background, deep],
        ).createShader(rect),
    );
    if (theme == RoomThemeId.midnightArcade) {
      final grid = Paint()
        ..color = accent.withValues(alpha: 0.30)
        ..strokeWidth = 1.1;
      final horizonY = size.height * 0.56;
      canvas.drawLine(Offset(0, horizonY), Offset(size.width, horizonY), grid);
      for (var y = horizonY; y < size.height; y += 13) {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
      }
      for (var x = 0.0; x < size.width; x += 22) {
        canvas.drawLine(
          Offset(size.width * 0.5 + (x - size.width * 0.5) * 0.38, horizonY),
          Offset(x, size.height),
          grid,
        );
      }
    } else if (theme == RoomThemeId.winterChristmas) {
      // Aurora wave + snowflakes + mini baubles.
      final aurora = Path()
        ..moveTo(0, size.height * 0.25)
        ..quadraticBezierTo(size.width * 0.5, size.height * 0.05, size.width, size.height * 0.28)
        ..lineTo(size.width, size.height * 0.44)
        ..quadraticBezierTo(size.width * 0.5, size.height * 0.22, 0, size.height * 0.42)
        ..close();
      canvas.drawPath(aurora, Paint()..color = const Color(0x4456C596));
      final snow = Paint()..color = Colors.white.withValues(alpha: 0.65);
      for (final pt in const <Offset>[
        Offset(0.18, 0.16),
        Offset(0.45, 0.26),
        Offset(0.76, 0.18),
        Offset(0.32, 0.62),
        Offset(0.84, 0.56),
      ]) {
        canvas.drawCircle(Offset(size.width * pt.dx, size.height * pt.dy), 2.8, snow);
      }
      canvas.drawCircle(Offset(size.width * 0.24, 14), 5, Paint()..color = accent);
      canvas.drawCircle(Offset(size.width * 0.52, 18), 5, Paint()..color = accent2);
      canvas.drawCircle(Offset(size.width * 0.78, 13), 5, Paint()..color = accent);
    } else if (theme == RoomThemeId.spookyHalloween) {
      final outer = Path()
        ..addOval(Rect.fromCircle(center: Offset(size.width * 0.78, size.height * 0.20), radius: 14));
      final inner = Path()
        ..addOval(Rect.fromCircle(center: Offset(size.width * 0.73, size.height * 0.16), radius: 12));
      canvas.drawPath(
        Path.combine(PathOperation.difference, outer, inner),
        Paint()..color = const Color(0xFFFFE599).withValues(alpha: 0.85),
      );
      final hill = Path()
        ..moveTo(0, size.height * 0.85)
        ..quadraticBezierTo(size.width * 0.5, size.height * 0.68, size.width, size.height * 0.84)
        ..lineTo(size.width, size.height)
        ..lineTo(0, size.height)
        ..close();
      canvas.drawPath(hill, Paint()..color = const Color(0xAA0A0412));
    } else if (theme == RoomThemeId.summerVibes) {
      canvas.drawCircle(
        Offset(size.width * 0.22, size.height * 0.20),
        19,
        Paint()..color = const Color(0xFFFFE66D).withValues(alpha: 0.85),
      );
      canvas.drawRect(
        Rect.fromLTWH(0, size.height * 0.76, size.width, size.height * 0.24),
        Paint()..color = accent2.withValues(alpha: 0.50),
      );
    } else if (theme == RoomThemeId.cyberNeon) {
      // Mini synthwave sun + horizon grid.
      final hy = size.height * 0.56;
      canvas.drawCircle(
        Offset(size.width * 0.5, hy - 8),
        26,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[const Color(0xFFFFE066), accent],
          ).createShader(Rect.fromCircle(center: Offset(size.width * 0.5, hy - 8), radius: 26)),
      );
      final beam = Paint()
        ..color = accent2.withValues(alpha: 0.35)
        ..strokeWidth = 1.2;
      canvas.drawLine(Offset(0, hy), Offset(size.width, hy), beam);
      for (var y = hy + 10; y < size.height; y += 10) {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), beam);
      }
    } else if (theme == RoomThemeId.pubKroeg) {
      final wire = Path()
        ..moveTo(0, 10)
        ..quadraticBezierTo(size.width * 0.5, 28, size.width, 10);
      canvas.drawPath(
        wire,
        Paint()
          ..color = accent.withValues(alpha: 0.55)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
      for (var i = 1; i <= 4; i++) {
        final x = size.width * (i / 5.0);
        canvas.drawCircle(Offset(x, 19), 5, Paint()..color = const Color(0x66FFD166));
        canvas.drawCircle(Offset(x, 19), 2.5, Paint()..color = const Color(0xFFFFEEB3));
      }
    } else {
      final sprocket = Paint()..color = accent.withValues(alpha: 0.22);
      for (var y = 10.0; y < size.height; y += 22) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(4, y, 6, 9), const Radius.circular(1.5)),
          sprocket,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(size.width - 10, y, 6, 9), const Radius.circular(1.5)),
          sprocket,
        );
      }
    }
    canvas.drawCircle(
      Offset(size.width * 0.82, size.height * 0.2),
      22,
      Paint()..color = accent.withValues(alpha: 0.28),
    );
    canvas.drawCircle(
      Offset(size.width * 0.18, size.height * 0.78),
      16,
      Paint()..color = accent2.withValues(alpha: 0.26),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, size.height - 8, size.width, 8),
      Paint()..color = raised,
    );
  }

  @override
  bool shouldRepaint(covariant _ThemePatternPainter oldDelegate) =>
      oldDelegate.theme != theme ||
      oldDelegate.background != background ||
      oldDelegate.deep != deep ||
      oldDelegate.accent != accent ||
      oldDelegate.accent2 != accent2 ||
      oldDelegate.raised != raised;
}

class _PreviewBanner extends StatelessWidget {
  const _PreviewBanner({
    required this.theme,
    required this.onInspectFullScreen,
    required this.onApply,
  });

  final RoomThemeId theme;
  final VoidCallback onInspectFullScreen;
  final VoidCallback onApply;

  @override
  Widget build(BuildContext context) {
    final colors = WhoTookColors.of(context);
    final l10n = context.l10n;
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.s16,
        AppSpacing.s12,
        AppSpacing.s16,
        AppSpacing.s16,
      ),
      decoration: BoxDecoration(
        color: colors.raised,
        border: Border(top: BorderSide(color: colors.ink, width: 2)),
        borderRadius: const BorderRadius.vertical(
          bottom: Radius.circular(AppRadii.rModal),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.visibility_outlined, size: 15, color: colors.ink2),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  l10n.roomThemePreviewing(roomThemeLabel(l10n, theme)),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: colors.ink,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.s8),
              OutlinedButton.icon(
                onPressed: onInspectFullScreen,
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  side: BorderSide(color: colors.ink, width: 1.5),
                ),
                icon: const Icon(Icons.open_in_full_rounded, size: 13),
                label: Text(
                  l10n.roomThemeInspectFull,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s8),
          GameButton(
            label: l10n.roomThemeApply,
            onPressed: onApply,
            fullWidth: true,
            icon: Icons.check,
          ),
        ],
      ),
    );
  }
}

class _FullscreenPreviewDock extends StatelessWidget {
  const _FullscreenPreviewDock({
    required this.theme,
    required this.onShowList,
    required this.onApply,
  });

  final RoomThemeId theme;
  final VoidCallback onShowList;
  final VoidCallback onApply;

  @override
  Widget build(BuildContext context) {
    final colors = WhoTookColors.of(context);
    final l10n = context.l10n;
    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(
          AppSpacing.s12,
          0,
          AppSpacing.s12,
          AppSpacing.s12,
        ),
        padding: const EdgeInsets.all(AppSpacing.s12),
        decoration: BoxDecoration(
          color: colors.card,
          borderRadius: BorderRadius.circular(AppRadii.rModal),
          border: Border.all(color: colors.ink, width: 2.5),
          boxShadow: <BoxShadow>[
            BoxShadow(color: colors.shadow, offset: const Offset(0, 5)),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(theme.icon, size: 18, color: colors.accent),
                const SizedBox(width: AppSpacing.s8),
                Expanded(
                  child: Text(
                    l10n.roomThemePreviewing(roomThemeLabel(l10n, theme)),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: colors.ink,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: onShowList,
                  icon: const Icon(Icons.view_carousel_outlined, size: 16),
                  label: Text(l10n.roomThemeShowList),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.s8),
            GameButton(
              label: l10n.roomThemeApply,
              onPressed: onApply,
              fullWidth: true,
              icon: Icons.check,
            ),
          ],
        ),
      ),
    );
  }
}
