import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/whotook_theme.dart';
import '../../l10n/l10n.dart';
import '../../state/providers.dart';
import '../screens/advanced_settings_screen.dart';
import 'game_widgets.dart';
import 'report_issue_button.dart';

/// Explains a blocked online connection or free relay limit in plain language
/// with two free options: same Wi-Fi/hotspot or a self-hosted relay.
class FirewallPromptOverlay extends ConsumerWidget {
  const FirewallPromptOverlay({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final coordinator = ref.read(matchCoordinatorProvider);
    final show = ref.watch(
      matchStateProvider.select((s) => s.value?.firewallPrompt ?? false),
    );
    if (!show) return const SizedBox.shrink();
    final state = ref.watch(
      matchStateProvider.select(
        (s) => (
          s.value?.firewallRelayErrorCode,
          s.value?.turnLimitNotice,
        ),
      ),
    );
    final colors = WhoTookColors.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final l10n = context.l10n;
    final relayCode = state.$1 ?? state.$2?.reason;
    final dailyQuotaReached = relayCode == 'DAILY_TURN_LIMIT_REACHED';
    final globalQuotaReached = relayCode == 'GLOBAL_TURN_LIMIT_REACHED';
    final rateLimited = relayCode == 'rate_limited';
    final relayDown =
        relayCode == 'TURN_NOT_CONFIGURED' || relayCode == 'TURN_UNAVAILABLE';

    final title = dailyQuotaReached
        ? l10n.firewallQuotaTitle
        : globalQuotaReached
        ? l10n.firewallGlobalQuotaTitle
        : rateLimited
        ? l10n.firewallBusyTitle
        : relayDown
        ? l10n.firewallRelayDownTitle
        : l10n.firewallTitle;
    final subtitle = dailyQuotaReached
        ? l10n.firewallQuotaBody
        : globalQuotaReached
        ? l10n.firewallGlobalQuotaBody
        : rateLimited
        ? l10n.firewallBusyBody
        : relayDown
        ? l10n.firewallRelayDownBody
        : l10n.firewallBody;

    final retryAt = state.$2?.retryAtUtc;
    final resetTime =
        (dailyQuotaReached || globalQuotaReached || rateLimited) &&
                retryAt != null
            ? MaterialLocalizations.of(context).formatTimeOfDay(
                TimeOfDay.fromDateTime(retryAt.toLocal()),
                alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(
                  context,
                ),
              )
            : null;

    void dismiss() => coordinator.dismissFirewallPrompt();

    void openSelfHost() {
      dismiss();
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const AdvancedSettingsScreen()),
      );
    }

