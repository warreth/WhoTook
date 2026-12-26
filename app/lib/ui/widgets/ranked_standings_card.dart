import 'package:flutter/material.dart';

import '../../core/models/models.dart';
import '../../core/theme/whotook_theme.dart';
import '../../l10n/l10n.dart';
import '../../state/match_coordinator.dart';
import 'common.dart';
import 'game_widgets.dart';

/// Compact per-player round subtitle rendered inside [RankedStandingsCard].
class StandingDetail {
  const StandingDetail({required this.label, this.icon, this.color});

  final String label;
  final IconData? icon;
  final Color? color;
}

/// Crystal-clear ranked standings shown at the end of every round across all
/// modes. Sorted by total points descending so players always know who leads,
/// even when round deltas are all zero.
class RankedStandingsCard extends StatelessWidget {
  const RankedStandingsCard({
    super.key,
    required this.players,
    required this.scoreDeltas,
    required this.state,
    this.ownerId,
    this.details = const <String, StandingDetail>{},
  });

  final List<Player> players;
  final Map<String, int> scoreDeltas;
  final MatchUiState state;
  final String? ownerId;
  final Map<String, StandingDetail> details;

  @override
  Widget build(BuildContext context) {
    if (players.isEmpty) return const SizedBox.shrink();
    final colors = WhoTookColors.of(context);
    final l10n = context.l10n;
    final sorted = List<Player>.of(players)
      ..sort((a, b) {
        final byScore = b.score.compareTo(a.score);
        if (byScore != 0) return byScore;
        final da = scoreDeltas[a.id] ?? 0;
        final db = scoreDeltas[b.id] ?? 0;
        final byDelta = db.compareTo(da);
        if (byDelta != 0) return byDelta;
        return a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(AppRadii.rCard),
        border: Border.all(color: colors.ink, width: 2.5),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: colors.shadow,
            offset: const Offset(0, 4),
            blurRadius: 0,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.leaderboard_rounded, size: 15, color: colors.ink2),
              const SizedBox(width: 6),
              Text(
                l10n.roundStandingsTitle.toUpperCase(),
                style: TextStyle(
                  fontFamily: 'JetBrainsMono',
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.9,
                  color: colors.ink2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < sorted.length; i++) ...<Widget>[
            _StandingRow(
              rank: i + 1,
              player: sorted[i],
              delta: scoreDeltas[sorted[i].id] ?? 0,
              isLeader: i == 0 && sorted[i].score > 0,
              isLocal: sorted[i].id == state.localPlayerId,
              isOwner: ownerId != null && sorted[i].id == ownerId,
              avatarPhoto: state.safeAvatarPhoto(
                sorted[i].id,
                sorted[i].name,
              ),
              detail: details[sorted[i].id],
            ),
            if (i != sorted.length - 1) const SizedBox(height: 6),
          ],
        ],
      ),
    );
  }
}

class _StandingRow extends StatelessWidget {
  const _StandingRow({
    required this.rank,
    required this.player,
    required this.delta,
    required this.isLeader,
    required this.isLocal,
    required this.isOwner,
    required this.avatarPhoto,
    this.detail,
  });

  final int rank;
  final Player player;
  final int delta;
  final bool isLeader;
  final bool isLocal;
  final bool isOwner;
  final String? avatarPhoto;
  final StandingDetail? detail;

  @override
  Widget build(BuildContext context) {
    final colors = WhoTookColors.of(context);
    final l10n = context.l10n;
    final deltaText = delta > 0 ? '+$delta' : '$delta';
    final deltaColor = delta > 0
        ? colors.positive
        : delta < 0
        ? colors.negative
        : colors.raised;
    final deltaFg = delta == 0
        ? colors.ink2
        : WhoTookColors.onColor(deltaColor);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: isLeader
            ? GamePalette.gold.withValues(alpha: 0.22)
            : isLocal
            ? colors.raised
            : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isLeader
              ? GamePalette.goldDeep
              : isLocal
              ? colors.accent
              : colors.hairline,
          width: isLeader || isLocal ? 1.5 : 1,
        ),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 24,
            height: 24,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isLeader ? GamePalette.gold : colors.raised,
              shape: BoxShape.circle,
              border: Border.all(
                color: isLeader ? GamePalette.onGold : colors.hairline,
                width: 1.5,
              ),
            ),
            child: isLeader
                ? const Icon(
                    Icons.workspace_premium,
                    size: 14,
                    color: GamePalette.onGold,
                  )
                : Text(
                    '#$rank',
                    style: TextStyle(
                      fontFamily: 'JetBrainsMono',
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                      color: colors.ink2,
                    ),
                  ),
          ),
          const SizedBox(width: 8),
          PlayerAvatar(
            initial: player.name,
            avatar: player.avatar,
            photoBase64: avatarPhoto,
            isHost: player.isHost,
            size: 30,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Flexible(
                      child: Text(
                        player.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: colors.ink,
                        ),
                      ),
                    ),
                    if (isLocal) ...<Widget>[
                      const SizedBox(width: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: colors.accent.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          l10n.youTag,
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            color: colors.accent,
                          ),
                        ),
                      ),
                    ],
                    if (isOwner) ...<Widget>[
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.photo_camera,
                        size: 12,
                        color: GamePalette.goldDeep,
                      ),
                    ],
                  ],
                ),
                if (detail != null) ...<Widget>[
                  const SizedBox(height: 1),
                  Row(
                    children: <Widget>[
                      if (detail!.icon != null) ...<Widget>[
                        Icon(
                          detail!.icon,
                          size: 11,
                          color: detail!.color ?? colors.ink2,
                        ),
                        const SizedBox(width: 3),
                      ],
                      Flexible(
                        child: Text(
                          detail!.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: detail!.color ?? colors.ink2,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: deltaColor,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: delta == 0 ? colors.hairline : colors.ink,
                width: 1.2,
              ),
            ),
            child: Text(
              deltaText,
              style: tabularFigures(
                TextStyle(
                  fontFamily: 'JetBrainsMono',
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: deltaFg,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 42),
            child: Text(
              l10n.points(player.score),
              textAlign: TextAlign.right,
              style: tabularFigures(
                TextStyle(
                  fontFamily: 'JetBrainsMono',
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: colors.ink,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
