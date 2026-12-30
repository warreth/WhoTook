import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/audio/game_audio_service.dart';
import '../../core/storage/last_room_repository.dart';
import '../../l10n/l10n.dart';
import '../../core/theme/game_skin.dart';
import '../../core/theme/whotook_theme.dart';
import '../../state/match_coordinator.dart';
import '../../state/providers.dart';
import '../widgets/common.dart';
import '../widgets/audio_toggle_buttons.dart';
import '../widgets/game_background.dart';
import 'join_screen.dart';
import 'settings_screen.dart';
import 'setup/mode_setup_screen.dart';

/// The front door: one clear decision, host or join, and nothing else.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  LastRoom? _lastRoom;
  bool _rejoining = false;

  @override
  void initState() {
    super.initState();
    unawaited(_loadLastRoom());
  }

  Future<void> _loadLastRoom() async {
    final room = await ref.read(lastRoomRepositoryProvider).load();
    if (!mounted) return;
    setState(() => _lastRoom = room);
  }

  Future<void> _rejoin(LastRoom room) async {
    if (_rejoining) return;
    setState(() => _rejoining = true);
    final coordinator = ref.read(matchCoordinatorProvider);
    if (room.isHost && room.roomSecret.isNotEmpty) {
      await coordinator.resumeHostedRoom(room);
    } else {
      await coordinator.joinMatch(room.inviteUrl);
    }
    if (!mounted) return;
    setState(() => _rejoining = false);
  }

  Future<void> _forgetRoom() async {
    await ref.read(lastRoomRepositoryProvider).forget();
    if (!mounted) return;
    setState(() => _lastRoom = null);
  }

  @override
  Widget build(BuildContext context) {
    final colors = WhoTookColors.of(context);
    final l10n = context.l10n;
    final coordinator = ref.read(matchCoordinatorProvider);
    final state = ref.watch(matchStateProvider).value ?? coordinator.state;
    final size = MediaQuery.sizeOf(context);
    final wide = size.width >= 680 && size.height >= 420;
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    final actions = _HomeActions(
      state: state,
      showGuide: wide,
      lastRoom: _lastRoom,
      rejoining: _rejoining,
      onRejoin: _rejoin,
      onForgetRoom: () => unawaited(_forgetRoom()),
      onHost: () => Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => const ModeSetupScreen())),
      onJoin: () => Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => const JoinScreen())),
    );

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: GameBackdrop(
        mode: state.config.mode,
        lobby: true,
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: wide ? 960 : 720),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.s20,
                  AppSpacing.s8,
                  AppSpacing.s20,
                  AppSpacing.s12,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        const WhoTookLogo(size: 34),
                        const SizedBox(width: AppSpacing.s8),
                        Expanded(
                          child: Text(
                            'WhoTook',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: gameDisplay(
                              size: 24,
                              color: colors.ink,
                              letterSpacing: -0.8,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.s8),
                        const AudioToggleButtons(),
                        IconButton(
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const SettingsScreen(),
                            ),
                          ),
                          icon: const Icon(Icons.settings_outlined),
                          tooltip: l10n.settings,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.s8),
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          if (wide) {
                            return Center(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: <Widget>[
                                  Expanded(
                                    flex: 5,
                                    child: ConstrainedBox(
                                      constraints: const BoxConstraints(
                                        maxHeight: 540,
                                      ),
                                      child: const _Hero(),
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.s24),
                                  Expanded(
                                    flex: 4,
                                    child: SingleChildScrollView(child: actions),
                                  ),
                                ],
                              ),
                            );
                          }
                          if (constraints.maxHeight >= 600 && !largeText) {
                            return Column(
                              children: <Widget>[
                                const Expanded(child: _Hero()),
                                actions,
                              ],
                            );
                          }
                          // Short windows and large accessibility text scroll
                          // instead of squeezing the hero behind the buttons.
                          return SingleChildScrollView(
                            child: Column(
                              children: <Widget>[
                                SizedBox(
                                  height: largeText
                                      ? (constraints.maxWidth < 360 ? 520 : 460)
                                      : 350,
                                  child: const _Hero(),
                                ),
                                actions,
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HomeActions extends StatelessWidget {
  const _HomeActions({
    required this.state,
    required this.showGuide,
    required this.lastRoom,
    required this.rejoining,
    required this.onRejoin,
    required this.onForgetRoom,
    required this.onHost,
    required this.onJoin,
  });

  final MatchUiState state;
  final bool showGuide;
  final LastRoom? lastRoom;
  final bool rejoining;
  final ValueChanged<LastRoom> onRejoin;
  final VoidCallback onForgetRoom;
  final VoidCallback onHost;
  final VoidCallback onJoin;

  @override
  Widget build(BuildContext context) {
    final colors = WhoTookColors.of(context);
    final l10n = context.l10n;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (state.errorMessage != null) ...<Widget>[
          const SizedBox(height: AppSpacing.s8),
          NoticeBanner(
            message: state.errorMessage!,
            tone: StatusTone.warning,
            icon: Icons.error_outline,
          ),
        ],
        if (state.turnLimitNotice != null &&
            state.turnLimitNotice!.reason.isNotEmpty) ...<Widget>[
          const SizedBox(height: AppSpacing.s8),
          NoticeBanner(
            message: l10n.onlineRelayUsed,
            tone: StatusTone.warning,
            icon: Icons.wifi_tethering,
          ),
        ],
        const SizedBox(height: AppSpacing.s16),
        _BigAction(
          title: l10n.hostAGame,
          subtitle: l10n.hostAGameSubtitle,
          icon: Icons.groups_outlined,
          filled: true,
          onTap: onHost,
        ),
        const SizedBox(height: AppSpacing.s12),
        _BigAction(
          title: l10n.joinAGame,
          subtitle: l10n.joinAGameSubtitle,
          icon: Icons.qr_code_scanner,
          onTap: onJoin,
        ),
        if (lastRoom != null) ...<Widget>[
          const SizedBox(height: AppSpacing.s12),
          _RejoinCard(
            room: lastRoom!,
            busy: rejoining,
            onRejoin: () => onRejoin(lastRoom!),
            onForget: onForgetRoom,
          ),
        ],
        const SizedBox(height: AppSpacing.s12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const _EuFlagMark(width: 18, height: 12),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                l10n.homeFooter,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: colors.ink2),
              ),
            ),
          ],
        ),
        if (showGuide) ...<Widget>[
          const SizedBox(height: AppSpacing.s16),
          const _HowItPlaysCard(),
        ],
      ],
    );
  }
}

