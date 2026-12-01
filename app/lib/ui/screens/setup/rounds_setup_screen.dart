import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/audio/game_audio_service.dart';
import '../../../core/models/models.dart';
import '../../../core/theme/whotook_theme.dart';
import '../../../l10n/l10n.dart';
import '../../../state/providers.dart';
import '../../widgets/common.dart';
import '../../widgets/game_widgets.dart';
import '../../widgets/mode_picker.dart';
import 'setup_scaffold.dart';
import 'speed_setup_screen.dart';

class RoundsSetupScreen extends ConsumerWidget {
  const RoundsSetupScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final coordinator = ref.read(matchCoordinatorProvider);
    final state = ref.watch(matchStateProvider).value ?? coordinator.state;
    final rounds = state.config.roundsK;
    final l10n = context.l10n;
    final colors = WhoTookColors.of(context);
    final showSpice =
        state.config.mode == GameMode.captionMatch ||
        (state.config.mode == GameMode.mixedParty &&
            state.config.activeMixedModes.contains(GameMode.captionMatch));
    final roundsGrid = GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: showSpice ? 10 : AppSpacing.s12,
      crossAxisSpacing: AppSpacing.s12,
      childAspectRatio: showSpice ? 1.36 : 1.12,
      children: <Widget>[
        for (final option in _RoundOptions.values)
          _RoundOption(
            option: option,
            blurb: option.blurb(l10n),
            selected: option.rounds == rounds,
            compact: showSpice,
            onTap: () {
              unawaited(GameHaptics.instance.selection());
              unawaited(coordinator.setRounds(option.rounds));
            },
          ),
      ],
    );
    return SetupScaffold(
      step: 2,
      title: l10n.howManyRounds,
      subtitle: l10n.roundsSubtitle,
      primaryLabel: l10n.nextPace,
      onPrimary: () => Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => const SpeedSetupScreen())),
      child: showSpice
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                roundsGrid,
                const SizedBox(height: AppSpacing.s16),
                SectionLabel(l10n.captionSpiceLabel),
                const SizedBox(height: AppSpacing.s4),
                Text(
                  l10n.captionSpiceHint,
                  style: TextStyle(fontSize: 12, color: colors.ink2),
                ),
                const SizedBox(height: AppSpacing.s8),
                CaptionSpicePicker(
                  selected: state.config.captionSpice,
                  onSelected: (spice) =>
                      unawaited(coordinator.setCaptionSpice(spice)),
                ),
              ],
            )
          : roundsGrid,
    );
  }
}

class _RoundOptions {
  const _RoundOptions(this.rounds);

  final int rounds;

  static const List<_RoundOptions> values = <_RoundOptions>[
    _RoundOptions(5),
    _RoundOptions(10),
    _RoundOptions(15),
    _RoundOptions(20),
  ];

  String blurb(AppLocalizations l10n) => switch (rounds) {
    5 => l10n.quickGame,
    10 => l10n.partySize,
    15 => l10n.longTable,
    _ => l10n.allNighter,
  };
}

class _RoundOption extends StatelessWidget {
  const _RoundOption({
    required this.option,
    required this.blurb,
    required this.selected,
    required this.onTap,
    this.compact = false,
  });

  final _RoundOptions option;
  final String blurb;
  final bool selected;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = WhoTookColors.of(context);
    final l10n = context.l10n;
    final ink = selected ? GamePalette.onGold : colors.ink;
    final ink2 = selected ? GamePalette.onGoldMuted : colors.ink2;
    return Semantics(
      selected: selected,
      button: true,
      label: '${l10n.roundsCount(option.rounds)}. $blurb.',
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadii.rCard),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: selected ? GamePalette.onGold : colors.ink,
              offset: const Offset(0, 4),
              blurRadius: 0,
            ),
          ],
        ),
        child: Material(
          color: selected ? GamePalette.gold : colors.card,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.rCard),
            side: BorderSide(color: ink, width: 2),
          ),
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: EdgeInsets.all(compact ? 10 : AppSpacing.s16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Align(
                    alignment: Alignment.topRight,
                    child: Icon(
                      selected ? Icons.check_circle : Icons.circle_outlined,
                      size: 18,
                      color: selected ? GamePalette.onGold : colors.ink3,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${option.rounds}',
                    style: tabularFigures(
                      TextStyle(
                        fontFamily: 'JetBrainsMono',
                        fontSize: compact ? 28 : 36,
                        fontWeight: FontWeight.w700,
                        height: 1,
                        color: ink,
                      ),
                    ),
                  ),
                  SizedBox(height: compact ? 1 : 3),
                  Text(
                    l10n.roundsUnit,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: compact ? 12.5 : 13.5,
                      fontWeight: FontWeight.w700,
                      color: ink,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    blurb,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11, color: ink2),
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
