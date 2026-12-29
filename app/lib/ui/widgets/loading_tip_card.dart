import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/theme/whotook_theme.dart';
import '../../l10n/l10n.dart';

/// Shows a rotating, helpful "Tip:" or "Did you know:" card during loading and
/// waiting phases so players discover offline hotspot play and hidden tricks.
class LoadingTipCard extends StatefulWidget {
  const LoadingTipCard({super.key, this.seed});

  final int? seed;

  @override
  State<LoadingTipCard> createState() => _LoadingTipCardState();
}

class _LoadingTipCardState extends State<LoadingTipCard> {
  static final math.Random _rng = math.Random();
  static int _lastIndex = -1;
  late final int _index;

  @override
  void initState() {
    super.initState();
    const count = 9;
    if (widget.seed != null) {
      _index = widget.seed!.abs() % count;
    } else if (!kIsWeb && Platform.environment['FLUTTER_TEST'] == 'true') {
      _index = 0;
    } else {
      var next = _rng.nextInt(count);
      if (next == _lastIndex) next = (next + 1) % count;
      _lastIndex = next;
      _index = next;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = WhoTookColors.of(context);
    final l10n = context.l10n;
    final (icon, text) = switch (_index) {
      0 => (Icons.flight_rounded, l10n.tipAirplaneHotspot),
      1 => (Icons.wifi_rounded, l10n.tipSameWifiFast),
      2 => (Icons.zoom_in_rounded, l10n.tipTapToZoom),
      3 => (Icons.bolt_rounded, l10n.tipFinalRoundDouble),
      4 => (Icons.compare_rounded, l10n.tipHoldToCompare),
      5 => (Icons.palette_outlined, l10n.tipSeasonalThemes),
      6 => (Icons.music_note_rounded, l10n.tipSoundboardShared),
      7 => (Icons.lock_outline_rounded, l10n.tipPrivatePhotos),
      _ => (Icons.auto_awesome_outlined, l10n.tipExtraAnimations),
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: colors.card.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(AppRadii.rControl),
        border: Border.all(color: colors.hairline, width: 1.5),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 17, color: colors.accent),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 12,
                height: 1.32,
                color: colors.ink2,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