class _EuFlagMark extends StatelessWidget {
  const _EuFlagMark({required this.width, required this.height});

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      excludeSemantics: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(2),
        child: CustomPaint(
          size: Size(width, height),
          painter: const _EuFlagPainter(),
        ),
      ),
    );
  }
}

class _EuFlagPainter extends CustomPainter {
  const _EuFlagPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFF003399),
    );
    final cx = size.width / 2;
    final cy = size.height / 2;
    final ring = size.height * 0.34;
    final starPaint = Paint()..color = const Color(0xFFFFCC00);
    for (var i = 0; i < 12; i++) {
      final angle = -math.pi / 2 + i * (math.pi / 6);
      final sx = cx + math.cos(angle) * ring;
      final sy = cy + math.sin(angle) * ring;
      canvas.drawCircle(Offset(sx, sy), size.height * 0.055, starPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _EuFlagPainter oldDelegate) => false;
}

class _RejoinCard extends StatelessWidget {
  const _RejoinCard({
    required this.room,
    required this.busy,
    required this.onRejoin,
    required this.onForget,
  });

  final LastRoom room;
  final bool busy;
  final VoidCallback onRejoin;
  final VoidCallback onForget;

  @override
  Widget build(BuildContext context) {
    final colors = WhoTookColors.of(context);
    final l10n = context.l10n;
    return SurfaceCard(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.s12,
        AppSpacing.s8,
        AppSpacing.s8,
        AppSpacing.s8,
      ),
      child: Row(
        children: <Widget>[
          Icon(
            room.isHost ? Icons.replay_rounded : Icons.meeting_room_outlined,
            size: 20,
            color: colors.accent,
          ),
          const SizedBox(width: AppSpacing.s8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  room.isHost ? l10n.resumeHostedRoom : l10n.lastRoom,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  l10n.roomLabel(room.roomId),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11, color: colors.ink2),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: busy ? null : onRejoin,
            child: busy
                ? const SizedBox.square(
                    dimension: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(room.isHost ? l10n.resumeRoom : l10n.rejoin),
          ),
          IconButton(
            tooltip: l10n.forgetRoom,
            onPressed: busy ? null : onForget,
            icon: const Icon(Icons.close, size: 18),
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }
}

class _HowItPlaysCard extends StatelessWidget {
  const _HowItPlaysCard();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SurfaceCard(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.s16,
        AppSpacing.s12,
        AppSpacing.s16,
        AppSpacing.s8,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SectionLabel(l10n.howItPlays),
          _GuideRow(
            icon: Icons.casino_outlined,
            title: l10n.guideSetTable,
            body: l10n.guideSetTableBody,
          ),
          _GuideRow(
            icon: Icons.qr_code_scanner,
            title: l10n.guideScanIn,
            body: l10n.guideScanInBody,
          ),
          _GuideRow(
            icon: Icons.photo_library_outlined,
            title: l10n.guidePlay,
            body: l10n.guidePlayBody,
          ),
        ],
      ),
    );
  }
}

