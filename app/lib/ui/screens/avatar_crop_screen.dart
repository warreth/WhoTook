import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/whotook_theme.dart';
import '../../l10n/l10n.dart';
import '../widgets/common.dart';

/// The crop is a seam so widget tests can skip the rasterizer.
abstract class AvatarCropper {
  Future<Uint8List?> crop(RenderRepaintBoundary boundary);
}

class DeviceAvatarCropper implements AvatarCropper {
  const DeviceAvatarCropper();

  @override
  Future<Uint8List?> crop(RenderRepaintBoundary boundary) async {
    final image = await boundary.toImage(pixelRatio: 2.2);
    final ByteData? data;
    try {
      data = await image.toByteData(format: ui.ImageByteFormat.png);
    } finally {
      image.dispose();
    }
    if (data == null) return null;
    final png = data.buffer.asUint8List();
    try {
      return await FlutterImageCompress.compressWithList(
        png,
        minWidth: 192,
        minHeight: 192,
        quality: 80,
        keepExif: false,
        format: CompressFormat.jpeg,
      );
    } on Object {
      return png;
    }
  }
}

final avatarCropperProvider = Provider<AvatarCropper>(
  (ref) => const DeviceAvatarCropper(),
);

/// Square crop for the optional avatar. The player zooms and drags the frame,
/// then we keep a small JPEG that stays on this phone and in the live room.
class AvatarCropScreen extends ConsumerStatefulWidget {
  const AvatarCropScreen({super.key, required this.imageBytes});

  final Uint8List imageBytes;

  @override
  ConsumerState<AvatarCropScreen> createState() => _AvatarCropScreenState();
}

class _AvatarCropScreenState extends ConsumerState<AvatarCropScreen> {
  static const double _cropSize = 300;
  final GlobalKey _boundaryKey = GlobalKey();
  bool _saving = false;

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final boundary =
          _boundaryKey.currentContext?.findRenderObject()
              as RenderRepaintBoundary?;
      if (boundary == null) return;
      final result = await ref.read(avatarCropperProvider).crop(boundary);
      if (result == null || !mounted) return;
      Navigator.of(context).pop<Uint8List>(result);
    } on Object {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(context.l10n.errorSomethingWentWrong)),
        );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = WhoTookColors.of(context);
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.cropTitle),
        backgroundColor: colors.bg,
        surfaceTintColor: Colors.transparent,
      ),
      body: SafeArea(
        child: Column(
          children: <Widget>[
            const SizedBox(height: AppSpacing.s20),
            Text(
              l10n.cropHint,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: colors.ink2),
            ),
            const SizedBox(height: AppSpacing.s20),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final available = constraints.maxWidth < constraints.maxHeight
                      ? constraints.maxWidth
                      : constraints.maxHeight;
                  final maxDim = available > 24.0 ? available - 24.0 : available;
                  final cropSize = maxDim <= 0.0
                      ? 120.0
                      : maxDim.clamp(
                          maxDim < 160.0 ? maxDim : 160.0,
                          _cropSize,
                        );
                  return Center(
                    child: SizedBox.square(
                      dimension: cropSize,
                      child: Stack(
                        fit: StackFit.expand,
                        children: <Widget>[
                          RepaintBoundary(
                            key: _boundaryKey,
                            child: ClipRect(
                              child: ColoredBox(
                                color: colors.bg,
                                child: InteractiveViewer(
                                  minScale: 1,
                                  maxScale: 4,
                                  boundaryMargin: EdgeInsets.zero,
                                  child: Image.memory(
                                    widget.imageBytes,
                                    fit: BoxFit.cover,
                                    width: cropSize,
                                    height: cropSize,
                                    gaplessPlayback: true,
                                    errorBuilder: (_, _, _) => ColoredBox(
                                      color: colors.raised,
                                      child: Center(
                                        child: Icon(
                                          Icons.broken_image_outlined,
                                          size: 40,
                                          color: colors.ink3,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          IgnorePointer(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 2,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.s20),
              child: PrimaryButton(
                label: _saving ? l10n.savingPhoto : l10n.useThisPhoto,
                busy: _saving,
                onPressed: _saving ? null : _save,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
