import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/audio/sound_effect.dart';
import '../../core/models/models.dart';
import '../../core/theme/whotook_theme.dart';
import '../../l10n/l10n.dart';
import '../../state/match_coordinator.dart';
import '../../state/providers.dart';
import 'game_widgets.dart';

(IconData, Color) _partySoundVisual(PartySound sound) => switch (sound) {
  PartySound.vineBoom => (Icons.bolt_rounded, const Color(0xFFFB7185)),
  PartySound.airhorn => (Icons.campaign_rounded, const Color(0xFFF59E0B)),
  PartySound.crickets => (Icons.nights_stay_rounded, const Color(0xFF34D399)),
  PartySound.sadTrombone => (
    Icons.sentiment_dissatisfied_rounded,
    const Color(0xFF60A5FA),
  ),
  PartySound.drumroll => (Icons.music_note_rounded, const Color(0xFFA78BFA)),
  PartySound.laughTrack => (
    Icons.theater_comedy_rounded,
    const Color(0xFFF472B6),
  ),
};

Future<void> showSoundboardSheet(BuildContext context) {
  final container = ProviderScope.containerOf(context, listen: false);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => UncontrolledProviderScope(
      container: container,
      child: const SoundboardLobbySheet(),
    ),
  );
}

/// Floating collapsible soundboard. Visible during lobby, rounds, voting and
/// reveals so everyone in the room can trigger sounds.
class SoundboardPill extends ConsumerStatefulWidget {
  const SoundboardPill({super.key});

  @override
  ConsumerState<SoundboardPill> createState() => _SoundboardPillState();
}

class _SoundboardPillState extends ConsumerState<SoundboardPill> {
  final SoundboardGate _gate = SoundboardGate();
  Timer? _ticker;
  bool _expanded = false;

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  Duration _roomRemaining(MatchUiState? state) {
    final local = _gate.remaining(SoundboardGate.globalKey);
    final coord = ref.read(matchCoordinatorProvider).roomSoundRemaining;
    final bestLocal = local > coord ? local : coord;
    final lastAtMs = state?.lastSoundEffect?.atMs;
    if (lastAtMs == null) return bestLocal;
    final elapsedMs = DateTime.now().millisecondsSinceEpoch - lastAtMs;
    final remoteMs = (5000 - elapsedMs).clamp(0, 5000);
    final remote = Duration(milliseconds: remoteMs);
    return bestLocal > remote ? bestLocal : remote;
  }

  void _startTicker() {
    if (_ticker != null) return;
    _ticker = Timer.periodic(const Duration(milliseconds: 200), (_) {
      if (!mounted) return;
      final state = ref.read(matchStateProvider).value;
      if (_roomRemaining(state) == Duration.zero) {
        _ticker?.cancel();
        _ticker = null;
      }
      setState(() {});
    });
  }

  void _play(PartySound sound) {
    final state = ref.read(matchStateProvider).value;
    if (_roomRemaining(state) > Duration.zero) {
      _startTicker();
      setState(() {});
      return;
    }
    if (!_gate.tryPlay(SoundboardGate.globalKey)) return;
    ref.read(matchCoordinatorProvider).playSoundEffect(sound);
    _startTicker();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final slice = ref.watch(
      matchStateProvider.select(
        (s) => (
          s.value?.roomId,
          s.value?.phase,
          s.value?.lastSoundEffect?.atMs,
          s.value?.waitingForMatch ?? false,
        ),
      ),
    );
    final roomId = slice.$1;
    final phase = slice.$2;
    final waitingForMatch = slice.$4;
    if (roomId == null ||
        phase == null ||
        waitingForMatch ||
        !_showsOn(phase)) {
      _expanded = false;
      return const SizedBox.shrink();
    }
    final state = ref.read(matchStateProvider).value;
    final l10n = context.l10n;
    final remaining = _roomRemaining(state);
    if (remaining > Duration.zero && _ticker == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _startTicker();
      });
    }
    final waiting = remaining > Duration.zero;
    final compact = phase != RoundPhase.podium;
    return SafeArea(
      child: Align(
        alignment: Alignment.topRight,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.s12,
            compact ? 56 : AppSpacing.s12,
            AppSpacing.s12,
            0,
          ),
          child: AnimatedSize(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            alignment: Alignment.topRight,
            child: _expanded
                ? _SoundboardPanel(
                    l10n: l10n,
                    remaining: remaining,
                    onPlay: _play,
                    onCollapse: () => setState(() => _expanded = false),
                  )
                : _SoundboardPillButton(
                    l10n: l10n,
                    active: waiting,
                    compact: compact,
                    onTap: () => setState(() => _expanded = true),
                  ),
          ),
        ),
      ),
    );
  }

  bool _showsOn(RoundPhase phase) => switch (phase) {
    RoundPhase.countdown ||
    RoundPhase.guessing ||
    RoundPhase.reveal ||
    RoundPhase.captionWriting ||
    RoundPhase.captionVoting ||
    RoundPhase.captionReveal ||
    RoundPhase.podium => true,
    RoundPhase.lobby || RoundPhase.preparing || RoundPhase.extendPrompt => false,
  };
}