class _GuideRow extends StatelessWidget {
  const _GuideRow({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final colors = WhoTookColors.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 24,
            child: Icon(icon, size: 16, color: colors.accent),
          ),
          const SizedBox(width: AppSpacing.s8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  body,
                  style: TextStyle(
                    fontSize: 11,
                    height: 1.25,
                    color: colors.ink2,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero();

  static const List<String> _polaroids = <String>[
    'assets/samples/party-cat4.jpg',
    'assets/samples/party-dog.jpg',
    'assets/samples/party-dog2.jpg',
  ];

  @override
  Widget build(BuildContext context) {
    final colors = WhoTookColors.of(context);
    final l10n = context.l10n;
    final titleLines = l10n.heroTitle.split('\n');
    final firstLine = titleLines.first;
    final secondLine = titleLines.length > 1
        ? titleLines.sublist(1).join(' ')
        : '';

    return Container(
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(AppRadii.rModal),
        border: Border.all(color: colors.ink, width: 2.5),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: colors.shadow,
            offset: const Offset(0, 5),
            blurRadius: 0,
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxHeight < 370;
          final tall = constraints.maxHeight >= 460;
          final narrow = constraints.maxWidth < 310;
          final cardWidth = compact || narrow
              ? 96.0
              : (tall ? 142.0 : 122.0);
          final stageHeight = compact
              ? 132.0
              : (cardWidth * 1.38).clamp(150.0, 240.0);
          final headlineSize = compact ? 30.0 : (narrow ? 32.0 : 38.0);
          final spread = (constraints.maxWidth * (tall ? 0.27 : 0.25)).clamp(
            58.0,
            116.0,
          );

          return Padding(
            padding: EdgeInsets.all(compact ? AppSpacing.s16 : AppSpacing.s20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.s12,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: GameModeSkin.classic.accent,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: GameModeSkin.classic.onAccent,
                      width: 1.8,
                    ),
                  ),
                  child: Text(
                    l10n.heroFact,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: GameModeSkin.classic.onAccent,
                    ),
                  ),
                ),
                Expanded(
                  child: Center(
                    child: ExcludeSemantics(
                      child: SizedBox(
                        width: double.infinity,
                        height: stageHeight,
                        child: Stack(
                          alignment: Alignment.center,
                          clipBehavior: Clip.none,
                          children: <Widget>[
                            Transform.translate(
                              offset: Offset(-spread, compact ? 4 : 8),
                              child: Transform.rotate(
                                angle: -0.14,
                                child: _HeroPolaroid(
                                  asset: _polaroids[0],
                                  width: cardWidth * 0.88,
                                ),
                              ),
                            ),
                            Transform.translate(
                              offset: Offset(spread, compact ? 6 : 10),
                              child: Transform.rotate(
                                angle: 0.14,
                                child: _HeroPolaroid(
                                  asset: _polaroids[2],
                                  width: cardWidth * 0.88,
                                ),
                              ),
                            ),
                            Transform.translate(
                              offset: Offset(0, compact ? -4 : -6),
                              child: Transform.rotate(
                                angle: 0.03,
                                child: _HeroPolaroid(
                                  asset: _polaroids[1],
                                  width: cardWidth * 1.02,
                                  featured: true,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.s8),
                Text(
                  firstLine,
                  style: gameDisplay(
                    size: headlineSize,
                    height: 0.98,
                    color: colors.ink,
                    letterSpacing: -1.2,
                  ),
                ),
                if (secondLine.isNotEmpty)
                  Text(
                    secondLine,
                    style: gameDisplay(
                      size: headlineSize,
                      height: 1.02,
                      color: colors.accent,
                      letterSpacing: -1.2,
                    ),
                  ),
                const SizedBox(height: AppSpacing.s8),
                Text(
                  l10n.heroSubtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: compact ? 12.5 : 14,
                    height: 1.35,
                    color: colors.ink2,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _HeroPolaroid extends StatelessWidget {
  const _HeroPolaroid({
    required this.asset,
    required this.width,
    this.featured = false,
  });

  final String asset;
  final double width;
  final bool featured;

  @override
  Widget build(BuildContext context) {
    final colors = WhoTookColors.of(context);
    return Container(
      width: width,
      padding: const EdgeInsets.fromLTRB(5, 5, 5, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: const Color(0xFF1F1B16),
          width: featured ? 2.5 : 2,
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: colors.shadow,
            offset: Offset(0, featured ? 4 : 3),
            blurRadius: 0,
          ),
        ],
      ),
      child: AspectRatio(
        aspectRatio: 1,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: Image.asset(
            asset,
            fit: BoxFit.cover,
            alignment: Alignment.topCenter,
          ),
        ),
      ),
    );
  }
}

class _BigAction extends StatelessWidget {
  const _BigAction({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
    this.filled = false,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final colors = WhoTookColors.of(context);
    final foreground = filled ? colors.onAccent : colors.ink;
    final secondary = filled
        ? colors.onAccent.withValues(alpha: 0.78)
        : colors.ink2;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadii.rCard),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: colors.shadow,
            blurRadius: 0,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: filled ? colors.accent : colors.card,
        borderRadius: BorderRadius.circular(AppRadii.rCard),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            unawaited(GameHaptics.instance.selection());
            unawaited(GameAudioService.instance.tap());
            onTap();
          },
          child: Container(
            constraints: const BoxConstraints(minHeight: 68),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.s16,
              vertical: AppSpacing.s8,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadii.rCard),
              border: Border.all(
                color: colors.ink,
                width: 2,
              ),
            ),
            child: Row(
              children: <Widget>[
                Icon(icon, size: 24, color: foreground),
                const SizedBox(width: AppSpacing.s12),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        title,
                        style: gameDisplay(
                          size: 19,
                          color: foreground,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: secondary),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right,
                  size: 20,
                  color: filled
                      ? colors.onAccent.withValues(alpha: 0.7)
                      : colors.ink3,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
