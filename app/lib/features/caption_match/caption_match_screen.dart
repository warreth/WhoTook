import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show Uint8List;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/audio/game_audio_service.dart';
import '../../core/media/photo_memory_cache.dart';
import '../../core/models/models.dart';
import '../../core/theme/game_skin.dart';
import '../../core/theme/responsive_game_layout.dart';
import '../../core/theme/whotook_theme.dart';
import '../../engine/host_game_engine.dart';
import '../../l10n/l10n.dart';
import '../../state/match_coordinator.dart';
import '../../state/providers.dart';
import '../../ui/widgets/common.dart';
import '../../ui/widgets/game_background.dart';
import '../../ui/widgets/game_widgets.dart';
import '../../ui/widgets/host_controls.dart';
import '../../ui/widgets/photo_precache.dart';
import '../../ui/widgets/ranked_standings_card.dart';
import '../../ui/widgets/safety_controls.dart';
import '../../ui/widgets/waiting_on_pill.dart';
import 'caption_prompt_card.dart';
import 'caption_prompts.dart';

/// Prompt-to-photo party mode: everyone sees the same prompt, picks their best
/// matching photo from a unique 4-photo hand, and votes live on the room's combos.
class CaptionMatchScreen extends ConsumerWidget {
  const CaptionMatchScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final coordinator = ref.read(matchCoordinatorProvider);
    final state = ref.watch(matchStateProvider).value ?? coordinator.state;
    final colors = WhoTookColors.of(context);
    final layout = ResponsiveGameLayout.of(context);
    final l10n = context.l10n;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: GameBackdrop(
        mode: GameMode.captionMatch,
        child: SafeArea(
          child: ScreenBody(
            maxWidth: layout.isTablet ? 560 : 720,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                layout.pagePadding,
                layout.isCompactHeight ? 8 : layout.sectionGap,
                layout.pagePadding,
                layout.isCompactHeight ? 8 : AppSpacing.s12,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          l10n.modeCaptionMatch,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: gameDisplay(
                            size: layout.titleSize,
                            color: colors.ink,
                          ),
                        ),
                      ),
                      const HostControlsButton(),
                      FrameCounter(
                        current: state.currentRound,
                        total: state.totalRounds,
                        label: l10n.roundBadge(
                          state.currentRound,
                          state.totalRounds,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: layout.isCompactHeight ? 5 : AppSpacing.s8),
                  ProgressSegments(
                    current: state.currentRound,
                    total: state.totalRounds,
                  ),
                  SizedBox(height: layout.isCompactHeight ? 6 : 10),
                  Expanded(
                    child: switch (state.phase) {
                      RoundPhase.captionVoting => _CaptionMatchVoting(
                        state: state,
                      ),
                      RoundPhase.captionReveal => _CaptionMatchReveal(
                        state: state,
                      ),
                      _ => _CaptionMatchSelectView(state: state),
                    },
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

class _CaptionMatchSelectView extends ConsumerStatefulWidget {
  const _CaptionMatchSelectView({required this.state});

  final MatchUiState state;

  @override
  ConsumerState<_CaptionMatchSelectView> createState() =>
      _CaptionMatchSelectViewState();
}

class _CaptionMatchSelectViewState
    extends ConsumerState<_CaptionMatchSelectView> {
  String? _selectedPhotoId;
  bool _autoSubmitted = false;

  @override
  void didUpdateWidget(covariant _CaptionMatchSelectView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state.currentRound != widget.state.currentRound ||
        oldWidget.state.memeAssignment?.promptIndex !=
            widget.state.memeAssignment?.promptIndex) {
      _selectedPhotoId = null;
      _autoSubmitted = false;
    }
    final handIds =
        widget.state.memeAssignment?.hand.map((item) => item.photoId).toSet() ??
        const <String>{};
    if (_selectedPhotoId != null &&
        handIds.isNotEmpty &&
        !handIds.contains(_selectedPhotoId)) {
      _selectedPhotoId = null;
    }
    final state = widget.state;
    if (state.phase == RoundPhase.captionWriting &&
        state.activeMode == GameMode.captionMatch &&
        state.remainingMs > 0 &&
        state.remainingMs <= 1000 &&
        !state.memeSubmitted &&
        !_autoSubmitted &&
        _selectedPhotoId != null) {
      _autoSubmitted = true;
      final selectedId = _selectedPhotoId!;
      final coordinator = ref.read(matchCoordinatorProvider);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || coordinator.state.memeSubmitted) return;
        unawaited(
          state.isHosting
              ? coordinator.submitCaptionMatch(selectedId)
              : coordinator.clientSubmitCaptionMatch(selectedId),
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final coordinator = ref.read(matchCoordinatorProvider);
    final colors = WhoTookColors.of(context);
    final layout = ResponsiveGameLayout.of(context);
    final l10n = context.l10n;
    final assignment = state.memeAssignment;

    if (assignment == null || assignment.hand.isEmpty) {
      return EmptyState(
        title: l10n.modeCaptionMatch,
        body: l10n.captionMatchPreparing,
      );
    }

    final prompt = captionMatchPrompt(l10n, assignment.promptIndex ?? 0);
    final hand = assignment.hand;
    final doneCount = state.memeSubmissions;
    final totalPlayers = math.max(
      state.players.where((p) => p.connected).length,
      doneCount,
    );

    return Stack(
      children: <Widget>[
        PhotoPrecache(
          photoIds: <String>[for (final item in hand) item.photoId],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            PanicTimerBar(
              remainingMs: state.remainingMs,
              totalMs: state.phaseDurationMs,
              label: l10n.modeCaptionMatch,
            ),
            SizedBox(height: layout.isCompactHeight ? 6 : 10),
            CaptionPromptCard(
              prompt: prompt,
              compact: layout.isCompactHeight,
            ),
            SizedBox(height: layout.isCompactHeight ? 6 : 10),
            Expanded(
              child: state.memeSubmitted
                  ? Center(
                      child: SurfaceCard(
                        padding: const EdgeInsets.all(AppSpacing.s20),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Icon(
                              Icons.check_circle_rounded,
                              size: 40,
                              color: colors.positive,
                            ),
                            const SizedBox(height: AppSpacing.s8),
                            Text(
                              l10n.captionMatchSubmitted,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: colors.ink,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.s8),
                            Text(
                              l10n.captionMatchWaitingCount(
                                doneCount,
                                totalPlayers,
                              ),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: 'JetBrainsMono',
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: colors.ink2,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : LayoutBuilder(
                      builder: (context, constraints) {
                        const gap = 8.0;
                        final colW = math.max(
                          80.0,
                          (constraints.maxWidth - gap) / 2,
                        );
                        final rowH = math.max(
                          80.0,
                          (constraints.maxHeight - gap) / 2,
                        );
                        return Column(
                          children: <Widget>[
                            for (var r = 0; r < 2; r++) ...<Widget>[
                              if (r > 0) const SizedBox(height: gap),
                              Row(
                                children: <Widget>[
                                  for (var c = 0; c < 2; c++) ...<Widget>[
                                    if (c > 0) const SizedBox(width: gap),
                                    SizedBox(
                                      width: colW,
                                      height: rowH,
                                      child: r * 2 + c < hand.length
                                          ? _HandPhotoTile(
                                              item: hand[r * 2 + c],
                                              selected:
                                                  _selectedPhotoId ==
                                                  hand[r * 2 + c].photoId,
                                              hidden:
                                                  state.isPhotoHidden(
                                                    hand[r * 2 + c].photoId,
                                                  ) ||
                                                  state.isPlayerBlocked(
                                                    hand[r * 2 + c].ownerId,
                                                    hand[r * 2 + c].ownerName,
                                                  ),
                                              onTap: () {
                                                unawaited(
                                                  GameHaptics.instance
                                                      .selection(),
                                                );
                                                unawaited(
                                                  GameAudioService.instance
                                                      .tap(),
                                                );
                                                setState(() {
                                                  _selectedPhotoId =
                                                      hand[r * 2 + c].photoId;
                                                });
                                              },
                                              onZoom: () => showPhotoLightbox(
                                                context,
                                                bytes: PhotoMemoryCache.instance
                                                    .bytesFor(
                                                      hand[r * 2 + c].photoId,
                                                    ),
                                                photoId:
                                                    hand[r * 2 + c].photoId,
                                              ),
                                            )
                                          : const SizedBox.shrink(),
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ],
                        );
                      },
                    ),
            ),
            SizedBox(height: layout.isCompactHeight ? 6 : AppSpacing.s8),
            if (!state.memeSubmitted)
              Row(
                children: <Widget>[
                  Expanded(
                    child: GameButton(
                      label: l10n.captionMatchSwapHand,
                      icon: Icons.shuffle_rounded,
                      variant: GameButtonVariant.secondary,
                      onPressed: state.memeSwapsLeft > 0
                          ? () {
                              setState(() => _selectedPhotoId = null);
                              unawaited(
                                state.isHosting
                                    ? coordinator.swapMemePhoto()
                                    : coordinator.clientSwapMemePhoto(),
                              );
                            }
                          : null,
                      fullWidth: true,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s8),
                  Expanded(
                    child: GameButton(
                      label: l10n.captionMatchLockIn,
                      icon: Icons.check_circle_outline,
                      onPressed: _selectedPhotoId == null
                          ? null
                          : () {
                              final id = _selectedPhotoId!;
                              unawaited(
                                state.isHosting
                                    ? coordinator.submitCaptionMatch(id)
                                    : coordinator.clientSubmitCaptionMatch(id),
                              );
                            },
                      fullWidth: true,
                    ),
                  ),
                ],
              )
            else
              NoticeBanner(
                message: l10n.captionMatchWaitingCount(
                  doneCount,
                  totalPlayers,
                ),
                icon: Icons.hourglass_top_rounded,
              ),
            const SizedBox(height: 4),
            WaitingOnPill(state: state, localDone: state.memeSubmitted),
          ],
        ),
      ],
    );
  }
}

class _HandPhotoTile extends StatelessWidget {
  const _HandPhotoTile({
    required this.item,
    required this.selected,
    required this.hidden,
    required this.onTap,
    required this.onZoom,
  });

  final CaptionMatchHandPhoto item;
  final bool selected;
  final bool hidden;
  final VoidCallback onTap;
  final VoidCallback onZoom;

  @override
  Widget build(BuildContext context) {
    final colors = WhoTookColors.of(context);
    final l10n = context.l10n;
    final bytes = PhotoMemoryCache.instance.bytesFor(item.photoId);
    final borderColor = selected ? GamePalette.gold : colors.ink;
    return Semantics(
      selected: selected,
      button: true,
      label: l10n.gamePhoto,
      child: GestureDetector(
        onTap: hidden ? null : onTap,
        onLongPress: hidden ? null : onZoom,
        child: Container(
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: BorderRadius.circular(AppRadii.rControl),
            border: Border.all(
              color: borderColor,
              width: selected ? 4 : 2.5,
            ),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: selected ? GamePalette.onGold : colors.ink,
                offset: const Offset(0, 4),
                blurRadius: 0,
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: hidden
              ? const Center(child: BlockedContentPlaceholder(compact: true))
              : Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    bytes == null || bytes.isEmpty
                        ? const PhotoShimmer()
                        : GamePhoto(
                            key: ValueKey<String>(item.photoId),
                            bytes: bytes,
                            photoId: item.photoId,
                            fit: BoxFit.cover,
                          ),
                    if (selected)
                      Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: GamePalette.onGold,
                              width: 2,
                            ),
                          ),
                        ),
                      ),
                    if (selected)
                      Positioned(
                        left: 7,
                        top: 7,
                        child: Container(
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            color: GamePalette.gold,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: GamePalette.onGold,
                              width: 2,
                            ),
                          ),
                          child: const Icon(
                            Icons.check_rounded,
                            size: 16,
                            color: GamePalette.onGold,
                          ),
                        ),
                      ),
                    Positioned(
                      right: 6,
                      top: 6,
                      child: Material(
                        color: Colors.black.withValues(alpha: 0.65),
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: onZoom,
                          child: Tooltip(
                            message: l10n.captionMatchZoomTooltip,
                            child: const Padding(
                              padding: EdgeInsets.all(6),
                              child: Icon(
                                Icons.zoom_in_rounded,
                                size: 16,
                                color: Colors.white,
                              ),
                            ),
                          ),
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

class _CaptionMatchVoting extends ConsumerStatefulWidget {
  const _CaptionMatchVoting({required this.state});

  final MatchUiState state;

  @override
  ConsumerState<_CaptionMatchVoting> createState() =>
      _CaptionMatchVotingState();
}

class _CaptionMatchVotingState extends ConsumerState<_CaptionMatchVoting> {
  String? _focusId;
  int _secondsOnFocus = 0;
  Timer? _focusTimer;

  @override
  void initState() {
    super.initState();
    _resetFocusTimer(widget.state.memeFocusId);
  }

  @override
  void didUpdateWidget(covariant _CaptionMatchVoting oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state.memeFocusId != widget.state.memeFocusId ||
        oldWidget.state.isHosting != widget.state.isHosting ||
        oldWidget.state.memeTallying != widget.state.memeTallying) {
      _resetFocusTimer(widget.state.memeFocusId);
    }
  }

  void _resetFocusTimer(String? focusId) {
    _focusId = focusId;
    _secondsOnFocus = 0;
    _focusTimer?.cancel();
    if (!widget.state.isHosting || widget.state.memeTallying) {
      return;
    }
    _focusTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || !widget.state.isHosting || widget.state.memeTallying) {
        timer.cancel();
        return;
      }
      final next = _secondsOnFocus + 1;
      setState(() => _secondsOnFocus = next);
      if (next >= 12) {
        timer.cancel();
      }
    });
  }

  @override
  void dispose() {
    _focusTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final coordinator = ref.read(matchCoordinatorProvider);
    final colors = WhoTookColors.of(context);
    final layout = ResponsiveGameLayout.of(context);
    final l10n = context.l10n;
    final cards = state.memeCards;

    if (cards.isEmpty) {
      return EmptyState(
        title: l10n.modeCaptionMatch,
        body: l10n.nextRoundInMoment,
      );
    }

    final card =
        cards.where((item) => item.id == state.memeFocusId).firstOrNull ??
        cards.first;
    final prompt = captionMatchPrompt(
      l10n,
      card.promptIndex ?? state.memeAssignment?.promptIndex ?? 0,
    );
    final voted =
        state.memeVotedIds.contains(card.id) ||
        state.memeFocusVoterIds.contains(state.localPlayerId);
    final waiting = state.memeFocusVotes;
    final eligible = state.memeFocusEligible > 0
        ? state.memeFocusEligible
        : cards.where((item) => !item.isOwn).length;
    final bytes =
        PhotoMemoryCache.instance.bytesFor(card.photoId) ??
        _decodeBase64(card.photoBase64);
    final showAfkEnd =
        state.isHosting && !state.memeTallying && _secondsOnFocus >= 12;

    return Stack(
      children: <Widget>[
        PhotoPrecache(
          photoIds: <String>[for (final item in cards) item.photoId],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                StickerBadge(
                  label:
                      '${(state.memeFocusIndex + 1).clamp(1, math.max(1, state.memeFocusCount))}/${math.max(1, state.memeFocusCount)}',
                  background: colors.card,
                  foreground: colors.ink,
                  angle: -0.03,
                ),
                const SizedBox(width: AppSpacing.s8),
                Expanded(
                  child: Text(
                    l10n.captionMatchVoteSubtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: colors.ink,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: layout.isCompactHeight ? 6 : AppSpacing.s8),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final tight = constraints.maxHeight < 360;
                      return SingleChildScrollView(
                        child: state.isCardBlocked(card)
                            ? const BlockedContentPlaceholder(compact: true)
                            : CaptionMatchCreationCard(
                                prompt: prompt,
                                photoId: card.photoId,
                                photoBytes: bytes,
                                compact: tight || layout.isCompactHeight,
                                photoAspectRatio: tight ? 1.38 : 1.18,
                                onPhotoTap: () => showPhotoLightbox(
                                  context,
                                  bytes: bytes,
                                  photoId: card.photoId,
                                ),
                              ),
                      );
                    },
                  ),
                ),
              ),
            ),
            SizedBox(height: layout.isCompactHeight ? 4 : 6),
            Text(
              l10n.waitingForVotes(waiting, eligible),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'JetBrainsMono',
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: colors.ink,
              ),
            ),
            SizedBox(height: layout.isCompactHeight ? 4 : 6),
            if (state.memeTallying)
              SurfaceCard(
                padding: const EdgeInsets.all(10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: <Widget>[
                    Text('${l10n.memeVotesUp}: ${state.memeTallyUp}'),
                    Text('${l10n.memeVotesMeh}: ${state.memeTallyMeh}'),
                    Text(
                      '${l10n.memeVotesDown}: ${state.memeTallyDown}',
                      style: TextStyle(color: colors.negative),
                    ),
                  ],
                ),
              )
            else if (card.isOwn)
              NoticeBanner(
                message: l10n.captionMatchYourOwn,
                icon: Icons.style_outlined,
              )
            else if (!voted)
              Builder(
                builder: (context) {
                  final dark = Theme.of(context).brightness == Brightness.dark;
                  final upBg = Color.alphaBlend(
                    colors.positive.withValues(alpha: dark ? 0.24 : 0.14),
                    colors.card,
                  );
                  final downBg = Color.alphaBlend(
                    colors.negative.withValues(alpha: dark ? 0.24 : 0.14),
                    colors.card,
                  );
                  return Row(
                    children: <Widget>[
                      Expanded(
                        child: _VoteChoiceButton(
                          icon: Icons.thumb_up_alt_outlined,
                          label: l10n.memeUpvote,
                          points: '+${HostGameEngine.memeUpPoints}',
                          color: upBg,
                          onTap: () => unawaited(
                            state.isHosting
                                ? coordinator.voteMeme(card.id, MemeVote.up)
                                : coordinator.clientVoteMeme(
                                    card.id,
                                    MemeVote.up,
                                  ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: _VoteChoiceButton(
                          icon: Icons.remove_circle_outline,
                          label: l10n.memeVotesMeh,
                          points: '${HostGameEngine.memeMehPoints}',
                          color: colors.card,
                          onTap: () => unawaited(
                            state.isHosting
                                ? coordinator.voteMeme(card.id, MemeVote.meh)
                                : coordinator.clientVoteMeme(
                                    card.id,
                                    MemeVote.meh,
                                  ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: _VoteChoiceButton(
                          icon: Icons.thumb_down_alt_outlined,
                          label: l10n.memeDownvote,
                          points: '${HostGameEngine.memeDownPoints}',
                          color: downBg,
                          onTap: () => unawaited(
                            state.isHosting
                                ? coordinator.voteMeme(card.id, MemeVote.down)
                                : coordinator.clientVoteMeme(
                                    card.id,
                                    MemeVote.down,
                                  ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              )
            else
              NoticeBanner(
                message: l10n.lockedInWaiting,
                icon: Icons.hourglass_empty,
              ),
            const SizedBox(height: 4),
            WaitingOnPill(
              state: state,
              localDone: voted || card.isOwn || _focusId == null,
            ),
            if (showAfkEnd) ...<Widget>[
              const SizedBox(height: 5),
              GameButton(
                label: l10n.endVoting,
                onPressed: () => unawaited(coordinator.endMemeVoting()),
                variant: GameButtonVariant.secondary,
                small: true,
                icon: Icons.timer_off_outlined,
                fullWidth: true,
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _VoteChoiceButton extends StatelessWidget {
  const _VoteChoiceButton({
    required this.icon,
    required this.label,
    required this.points,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String points;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = WhoTookColors.of(context);
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(AppRadii.rControl),
      child: InkWell(
        onTap: () {
          unawaited(GameHaptics.instance.selection());
          onTap();
        },
        borderRadius: BorderRadius.circular(AppRadii.rControl),
        child: Container(
          height: 54,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(AppRadii.rControl),
            border: Border.all(color: colors.ink, width: 2),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: colors.ink,
                offset: const Offset(0, 3),
                blurRadius: 0,
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Icon(icon, size: 17, color: colors.ink),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: colors.ink,
                ),
              ),
              Text(
                points,
                style: TextStyle(
                  fontFamily: 'JetBrainsMono',
                  fontSize: 9,
                  color: colors.ink2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CaptionMatchReveal extends ConsumerStatefulWidget {
  const _CaptionMatchReveal({required this.state});

  final MatchUiState state;

  @override
  ConsumerState<_CaptionMatchReveal> createState() =>
      _CaptionMatchRevealState();
}

class _CaptionMatchRevealState extends ConsumerState<_CaptionMatchReveal> {
  final GlobalKey _exportKey = GlobalKey();
  bool _saving = false;

  Future<void> _saveCombo() async {
    if (_saving) return;
    setState(() => _saving = true);
    final ok = await MemeExporter.save(_exportKey, album: 'WhoTook');
    if (!mounted) return;
    setState(() => _saving = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok ? context.l10n.creationSaved : context.l10n.creationSaveFailed,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final coordinator = ref.read(matchCoordinatorProvider);
    final colors = WhoTookColors.of(context);
    final l10n = context.l10n;
    final reveal = state.lastMemeReveal;

    if (reveal == null || reveal.entries.isEmpty) {
      return ListView(
        padding: const EdgeInsets.only(bottom: AppSpacing.s16),
        children: <Widget>[
          EmptyState(
            title: l10n.modeCaptionMatch,
            body: l10n.nextRoundInMoment,
          ),
          if (state.players.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.s12),
            RankedStandingsCard(
              players: state.players,
              scoreDeltas: reveal?.scoreDeltas ?? const <String, int>{},
              state: state,
            ),
          ],
          const SizedBox(height: AppSpacing.s12),
          if (state.isHosting)
            GameButton(
              label: l10n.nextRound,
              icon: Icons.arrow_forward_rounded,
              onPressed: () => unawaited(coordinator.advanceMemeReveal()),
              fullWidth: true,
            )
          else
            NoticeBanner(
              message: l10n.waitingForHostToContinue,
              icon: Icons.hourglass_empty,
            ),
        ],
      );
    }

    final winner = reveal.entries.first;
    final winnerPrompt = captionMatchPrompt(l10n, winner.promptIndex ?? 0);
    final winnerHidden =
        state.isPhotoHidden(winner.photoId) ||
        state.isPlayerBlocked(winner.authorId, winner.authorName);

    return ListView(
      padding: const EdgeInsets.only(bottom: AppSpacing.s16),
      children: <Widget>[
        SurfaceCard(
          padding: const EdgeInsets.all(AppSpacing.s12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  PlayerAvatar(
                    initial: winner.authorName,
                    avatar:
                        state.players
                            .where((p) => p.id == winner.authorId)
                            .firstOrNull
                            ?.avatar ??
                        '',
                    photoBase64: state.safeAvatarPhoto(
                      winner.authorId,
                      winner.authorName,
                    ),
                    size: 34,
                  ),
                  const SizedBox(width: AppSpacing.s8),
                  Expanded(
                    child: Text(
                      winner.authorName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: gameDisplay(size: 20, color: colors.ink),
                    ),
                  ),
                  StickerBadge(
                    label: l10n.points(winner.points),
                    background: GamePalette.gold,
                    foreground: GamePalette.onGold,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              RepaintBoundary(
                key: _exportKey,
                child: winnerHidden
                    ? const BlockedContentPlaceholder(compact: true)
                    : CaptionMatchCreationCard(
                        prompt: winnerPrompt,
                        photoId: winner.photoId,
                        showWatermark: true,
                        compact: true,
                        caption: winner.photoOwnerName.isEmpty
                            ? null
                            : l10n.shotBy(winner.photoOwnerName),
                      ),
              ),
              const SizedBox(height: AppSpacing.s8),
              Text(
                l10n.memeVoteTally(
                  winner.upVotes,
                  winner.mehVotes,
                  winner.downVotes,
                ),
                style: TextStyle(fontSize: 12, color: colors.ink2),
              ),
              if (!winnerHidden) ...<Widget>[
                const SizedBox(height: AppSpacing.s8),
                GameButton(
                  label: l10n.captionMatchSave,
                  onPressed: _saving ? null : _saveCombo,
                  variant: GameButtonVariant.gold,
                  icon: Icons.download_outlined,
                  small: true,
                  fullWidth: true,
                ),
              ],
            ],
          ),
        ),
        if (reveal.entries.length > 1) ...<Widget>[
          const SizedBox(height: AppSpacing.s12),
          for (final entry in reveal.entries.skip(1))
            Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: colors.card,
                borderRadius: BorderRadius.circular(AppRadii.rControl),
                border: Border.all(color: colors.hairline),
              ),
              child: Row(
                children: <Widget>[
                  SizedBox(
                    width: 48,
                    height: 48,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadii.rSm),
                      child:
                          state.isPhotoHidden(entry.photoId) ||
                              state.isPlayerBlocked(
                                entry.authorId,
                                entry.authorName,
                              )
                          ? const BlockedContentPlaceholder(compact: true)
                          : (PhotoMemoryCache.instance.bytesFor(entry.photoId) ==
                                    null
                                ? ColoredBox(color: colors.raised)
                                : GamePhoto(
                                    bytes: PhotoMemoryCache.instance.bytesFor(
                                      entry.photoId,
                                    )!,
                                    photoId: entry.photoId,
                                    fit: BoxFit.cover,
                                  )),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s8),
                  PlayerAvatar(
                    initial: entry.authorName,
                    avatar:
                        state.players
                            .where((p) => p.id == entry.authorId)
                            .firstOrNull
                            ?.avatar ??
                        '',
                    photoBase64: state.safeAvatarPhoto(
                      entry.authorId,
                      entry.authorName,
                    ),
                    size: 28,
                  ),
                  const SizedBox(width: AppSpacing.s8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          entry.authorName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: colors.ink,
                          ),
                        ),
                        Text(
                          l10n.memeVoteTally(
                            entry.upVotes,
                            entry.mehVotes,
                            entry.downVotes,
                          ),
                          style: TextStyle(fontSize: 11, color: colors.ink2),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    l10n.points(entry.points),
                    style: TextStyle(
                      fontFamily: 'JetBrainsMono',
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: entry.points >= 0
                          ? colors.positive
                          : colors.negative,
                    ),
                  ),
                ],
              ),
            ),
        ],
        const SizedBox(height: AppSpacing.s12),
        RankedStandingsCard(
          players: state.players,
          scoreDeltas: reveal.scoreDeltas,
          state: state,
        ),
        const SizedBox(height: AppSpacing.s12),
        if (state.isHosting)
          GameButton(
            label: l10n.nextRound,
            icon: Icons.arrow_forward_rounded,
            onPressed: () => unawaited(coordinator.advanceMemeReveal()),
            fullWidth: true,
          )
        else
          NoticeBanner(
            message: l10n.waitingForHostToContinue,
            icon: Icons.hourglass_empty,
          ),
      ],
    );
  }
}

Uint8List? _decodeBase64(String value) {
  if (value.isEmpty) return null;
  try {
    return base64Decode(value);
  } on FormatException {
    return null;
  }
}
