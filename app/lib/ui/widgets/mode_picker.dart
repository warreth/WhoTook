import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/audio/game_audio_service.dart';
import '../../core/models/models.dart';
import '../../core/theme/game_skin.dart';
import '../../core/theme/whotook_theme.dart';
import '../../l10n/l10n.dart';
import 'common.dart';
import 'game_widgets.dart';

class ModeInfo {
  const ModeInfo({required this.icon});

  final IconData icon;
}

/// The four standalone party game modes included in Mixed Party.
const List<GameMode> individualGameModes = <GameMode>[
  GameMode.classic,
  GameMode.zoomOut,
  GameMode.makeItMeme,
  GameMode.photoSabotage,
];

/// All playable modes, including Mixed Party (used in Demo mode switcher).
const List<GameMode> playableGameModes = <GameMode>[
  ...individualGameModes,
  GameMode.mixedParty,
];

ModeInfo modeInfo(GameMode mode) => ModeInfo(
  icon: switch (mode) {
    GameMode.classic => Icons.photo_camera_outlined,
    GameMode.zoomOut => Icons.zoom_in,
    GameMode.makeItMeme => Icons.emoji_emotions_outlined,
    GameMode.photoSabotage => Icons.brush_outlined,
    GameMode.mixedParty => Icons.shuffle,
  },
);

String modeLabel(AppLocalizations l10n, GameMode mode) => switch (mode) {
  GameMode.classic => l10n.modeClassic,
  GameMode.zoomOut => l10n.modeZoomOut,
  GameMode.makeItMeme => l10n.modeMakeItMeme,
  GameMode.photoSabotage => l10n.modePhotoSabotage,
  GameMode.mixedParty => l10n.modeMixedParty,
};

String modeBlurb(AppLocalizations l10n, GameMode mode) => switch (mode) {
  GameMode.classic => l10n.modeClassicBlurb,
  GameMode.zoomOut => l10n.modeZoomOutBlurb,
  GameMode.makeItMeme => l10n.modeMakeItMemeBlurb,
  GameMode.photoSabotage => l10n.modePhotoSabotageBlurb,
  GameMode.mixedParty => l10n.modeMixedPartyBlurb,
};

/// Opens a Neo-Brutalist bottom sheet to toggle which individual modes join
/// Mixed Party, enforcing at least 2 selected modes.
Future<void> showMixedModesBottomSheet({
  required BuildContext context,
  required Set<GameMode> initialSelected,
  required ValueChanged<Set<GameMode>> onChanged,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) {
      return _MixedModesBottomSheet(
        initialSelected: initialSelected,
        onChanged: onChanged,
      );
    },
  );
}

class _MixedModesBottomSheet extends StatefulWidget {
  const _MixedModesBottomSheet({
    required this.initialSelected,
    required this.onChanged,
  });

  final Set<GameMode> initialSelected;
  final ValueChanged<Set<GameMode>> onChanged;

  @override
  State<_MixedModesBottomSheet> createState() => _MixedModesBottomSheetState();
}

class _MixedModesBottomSheetState extends State<_MixedModesBottomSheet> {
  late Set<GameMode> _selected = Set<GameMode>.of(widget.initialSelected);
  bool _showMinWarning = false;

