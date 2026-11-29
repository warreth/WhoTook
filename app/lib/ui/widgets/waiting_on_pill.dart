import 'package:flutter/material.dart';

import '../../core/theme/whotook_theme.dart';
import '../../l10n/l10n.dart';
import '../../state/match_coordinator.dart';

/// Shows which connected players still need to submit or vote once the local
/// player has already acted or after enough round time has passed.
class WaitingOnPill extends StatelessWidget {
  const WaitingOnPill({
    super.key,
    required this.state,
    required this.localDone,
    this.alwaysShow = false,
  });

  final MatchUiState state;
  final bool localDone;
  final bool alwaysShow;

  @override
  Widget build(BuildContext context) {
    final pendingIds = state.pendingPlayerIds;
    if (pendingIds.isEmpty) return const SizedBox.shrink();

    final totalMs = state.phaseDurationMs;
    final remainingMs = state.remainingMs;
    final elapsedMs = totalMs > 0 ? (totalMs - remainingMs).clamp(0, totalMs) : 0;
    final elapsedFraction = totalMs > 0 ? elapsedMs / totalMs : 0.0;
    final pastGrace =
        alwaysShow || localDone || elapsedFraction >= 0.35 || elapsedMs >= 4000;
    if (!pastGrace) return const SizedBox.shrink();

    final byId = <String, String>{
      for (final player in state.players) player.id: player.name,
    };
    final names = <String>[
      for (final id in pendingIds)
        if (byId[id] != null && byId[id]!.trim().isNotEmpty) byId[id]!.trim(),
    ];
    if (names.isEmpty) return const SizedBox.shrink();

    final colors = WhoTookColors.of(context);
    final l10n = context.l10n;
    final shown = names.length > 3
        ? '${names.take(3).join(', ')} +${names.length - 3}'
        : names.join(', ');

    return Semantics(
      liveRegion: true,
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: colors.raised,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: colors.hairline),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                Icons.hourglass_top_rounded,
                size: 13,
                color: colors.accent,
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  l10n.waitingOnPlayers(shown),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: colors.ink2,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