class _SoundboardPillButton extends StatelessWidget {
  const _SoundboardPillButton({
    required this.l10n,
    required this.active,
    required this.onTap,
    this.compact = false,
  });

  final AppLocalizations l10n;
  final bool active;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = WhoTookColors.of(context);
    return Semantics(
      button: true,
      label: l10n.soundboardExpand,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(compact ? 999 : AppRadii.rControl),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: colors.shadow,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: GamePalette.gold,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(
              compact ? 999 : AppRadii.rControl,
            ),
            side: const BorderSide(color: GamePalette.onGold, width: 2.5),
          ),
          child: InkWell(
            onTap: onTap,
            child: Container(
              width: compact ? 44 : null,
              height: compact ? 44 : null,
              alignment: compact ? Alignment.center : null,
              padding: compact
                  ? EdgeInsets.zero
                  : const EdgeInsets.symmetric(
                      horizontal: AppSpacing.s12,
                      vertical: AppSpacing.s8,
                    ),
              child: compact
                  ? Icon(
                      active ? Icons.timer_outlined : Icons.graphic_eq,
                      size: 20,
                      color: GamePalette.onGold,
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(
                          active ? Icons.timer_outlined : Icons.graphic_eq,
                          size: 17,
                          color: GamePalette.onGold,
                        ),
                        const SizedBox(width: AppSpacing.s8),
                        Text(
                          l10n.soundboardTitle,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: GamePalette.onGold,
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

class _SoundboardPanel extends StatelessWidget {
  const _SoundboardPanel({
    required this.l10n,
    required this.remaining,
    required this.onPlay,
    required this.onCollapse,
  });

  final AppLocalizations l10n;
  final Duration remaining;
  final ValueChanged<PartySound> onPlay;
  final VoidCallback onCollapse;

  @override
  Widget build(BuildContext context) {
    final colors = WhoTookColors.of(context);
    final waiting = remaining > Duration.zero;
    final progress = (remaining.inMilliseconds / 5000).clamp(0.0, 1.0);
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: 316,
        maxHeight: MediaQuery.sizeOf(context).height * 0.55,
      ),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.s12),
        decoration: BoxDecoration(
          color: colors.card,
          borderRadius: BorderRadius.circular(AppRadii.rModal),
          border: Border.all(color: colors.ink, width: 2.5),
          boxShadow: <BoxShadow>[
            BoxShadow(color: colors.shadow, offset: const Offset(0, 5)),
          ],
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: GamePalette.gold,
                  borderRadius: BorderRadius.circular(AppRadii.rSm),
                  border: Border.all(color: GamePalette.onGold, width: 1.6),
                ),
                child: const Icon(
                  Icons.graphic_eq,
                  size: 16,
                  color: GamePalette.onGold,
                ),
              ),
              const SizedBox(width: AppSpacing.s8),
              Expanded(
                child: Text(
                  l10n.soundboardTitle,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: colors.ink,
                  ),
                ),
              ),
              IconButton(
                tooltip: l10n.soundboardCollapse,
                visualDensity: VisualDensity.compact,
                onPressed: onCollapse,
                icon: const Icon(Icons.close, size: 18),
              ),
            ],
          ),
          Text(
            waiting
                ? l10n.soundboardCooldown(
                    remaining.inMilliseconds <= 0
                        ? 0
                        : (remaining.inMilliseconds / 1000).ceil(),
                  )
                : l10n.soundboardHint,
            style: TextStyle(fontSize: 11, color: colors.ink2),
          ),
          if (waiting) ...<Widget>[
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 5,
                backgroundColor: colors.raised,
                valueColor: AlwaysStoppedAnimation<Color>(colors.accent),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.s8),
          _SoundPadGrid(
            l10n: l10n,
            enabled: !waiting,
            compact: true,
            onPlay: onPlay,
          ),
        ],
          ),
        ),
      ),
    );
  }
}

