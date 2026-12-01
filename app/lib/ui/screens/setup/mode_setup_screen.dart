import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n.dart';
import '../../../state/providers.dart';
import '../../widgets/mode_picker.dart';
import 'rounds_setup_screen.dart';
import 'setup_scaffold.dart';

class ModeSetupScreen extends ConsumerWidget {
  const ModeSetupScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final coordinator = ref.read(matchCoordinatorProvider);
    final state = ref.watch(matchStateProvider).value ?? coordinator.state;
    final l10n = context.l10n;
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    return SetupScaffold(
      step: 1,
      title: l10n.chooseGame,
      subtitle: l10n.chooseGameSubtitle,
      primaryLabel: l10n.nextRounds,
      fitViewport: textScale <= 1.3,
      onPrimary: () => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const RoundsSetupScreen()),
      ),
      child: ModePicker(
        mode: state.config.mode,
        onSelect: (mode) => unawaited(coordinator.setMode(mode)),
        selectedMixedModes: state.config.activeMixedModes,
        onMixedModesChanged: (modes) =>
            unawaited(coordinator.setMixedModes(modes)),
        fitViewport: textScale <= 1.3,
      ),
    );
  }
}
