import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../core/constants.dart';
import '../../core/media/photo_memory_cache.dart';
import '../../core/theme/whotook_theme.dart';
import '../../l10n/l10n.dart';
import '../../ui/widgets/game_background.dart';
import '../../ui/widgets/game_widgets.dart';

/// Bold Neo-Brutalist charcoal prompt card for Caption Match.
class CaptionPromptCard extends StatelessWidget {
  const CaptionPromptCard({
    super.key,
    required this.prompt,
    this.compact = false,
  });

  final String prompt;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = WhoTookColors.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    const charcoal = Color(0xFF1A1A1A);
    return Container(
      decoration: BoxDecoration(
        color: charcoal,
        borderRadius: BorderRadius.circular(AppRadii.rCard),
        border: Border.all(
          color: dark ? colors.ink.withValues(alpha: 0.38) : Colors.black,
          width: dark ? 2 : 2.5,
        ),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Colors.black,
            offset: Offset(0, 4),
            blurRadius: 0,
          ),
        ],
      ),
      padding: EdgeInsets.fromLTRB(
        compact ? 12 : 14,
        compact ? 9 : 11,
        compact ? 12 : 14,
        compact ? 10 : 12,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          StickerBadge(
            label: l10n.captionMatchBadge,
            background: GamePalette.gold,
            foreground: GamePalette.onGold,
            angle: -0.04,
          ),
          SizedBox(height: compact ? 6 : 8),
          Text(
            prompt,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'Fredoka',
              fontSize: compact ? 16 : 19,
              height: 1.12,
              fontWeight: FontWeight.w700,
              color: Colors.white,
              letterSpacing: -0.2,
            ),
          ),
        ],
      ),
    );
  }
}

/// Combined Caption Match showcase card used during voting, reveal, and Podium
/// Top Creations export: dark prompt card directly atop a Polaroid photo print.
class CaptionMatchCreationCard extends StatelessWidget {
  const CaptionMatchCreationCard({
    super.key,
    required this.prompt,
    required this.photoId,
    this.photoBytes,
    this.photoAspectRatio = 1.15,
    this.compact = false,
    this.showWatermark = false,
    this.caption,
    this.onPhotoTap,
  });

  final String prompt;
  final String photoId;
  final Uint8List? photoBytes;
  final double photoAspectRatio;
  final bool compact;
  final bool showWatermark;
  final String? caption;
  final VoidCallback? onPhotoTap;

  @override
  Widget build(BuildContext context) {
    final resolvedBytes =
        photoBytes ??
        (photoId.isEmpty ? null : PhotoMemoryCache.instance.bytesFor(photoId));
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        CaptionPromptCard(prompt: prompt, compact: compact),
        SizedBox(height: compact ? 6 : 8),
        PolaroidPhotoCard(
          bytes: resolvedBytes,
          photoId: photoId.isEmpty ? null : photoId,
          aspectRatio: photoAspectRatio,
          showTape: false,
          tilt: -0.008,
          caption: caption,
          meta: showWatermark ? kWatermark : null,
          onTap: onPhotoTap,
        ),
      ],
    );
  }
}