class _SoundPadGrid extends StatelessWidget {
  const _SoundPadGrid({
    required this.l10n,
    required this.enabled,
    required this.onPlay,
    this.compact = false,
  });

  final AppLocalizations l10n;
  final bool enabled;
  final ValueChanged<PartySound> onPlay;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final sounds = PartySound.values;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (var row = 0; row < sounds.length; row += 2) ...<Widget>[
          if (row > 0) SizedBox(height: compact ? AppSpacing.s8 : 10),
          Row(
            children: <Widget>[
              Expanded(
                child: _SoundButton(
                  sound: sounds[row],
                  label: partySoundLabel(l10n, sounds[row]),
                  enabled: enabled,
                  compact: compact,
                  onTap: () => onPlay(sounds[row]),
                ),
              ),
              SizedBox(width: compact ? AppSpacing.s8 : 10),
              Expanded(
                child: row + 1 < sounds.length
                    ? _SoundButton(
                        sound: sounds[row + 1],
                        label: partySoundLabel(l10n, sounds[row + 1]),
                        enabled: enabled,
                        compact: compact,
                        onTap: () => onPlay(sounds[row + 1]),
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _SoundButton extends StatelessWidget {
  const _SoundButton({
    required this.sound,
    required this.label,
    required this.enabled,
    required this.onTap,
    this.compact = false,
  });

  final PartySound sound;
  final String label;
  final bool enabled;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = WhoTookColors.of(context);
    final (icon, accentColor) = _partySoundVisual(sound);
    final shadow = Theme.of(context).brightness == Brightness.dark
        ? Colors.black
        : colors.ink;
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: Opacity(
        opacity: enabled ? 1 : 0.5,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadii.rControl),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: shadow,
                offset: Offset(0, enabled ? 3 : 1),
                blurRadius: 0,
              ),
            ],
          ),
          child: Material(
            color: colors.raised,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadii.rControl),
              side: BorderSide(color: colors.ink, width: 1.8),
            ),
            child: InkWell(
              onTap: enabled ? onTap : null,
              child: Container(
                height: compact ? 44 : 52,
                padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 10),
                child: Row(
                  children: <Widget>[
                    Container(
                      width: compact ? 26 : 30,
                      height: compact ? 26 : 30,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: accentColor,
                        borderRadius: BorderRadius.circular(AppRadii.rSm),
                        border: Border.all(
                          color: Colors.black.withValues(alpha: 0.75),
                          width: 1.4,
                        ),
                      ),
                      child: Icon(
                        icon,
                        size: compact ? 15 : 17,
                        color: Colors.black,
                      ),
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          label,
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: compact ? 11.5 : 12.5,
                            fontWeight: FontWeight.w700,
                            color: colors.ink,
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
      ),
    );
  }
}

/// Interactive soundboard sheet opened from the Lobby status bar. Any player
/// can broadcast live sounds to everyone in the room.
class SoundboardLobbySheet extends ConsumerStatefulWidget {
  const SoundboardLobbySheet({super.key});

  @override
  ConsumerState<SoundboardLobbySheet> createState() =>
      _SoundboardLobbySheetState();
}

class _SoundboardLobbySheetState extends ConsumerState<SoundboardLobbySheet> {
  final SoundboardGate _gate = SoundboardGate();
  Timer? _ticker;

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  Duration _roomRemaining(MatchUiState? state) {
    final local = _gate.remaining(SoundboardGate.globalKey);
    final coord = ref.read(matchCoordinatorProvider).roomSoundRemaining;
    final bestLocal = local > coord ? local : coord;
    final lastAtMs = state?.lastSoundEffect?.atMs;
    if (lastAtMs == null) return bestLocal;
    final elapsedMs = DateTime.now().millisecondsSinceEpoch - lastAtMs;
    final remoteMs = (5000 - elapsedMs).clamp(0, 5000);
    final remote = Duration(milliseconds: remoteMs);
    return bestLocal > remote ? bestLocal : remote;
  }

  void _startTicker() {
    if (_ticker != null) return;
    _ticker = Timer.periodic(const Duration(milliseconds: 200), (_) {
      if (!mounted) return;
      final state = ref.read(matchStateProvider).value;
      if (_roomRemaining(state) == Duration.zero) {
        _ticker?.cancel();
        _ticker = null;
      }
      setState(() {});
    });
  }

  void _playLive(PartySound sound) {
    final state = ref.read(matchStateProvider).value;
    if (_roomRemaining(state) > Duration.zero) {
      _startTicker();
      setState(() {});
      return;
    }
    if (!_gate.tryPlay(SoundboardGate.globalKey)) return;
    ref.read(matchCoordinatorProvider).playSoundEffect(sound);
    _startTicker();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final colors = WhoTookColors.of(context);
    final l10n = context.l10n;
    final state = ref.watch(matchStateProvider).value;
    final remaining = _roomRemaining(state);
    if (remaining > Duration.zero && _ticker == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _startTicker();
      });
    }
    final waiting = remaining > Duration.zero;
    final shadow = Theme.of(context).brightness == Brightness.dark
        ? Colors.black
        : colors.ink;

    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(
          AppSpacing.s12,
          0,
          AppSpacing.s12,
          AppSpacing.s12,
        ),
        padding: const EdgeInsets.all(AppSpacing.s20),
        decoration: BoxDecoration(
          color: colors.card,
          borderRadius: BorderRadius.circular(AppRadii.rModal),
          border: Border.all(color: colors.ink, width: 2.5),
          boxShadow: <BoxShadow>[
            BoxShadow(color: shadow, offset: const Offset(0, 5)),
          ],
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Container(
                    width: 36,
                    height: 36,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: GamePalette.gold,
                      borderRadius: BorderRadius.circular(AppRadii.rControl),
                      border: Border.all(color: GamePalette.onGold, width: 2),
                    ),
                    child: const Icon(
                      Icons.graphic_eq,
                      size: 20,
                      color: GamePalette.onGold,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s12),
                  Expanded(
                    child: Text(
                      l10n.soundboardLobbyTitle,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                        color: colors.ink,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.close,
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close, size: 22),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.s8),
              Text(
                waiting
                    ? l10n.soundboardCooldown(
                        (remaining.inMilliseconds / 1000).ceil(),
                      )
                    : l10n.soundboardHint,
                style: TextStyle(fontSize: 12.5, height: 1.35, color: colors.ink2),
              ),
              const SizedBox(height: AppSpacing.s16),
              _SoundPadGrid(
                l10n: l10n,
                enabled: !waiting,
                onPlay: _playLive,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Short toast shown on every phone when a sound is played. It listens to the
/// match state so it appears above round, vote and reveal screens alike.
class SoundboardToast extends ConsumerStatefulWidget {
  const SoundboardToast({super.key});

  @override
  ConsumerState<SoundboardToast> createState() => _SoundboardToastState();
}

class _SoundboardToastState extends ConsumerState<SoundboardToast> {
  SoundEffectEvent? _event;
  Timer? _timer;
  int? _seenAtMs;

  @override
  void initState() {
    super.initState();
    _seenAtMs = ref.read(matchStateProvider).value?.lastSoundEffect?.atMs;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _show(SoundEffectEvent event) {
    _seenAtMs = event.atMs;
    _timer?.cancel();
    setState(() => _event = event);
    _timer = Timer(const Duration(seconds: 3), () {
      if (mounted) setState(() => _event = null);
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<MatchUiState>>(matchStateProvider, (previous, next) {
      final event = next.value?.lastSoundEffect;
      if (event == null || event.atMs == _seenAtMs) return;
      _show(event);
    });
    final event = _event;
    if (event == null) return const SizedBox.shrink();
    final colors = WhoTookColors.of(context);
    final l10n = context.l10n;
    final sound = partySoundLabel(l10n, event.sound);
    final (icon, accentColor) = _partySoundVisual(event.sound);
    return SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.s12),
          child: IgnorePointer(
            child: TweenAnimationBuilder<double>(
              key: ValueKey<int>(event.atMs),
              tween: Tween<double>(begin: 0.92, end: 1),
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutBack,
              builder: (context, scale, child) =>
                  Transform.scale(scale: scale, child: child),
              child: Container(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.s8,
                  AppSpacing.s8,
                  AppSpacing.s16,
                  AppSpacing.s8,
                ),
                decoration: BoxDecoration(
                  color: colors.ink,
                  borderRadius: BorderRadius.circular(AppRadii.rControl),
                  border: Border.all(color: colors.card, width: 2),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.35),
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Container(
                      width: 24,
                      height: 24,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: accentColor,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(icon, size: 14, color: Colors.black),
                    ),
                    const SizedBox(width: AppSpacing.s8),
                    Flexible(
                      child: Text(
                        l10n.soundPlayedToast(event.playerName, sound),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: colors.bg,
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