    return Positioned.fill(
      child: Stack(
        children: <Widget>[
          ModalBarrier(
            color: Colors.black.withValues(alpha: 0.62),
            dismissible: false,
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.s20),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Container(
                    padding: const EdgeInsets.all(AppSpacing.s20),
                    decoration: BoxDecoration(
                      color: colors.card,
                      borderRadius: BorderRadius.circular(AppRadii.rModal),
                      border: Border.all(color: colors.ink, width: 2.5),
                      boxShadow: <BoxShadow>[
                        BoxShadow(
                          color: dark ? Colors.black : colors.ink,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Container(
                              width: 44,
                              height: 44,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: (dailyQuotaReached ||
                                        globalQuotaReached ||
                                        rateLimited ||
                                        relayDown)
                                    ? colors.negative
                                    : GamePalette.gold,
                                borderRadius: BorderRadius.circular(
                                  AppRadii.rControl,
                                ),
                                border: Border.all(color: colors.ink, width: 2),
                              ),
                              child: Icon(
                                (dailyQuotaReached || globalQuotaReached)
                                    ? Icons.timer_off_outlined
                                    : rateLimited
                                    ? Icons.hourglass_empty
                                    : relayDown
                                    ? Icons.cloud_off
                                    : Icons.wifi_off_rounded,
                                size: 22,
                                color: (dailyQuotaReached ||
                                        globalQuotaReached ||
                                        rateLimited ||
                                        relayDown)
                                    ? WhoTookColors.onColor(colors.negative)
                                    : GamePalette.onGold,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.s12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    title,
                                    style: TextStyle(
                                      fontFamily: 'Fredoka',
                                      fontSize: 21,
                                      height: 1.12,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: -0.3,
                                      color: colors.ink,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    subtitle,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      height: 1.4,
                                      color: colors.ink2,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        if (resetTime != null) ...<Widget>[
                          const SizedBox(height: AppSpacing.s12),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.s12,
                              vertical: AppSpacing.s8,
                            ),
                            decoration: BoxDecoration(
                              color: colors.raised,
                              borderRadius: BorderRadius.circular(
                                AppRadii.rControl,
                              ),
                              border: Border.all(color: colors.hairline),
                            ),
                            child: Row(
                              children: <Widget>[
                                Icon(
                                  Icons.schedule,
                                  size: 16,
                                  color: colors.ink2,
                                ),
                                const SizedBox(width: AppSpacing.s8),
                                Expanded(
                                  child: Text(
                                    (dailyQuotaReached || globalQuotaReached)
                                        ? l10n.firewallQuotaReset(resetTime)
                                        : l10n.firewallBusyReset(resetTime),
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: colors.ink,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: AppSpacing.s16),
                        _OptionCard(
                          icon: Icons.wifi,
                          iconColor: dark
                              ? const Color(0xFF7AD7C7)
                              : GamePalette.teal,
                          iconBackground: GamePalette.teal.withValues(
                            alpha: dark ? 0.28 : 0.14,
                          ),
                          badgeLabel: l10n.firewallFreeBadge,
                          badgeBackground: GamePalette.teal,
                          badgeForeground: Colors.white,
                          title: l10n.firewallWifiCardTitle,
                          body: l10n.firewallWifiCardBody,
                          surfaceColor: colors.raised,
                          action: GameButton(
                            label: l10n.firewallWifiAction,
                            icon: Icons.refresh,
                            variant: GameButtonVariant.primary,
                            small: true,
                            fullWidth: true,
                            onPressed: () => coordinator.retryPendingJoin(),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.s12),
                        _OptionCard(
                          icon: Icons.dns_outlined,
                          iconColor: dark
                              ? GamePalette.gold
                              : GamePalette.goldInk,
                          iconBackground: GamePalette.gold.withValues(
                            alpha: dark ? 0.24 : 0.25,
                          ),
                          badgeLabel: l10n.firewallOptionalBadge,
                          badgeBackground: GamePalette.gold,
                          badgeForeground: GamePalette.onGold,
                          title: l10n.selfHostedRelay,
                          body: l10n.selfHostedRelayBody,
                          surfaceColor: Color.alphaBlend(
                            GamePalette.gold.withValues(
                              alpha: dark ? 0.10 : 0.14,
                            ),
                            colors.raised,
                          ),
                          action: GameButton(
                            label: l10n.firewallSelfHostAction,
                            icon: Icons.tune,
                            variant: GameButtonVariant.secondary,
                            small: true,
                            fullWidth: true,
                            onPressed: openSelfHost,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.s8),
                        Wrap(
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: AppSpacing.s8,
                          children: <Widget>[
                            TextButton(
                              onPressed: dismiss,
                              child: Text(l10n.close),
                            ),
                            const ReportIssueButton(
                              screenLabel: 'Connection prompt',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OptionCard extends StatelessWidget {
  const _OptionCard({
    required this.icon,
    required this.iconColor,
    required this.iconBackground,
    required this.badgeLabel,
    required this.badgeBackground,
    required this.badgeForeground,
    required this.title,
    required this.body,
    required this.surfaceColor,
    required this.action,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBackground;
  final String badgeLabel;
  final Color badgeBackground;
  final Color badgeForeground;
  final String title;
  final String body;
  final Color surfaceColor;
  final Widget action;

  @override
  Widget build(BuildContext context) {
    final colors = WhoTookColors.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.s12),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(AppRadii.rCard),
        border: Border.all(color: colors.hairline, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 30,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: iconBackground,
                  borderRadius: BorderRadius.circular(AppRadii.rSm),
                ),
                child: Icon(icon, size: 17, color: iconColor),
              ),
              const SizedBox(width: AppSpacing.s8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontFamily: 'Fredoka',
                    fontSize: 15.5,
                    fontWeight: FontWeight.w600,
                    color: colors.ink,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.s8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: badgeBackground,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  badgeLabel,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.4,
                    color: badgeForeground,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            body,
            style: TextStyle(
              fontSize: 13,
              height: 1.38,
              color: colors.ink2,
            ),
          ),
          const SizedBox(height: AppSpacing.s12),
          action,
        ],
      ),
    );
  }
}
