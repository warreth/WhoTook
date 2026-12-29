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

/// Compact, easy-to-scan connection & free relay summary sheet.
class ConnectionStatusSheet extends ConsumerWidget {
  const ConnectionStatusSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = WhoTookColors.of(context);
    final l10n = context.l10n;
    final state = ref.watch(matchStateProvider).value ?? const MatchUiState();
    final settings = ref.watch(appSettingsProvider).value ?? const AppSettings();
    final hasCustomTurn =
        settings.customTurnUrl != null &&
        settings.customTurnUrl!.trim().isNotEmpty;
    final notice = state.turnLimitNotice;
    final dailyLimit = notice?.dailyLimit ?? 3;
    final usedToday = notice?.usedToday ?? 0;
    final remainingToday = (dailyLimit - usedToday).clamp(0, dailyLimit);
    final mode = state.connectionMode;
    final isRelay = mode == ConnectionMode.webrtcTurn;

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
            Row(
              children: <Widget>[
                Icon(
                  isRelay
                      ? Icons.cloud_sync_rounded
                      : (mode == ConnectionMode.webrtcP2p
                            ? Icons.swap_horiz_rounded
                            : Icons.wifi_rounded),
                  size: 22,
                  color: isRelay ? const Color(0xFFD97706) : colors.positive,
                ),
                const SizedBox(width: AppSpacing.s8),
                Expanded(
                  child: Text(
                    hasCustomTurn
                        ? l10n.relayStatusCustom
                        : _modeTitle(l10n, mode),
                    style: const TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.s12),
            if (!hasCustomTurn)
              SurfaceCard(
                child: Column(
                  children: <Widget>[
                    Text(
                      '$remainingToday / $dailyLimit',
                      style: TextStyle(
                        fontFamily: 'JetBrainsMono',
                        fontSize: 38,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -1.0,
                        color: remainingToday == 0
                            ? colors.negative
                            : colors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.relayGamesLeftShort,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: colors.ink2,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.s12),
                    Divider(height: 1, color: colors.hairline),
                    const SizedBox(height: AppSpacing.s12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        Icon(
                          Icons.all_inclusive,
                          size: 18,
                          color: colors.positive,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            l10n.connectionWifiUnlimited,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: colors.ink,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              )
            else
              SurfaceCard(
                child: Text(
                  l10n.connectionCustomTurnNote,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13.5, color: colors.ink),
                ),
              ),
            const SizedBox(height: AppSpacing.s12),
            NoticeBanner(
              message: l10n.airplaneHotspotTip,
              icon: Icons.flight_rounded,
            ),
            const SizedBox(height: AppSpacing.s16),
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
