import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/models.dart';
import '../../core/theme/whotook_theme.dart';
import '../../l10n/l10n.dart';
import '../../state/match_coordinator.dart';
import '../../state/providers.dart';
import '../screens/advanced_settings_screen.dart';
import 'common.dart';

Future<void> showConnectionStatusSheet(BuildContext context) {
  final container = ProviderScope.containerOf(context, listen: false);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => UncontrolledProviderScope(
      container: container,
      child: const ConnectionStatusSheet(),
    ),
  );
}

/// Shows room connection type, per-player Wi-Fi / P2P / TURN status, free
/// daily online relay allowance, and the offline airplane/hotspot tip.
class ConnectionStatusSheet extends ConsumerWidget {
  const ConnectionStatusSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = WhoTookColors.of(context);
    final l10n = context.l10n;
    final state = ref.watch(matchStateProvider).value ?? const MatchUiState();
    final settings = ref.watch(appSettingsProvider).value ?? const AppSettings();
    final hasCustomTurn =
        settings.customTurnUrl != null && settings.customTurnUrl!.trim().isNotEmpty;
    final notice = state.turnLimitNotice;
    final dailyLimit = notice?.dailyLimit ?? 3;
    final usedToday = notice?.usedToday ?? 0;
    final remainingToday = (dailyLimit - usedToday).clamp(0, dailyLimit);
    final mode = state.connectionMode;
    final isTurn = mode == ConnectionMode.webrtcTurn;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.s20,
          0,
          AppSpacing.s20,
          AppSpacing.s20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              l10n.connectionSheetTitle,
              style: const TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: AppSpacing.s8),
            SurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Icon(
                        isTurn
                            ? Icons.cloud_sync_rounded
                            : (mode == ConnectionMode.webrtcP2p
                                  ? Icons.swap_horiz_rounded
                                  : Icons.wifi_rounded),
                        size: 20,
                        color: isTurn
                            ? const Color(0xFFD97706)
                            : colors.positive,
                      ),
                      const SizedBox(width: AppSpacing.s8),
                      Expanded(
                        child: Text(
                          hasCustomTurn
                              ? l10n.relayStatusCustom
                              : _modeTitle(l10n, mode),
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: colors.ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.s8),
                  Text(
                    isTurn
                        ? l10n.connectionTurnWarning
                        : l10n.connectionLocalFastNote,
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.4,
                      color: colors.ink2,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.s12),
            SurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  SectionLabel(l10n.connectionAllowanceTitle),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          l10n.connectionWifiUnlimited,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: colors.ink,
                          ),
                        ),
                      ),
                      Icon(Icons.all_inclusive, size: 18, color: colors.positive),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.s8),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          hasCustomTurn
                              ? l10n.connectionCustomTurnNote
                              : l10n.connectionTurnRemaining(
                                  dailyLimit,
                                  remainingToday,
                                ),
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.35,
                            color: colors.ink2,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (state.players.isNotEmpty) ...<Widget>[
              const SizedBox(height: AppSpacing.s12),
              SurfaceCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    SectionLabel(l10n.connectionPlayersTitle),
                    for (final player in state.players)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: <Widget>[
                            Expanded(
                              child: Text(
                                player.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: colors.ink,
                                ),
                              ),
                            ),
                            _ConnectionBadge(
                              mode: player.isHost
                                  ? ConnectionMode.localLan
                                  : (state.playerConnections[player.id] ??
                                        mode ??
                                        ConnectionMode.localLan),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.s12),
            NoticeBanner(
              message: l10n.airplaneHotspotTip,
              icon: Icons.flight_rounded,
            ),
            const SizedBox(height: AppSpacing.s12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                PrimaryButton(
                  label: l10n.close,
                  onPressed: () => Navigator.of(context).pop(),
                ),
                const SizedBox(height: AppSpacing.s8),
                SecondaryButton(
                  label: l10n.advancedSettings,
                  onPressed: () {
                    Navigator.of(context).pop();
                    unawaited(
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const AdvancedSettingsScreen(),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _modeTitle(AppLocalizations l10n, ConnectionMode? mode) =>
      switch (mode) {
        ConnectionMode.localLan || null => l10n.relayStatusLocal,
        ConnectionMode.webrtcP2p => l10n.relayStatusDirect,
        ConnectionMode.webrtcTurn => l10n.relayStatusRelay,
        ConnectionMode.offlineLoopback => l10n.relayStatusOffline,
      };
}

class _ConnectionBadge extends StatelessWidget {
  const _ConnectionBadge({required this.mode});

  final ConnectionMode mode;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = WhoTookColors.of(context);
    final (label, color) = switch (mode) {
      ConnectionMode.localLan ||
      ConnectionMode.offlineLoopback => (l10n.badgeWifi, colors.positive),
      ConnectionMode.webrtcP2p => (l10n.badgeP2p, colors.accent),
      ConnectionMode.webrtcTurn => (l10n.badgeTurn, const Color(0xFFD97706)),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.55), width: 1.2),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }
}