  void _toggle(GameMode mode) {
    final next = Set<GameMode>.of(_selected);
    if (next.contains(mode)) {
      if (next.length <= 2) {
        unawaited(GameHaptics.instance.light());
        setState(() => _showMinWarning = true);
        return;
      }
      next.remove(mode);
    } else {
      unawaited(GameHaptics.instance.selection());
      unawaited(GameAudioService.instance.tap());
      next.add(mode);
    }
    setState(() {
      _selected = next;
      _showMinWarning = false;
    });
    widget.onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final colors = WhoTookColors.of(context);
    final l10n = context.l10n;
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    return Container(
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadii.rModal),
        ),
        border: Border(
          top: BorderSide(color: colors.ink, width: 2.5),
          left: BorderSide(color: colors.ink, width: 2.5),
          right: BorderSide(color: colors.ink, width: 2.5),
        ),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.s20,
          AppSpacing.s12,
          AppSpacing.s20,
          bottomInset + AppSpacing.s16,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colors.ink3.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.s12),
              Text(
                l10n.mixedModesSheetTitle,
                style: gameDisplay(
                  size: 24,
                  height: 1.08,
                  color: colors.ink,
                ),
              ),
              const SizedBox(height: AppSpacing.s4),
              Text(
                l10n.mixedModesSheetSubtitle,
                style: TextStyle(fontSize: 13, height: 1.35, color: colors.ink2),
              ),
              if (_showMinWarning) ...<Widget>[
                const SizedBox(height: AppSpacing.s8),
                NoticeBanner(
                  message: l10n.mixedModesMinimum,
                  icon: Icons.info_outline,
                  tone: StatusTone.warning,
                ),
              ],
              const SizedBox(height: AppSpacing.s12),
              for (var i = 0; i < individualGameModes.length; i++) ...<Widget>[
                if (i > 0) const SizedBox(height: AppSpacing.s8),
                _MixedModeToggleRow(
                  mode: individualGameModes[i],
                  selected: _selected.contains(individualGameModes[i]),
                  onTap: () => _toggle(individualGameModes[i]),
                ),
              ],
              const SizedBox(height: AppSpacing.s16),
              GameButton(
                label: l10n.done,
                fullWidth: true,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MixedModeToggleRow extends StatelessWidget {
  const _MixedModeToggleRow({
    required this.mode,
    required this.selected,
    required this.onTap,
  });

  final GameMode mode;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = WhoTookColors.of(context);
    final l10n = context.l10n;
    final label = modeLabel(l10n, mode);
    final blurb = modeBlurb(l10n, mode);
    final ink = selected ? GamePalette.onGold : colors.ink;
    final ink2 = selected ? GamePalette.onGoldMuted : colors.ink2;
    return Semantics(
      selected: selected,
      button: true,
      label: l10n.modeSemantic(label, blurb),
      child: Material(
        color: selected ? GamePalette.gold : colors.raised,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.rControl),
          side: BorderSide(color: ink, width: 2),
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.s12,
              vertical: 10,
            ),
            child: Row(
              children: <Widget>[
                Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected ? GamePalette.onGold : colors.card,
                    borderRadius: BorderRadius.circular(AppRadii.rSm),
                  ),
                  child: Icon(
                    modeInfo(mode).icon,
                    size: 18,
                    color: selected ? GamePalette.gold : colors.ink2,
                  ),
                ),
                const SizedBox(width: AppSpacing.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: ink,
                        ),
                      ),
                      Text(
                        blurb,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          height: 1.25,
                          color: ink2,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.s8),
                Icon(
                  selected ? Icons.check_circle : Icons.circle_outlined,
                  size: 20,
                  color: selected ? GamePalette.onGold : colors.ink3,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Host game-mode picker: symmetrical multi-select 2x2 grid of the four
/// individual modes. Pick 1 mode to play it solo, or pick 2+ to play Mixed
/// Party automatically (with a 2x Final Round!). A compact top status bar shows
/// the active mix or lets you toggle the default 3-mode Party Mix in one tap.
class ModePicker extends StatelessWidget {
  const ModePicker({
    super.key,
    required this.mode,
    required this.onSelect,
    this.selectedMixedModes = MatchConfig.defaultMixedModes,
    this.onMixedModesChanged,
    this.fitViewport = false,
  });

  final GameMode mode;
  final ValueChanged<GameMode> onSelect;
  final Set<GameMode> selectedMixedModes;
  final ValueChanged<Set<GameMode>>? onMixedModesChanged;
  final bool fitViewport;

  Set<GameMode> get _effectiveSelection {
    if (mode == GameMode.mixedParty) {
      final filtered = selectedMixedModes
          .where(individualGameModes.contains)
          .toSet();
      return filtered.length >= 2 ? filtered : MatchConfig.defaultMixedModes;
    }
    return <GameMode>{mode};
  }

  void _toggleMode(GameMode toggled) {
    final current = Set<GameMode>.of(_effectiveSelection);
    if (current.contains(toggled)) {
      if (current.length <= 1) {
        unawaited(GameHaptics.instance.light());
        return;
      }
      current.remove(toggled);
    } else {
      current.add(toggled);
    }
    unawaited(GameHaptics.instance.selection());
    unawaited(GameAudioService.instance.tap());
    if (current.length == 1) {
      onSelect(current.first);
    } else {
      onMixedModesChanged?.call(current);
      onSelect(GameMode.mixedParty);
    }
  }

  void _toggleDefaultMix() {
    unawaited(GameHaptics.instance.selection());
    unawaited(GameAudioService.instance.tap());
    if (mode == GameMode.mixedParty) {
      onSelect(GameMode.classic);
    } else {
      onMixedModesChanged?.call(MatchConfig.defaultMixedModes);
      onSelect(GameMode.mixedParty);
    }
  }

  @override
  Widget build(BuildContext context) {
    final selection = _effectiveSelection;
    final isMix = selection.length >= 2;
    final heroCard = _MixedPartyHeroCard(
      selected: isMix,
      activeCount: selection.length,
      totalCount: individualGameModes.length,
      onTap: _toggleDefaultMix,
      onCustomize: null,
    );

    return LayoutBuilder(
      builder: (context, outerConstraints) {
        if (fitViewport && outerConstraints.hasBoundedHeight) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              heroCard,
              const SizedBox(height: AppSpacing.s12),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) => Align(
                    alignment: Alignment.topCenter,
                    child: SizedBox(
                      height: math.min(constraints.maxHeight, 376.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          for (var row = 0; row < 2; row++) ...<Widget>[
                            if (row > 0) const SizedBox(height: AppSpacing.s12),
                            Expanded(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: <Widget>[
                                  Expanded(
                                    child: _ModeTile(
                                      mode: individualGameModes[row * 2],
                                      selected: selection.contains(
                                        individualGameModes[row * 2],
                                      ),
                                      compact: true,
                                      onTap: () => _toggleMode(
                                        individualGameModes[row * 2],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.s12),
                                  Expanded(
                                    child: _ModeTile(
                                      mode: individualGameModes[row * 2 + 1],
                                      selected: selection.contains(
                                        individualGameModes[row * 2 + 1],
                                      ),
                                      compact: true,
                                      onTap: () => _toggleMode(
                                        individualGameModes[row * 2 + 1],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        }

        final narrowGrid = outerConstraints.maxWidth < 320;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            heroCard,
            const SizedBox(height: 10),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: narrowGrid ? 1.12 : 1.44,
              children: <Widget>[
                for (final value in individualGameModes)
                  _ModeTile(
                    mode: value,
                    selected: selection.contains(value),
                    compact: true,
                    onTap: () => _toggleMode(value),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _MixedPartyHeroCard extends StatelessWidget {
  const _MixedPartyHeroCard({
    required this.selected,
    required this.activeCount,
    required this.totalCount,
    required this.onTap,
    this.onCustomize,
  });

  final bool selected;
  final int activeCount;
  final int totalCount;
  final VoidCallback onTap;
  final VoidCallback? onCustomize;

  @override
  Widget build(BuildContext context) {
    final colors = WhoTookColors.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final l10n = context.l10n;
    final label = selected
        ? modeLabel(l10n, GameMode.mixedParty)
        : l10n.modeQuickMixButton;
    final blurb = selected
        ? l10n.mixedPartyActiveBlurb(activeCount)
        : l10n.modeQuickMixBlurb;
    final bg = selected
        ? GamePalette.gold
        : Color.alphaBlend(
            GamePalette.gold.withValues(alpha: dark ? 0.16 : 0.28),
            colors.card,
          );
    final ink = selected ? GamePalette.onGold : colors.ink;
    final ink2 = selected ? GamePalette.onGoldMuted : colors.ink2;

    return Semantics(
      selected: selected,
      button: true,
      label: l10n.modeSemantic(label, blurb),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final narrow = constraints.maxWidth < 340;
          return Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadii.rCard),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: colors.shadow,
                  offset: const Offset(0, 5),
                  blurRadius: 0,
                ),
              ],
            ),
            child: Material(
              color: bg,
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadii.rCard),
                side: BorderSide(color: ink, width: 2.5),
              ),
              child: InkWell(
                onTap: onTap,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.s12,
                    vertical: 14,
                  ),
                  child: Row(
                    children: <Widget>[
                      Container(
                        width: 44,
                        height: 44,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: selected
                              ? GamePalette.onGold
                              : GamePalette.gold,
                          borderRadius: BorderRadius.circular(AppRadii.rControl),
                          border: Border.all(
                            color: GamePalette.onGold,
                            width: 1.5,
                          ),
                        ),
                        child: Icon(
                          Icons.shuffle_rounded,
                          size: 22,
                          color: selected
                              ? GamePalette.gold
                              : GamePalette.onGold,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.s12),
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Wrap(
                              spacing: 6,
                              runSpacing: 2,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: <Widget>[
                                Text(
                                  label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: gameDisplay(
                                    size: narrow ? 16 : 19,
                                    color: ink,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                blurb,
                                maxLines: 1,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  height: 1.2,
                                  color: ink2,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (onCustomize != null) ...<Widget>[
                        const SizedBox(width: AppSpacing.s8),
                        Material(
                          color: selected ? GamePalette.onGold : colors.raised,
                          borderRadius: BorderRadius.circular(999),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: onCustomize,
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: narrow ? 7 : 9,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: selected
                                      ? GamePalette.onGold
                                      : colors.hairline,
                                  width: 1.5,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  Icon(
                                    Icons.tune_rounded,
                                    size: 13,
                                    color: selected
                                        ? GamePalette.gold
                                        : colors.ink,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    narrow
                                        ? '$activeCount/$totalCount'
                                        : l10n.customizeMixedModes(
                                            activeCount,
                                            totalCount,
                                          ),
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: selected
                                          ? GamePalette.gold
                                          : colors.ink,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(width: 6),
                      Icon(
                        selected ? Icons.check_circle : Icons.circle_outlined,
                        size: 18,
                        color: selected ? GamePalette.onGold : colors.ink3,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// The individual modes a Mixed Party may include. Two must stay selected so
/// every round has a real alternative and the schedule never degrades to one
/// repeating mode.
class MixedModePicker extends StatelessWidget {
  const MixedModePicker({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  static const List<GameMode> modes = individualGameModes;

  final Set<GameMode> selected;
  final ValueChanged<Set<GameMode>> onChanged;

  void _toggle(BuildContext context, GameMode mode) {
    final next = Set<GameMode>.of(selected);
    if (next.contains(mode)) {
      if (next.length <= 2) {
        unawaited(GameHaptics.instance.light());
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(content: Text(context.l10n.mixedModesMinimum)),
          );
        return;
      }
      next.remove(mode);
    } else {
      unawaited(GameHaptics.instance.selection());
      unawaited(GameAudioService.instance.tap());
      next.add(mode);
    }
    onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth - AppSpacing.s8) / 2;
        return Wrap(
          spacing: AppSpacing.s8,
          runSpacing: AppSpacing.s8,
          children: <Widget>[
            for (final mode in modes)
              SizedBox(
                width: width,
                child: _MixedModeChip(
                  mode: mode,
                  selected: selected.contains(mode),
                  onTap: () => _toggle(context, mode),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _MixedModeChip extends StatelessWidget {
  const _MixedModeChip({
    required this.mode,
    required this.selected,
    required this.onTap,
  });

  final GameMode mode;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = WhoTookColors.of(context);
    final l10n = context.l10n;
    final label = modeLabel(l10n, mode);
    final ink = selected ? GamePalette.onGold : colors.ink;
    return Semantics(
      selected: selected,
      button: true,
      label: label,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadii.rControl),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: selected ? GamePalette.onGold : colors.shadow,
              offset: const Offset(0, 3),
              blurRadius: 0,
            ),
          ],
        ),
        child: Material(
          color: selected ? GamePalette.gold : colors.card,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.rControl),
            side: BorderSide(color: ink, width: 2),
          ),
          child: InkWell(
            onTap: onTap,
            child: SizedBox(
              height: 76,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 6,
                  vertical: AppSpacing.s8,
                ),
                child: Stack(
                  children: <Widget>[
                    Align(
                      alignment: Alignment.topLeft,
                      child: Icon(
                        modeInfo(mode).icon,
                        size: 17,
                        color: selected ? GamePalette.onGold : colors.ink2,
                      ),
                    ),
                    if (selected)
                      const Align(
                        alignment: Alignment.topRight,
                        child: Icon(
                          Icons.check_circle,
                          size: 14,
                          color: GamePalette.onGold,
                        ),
                      ),
                    Align(
                      alignment: Alignment.bottomLeft,
                      child: Text(
                        label,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          height: 1.15,
                          fontWeight: FontWeight.w700,
                          color: ink,
                        ),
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

class _ModeTile extends StatelessWidget {
  const _ModeTile({
    required this.mode,
    required this.selected,
    required this.onTap,
    this.compact = false,
  });

  final GameMode mode;
  final bool selected;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = WhoTookColors.of(context);
    final l10n = context.l10n;
    final info = modeInfo(mode);
    final label = modeLabel(l10n, mode);
    final blurb = modeBlurb(l10n, mode);
    final ink = selected ? GamePalette.onGold : colors.ink;
    final ink2 = selected ? GamePalette.onGoldMuted : colors.ink2;
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final blurbLines = textScale > 1.3 ? 1 : 2;
    final iconBoxSize = compact ? 28.0 : 32.0;
    final iconSize = compact ? 16.0 : 18.0;
    return Semantics(
      selected: selected,
      button: true,
      label: l10n.modeSemantic(label, blurb),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadii.rCard),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: selected ? GamePalette.onGold : colors.shadow,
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
              padding: EdgeInsets.all(compact ? 10 : AppSpacing.s12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Container(
                        width: iconBoxSize,
                        height: iconBoxSize,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: selected ? GamePalette.onGold : colors.raised,
                          borderRadius: BorderRadius.circular(AppRadii.rSm),
                        ),
                        child: Icon(
                          info.icon,
                          size: iconSize,
                          color: selected ? GamePalette.gold : colors.ink2,
                        ),
                      ),
                      const Spacer(),
                      Icon(
                        selected ? Icons.check_circle : Icons.circle_outlined,
                        size: 18,
                        color: selected ? GamePalette.onGold : colors.ink3,
                      ),
                    ],
                  ),
                  const Spacer(),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: compact ? 13.5 : 14,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.2,
                      color: ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  SizedBox(
                    height: textScale > 1.3 ? 16 : 26,
                    child: Align(
                      alignment: Alignment.topLeft,
                      child: Text(
                        blurb,
                        maxLines: blurbLines,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: compact ? 10.5 : 11,
                          height: 1.2,
                          color: ink2,
                        ),
                      ),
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
