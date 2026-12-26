import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/models.dart';
import '../../core/theme/room_theme.dart';
import '../../core/theme/whotook_theme.dart';
import '../../l10n/l10n.dart';
import '../../state/match_coordinator.dart';
import '../../state/providers.dart';
import '../screens/advanced_settings_screen.dart';
import 'room_theme_picker.dart';
import 'soundboard_overlay.dart';

/// Symmetrical 3-column lobby bar for free shared room extras and connection
/// status: theme, soundboard, and local/online relay state.
class LobbyRoomBar extends ConsumerWidget {
  const LobbyRoomBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = WhoTookColors.of(context);
    final l10n = context.l10n;
    final state = ref.watch(matchStateProvider).value ?? const MatchUiState();
    final theme = RoomThemeId.fromWire(state.roomThemeId);
    final customTurn = ref.watch(appSettingsProvider).value?.customTurnUrl;
    final relayLabel = _relayLabel(
      l10n,
      state.connectionMode,
      hasCustomTurn: customTurn != null && customTurn.trim().isNotEmpty,
    );

    return Container(
      padding: const EdgeInsets.all(AppSpacing.s8),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(AppRadii.rCard),
        border: Border.all(color: colors.ink, width: 2.5),
        boxShadow: <BoxShadow>[
          BoxShadow(color: colors.shadow, offset: const Offset(0, 4)),
        ],
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Expanded(
              child: _ActionTile(
                icon: Icons.palette_outlined,
                label: l10n.lobbyThemeLabel,
                value: roomThemeLabel(l10n, theme),
                onTap: () => showRoomThemePicker(context),
              ),
            ),
            const SizedBox(width: AppSpacing.s8),
            Expanded(
              child: _ActionTile(
                icon: Icons.graphic_eq,
                label: l10n.lobbySoundboardLabel,
                value: l10n.lobbySoundboardOn,
                onTap: () => showSoundboardSheet(context),
              ),
            ),
            const SizedBox(width: AppSpacing.s8),
            Expanded(
              child: _ActionTile(
                icon: Icons.public,
                label: l10n.lobbyRelayLabel,
                value: relayLabel,
                onTap: () => unawaited(
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const AdvancedSettingsScreen(),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _relayLabel(
    AppLocalizations l10n,
    ConnectionMode? mode, {
    required bool hasCustomTurn,
  }) {
    if (hasCustomTurn) return l10n.relayStatusCustom;
    return switch (mode) {
      ConnectionMode.localLan => l10n.relayStatusLocal,
      ConnectionMode.webrtcP2p => l10n.relayStatusDirect,
      ConnectionMode.webrtcTurn => l10n.relayStatusRelay,
      ConnectionMode.offlineLoopback => l10n.relayStatusOffline,
      null => l10n.relayStatusLocal,
    };
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = WhoTookColors.of(context);
    return Semantics(
      button: true,
      label: '$label: $value',
      child: Material(
        color: colors.raised,
        borderRadius: BorderRadius.circular(AppRadii.rSm),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.s8,
                vertical: 7,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Icon(icon, size: 14, color: colors.accent),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: colors.ink3,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: colors.ink,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
