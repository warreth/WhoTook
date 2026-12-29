import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../core/theme/whotook_theme.dart';
import '../../l10n/l10n.dart';
import '../../state/match_coordinator.dart';
import '../../state/providers.dart';
import '../widgets/common.dart';
import 'join_confirm_screen.dart';

/// Join is one action: open the scanner. A pasted or shared link also works,
/// which is how remote friends get in from a chat app.
class JoinScreen extends ConsumerStatefulWidget {
  const JoinScreen({super.key});

  @override
  ConsumerState<JoinScreen> createState() => _JoinScreenState();
}

class _JoinScreenState extends ConsumerState<JoinScreen> {
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
    formats: const <BarcodeFormat>[BarcodeFormat.qrCode],
  );
  final TextEditingController _paste = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    _paste.dispose();
    super.dispose();
  }

  Future<void> _join(String raw) async {
    if (_busy) return;
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    await _controller.stop();
    if (!mounted) return;
    var resolved = trimmed;
    final compactCode = trimmed.replaceAll(RegExp(r'[\s-]+'), '').toUpperCase();
    final looksLikeCode =
        !trimmed.contains('://') &&
        !trimmed.contains('#') &&
        RegExp(r'^[A-Z0-9]{4,8}$').hasMatch(compactCode);
    if (looksLikeCode) {
      final settings = ref.read(appSettingsProvider).value;
      final found = await MatchCoordinator.resolveManualRoomCode(
        compactCode,
        signalingUrl: settings?.customSignalingUrl,
      );
      if (!mounted) return;
      if (found == null) {
        setState(() {
          _busy = false;
          _error = context.l10n.roomCodeNotFound;
        });
        await _controller.start();
        return;
      }
      resolved = found;
    }
    final joined = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => JoinConfirmScreen(invite: resolved),
      ),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (joined == true) {
      Navigator.of(context).pop();
      return;
    }
    await _controller.start();
  }

  @override
  Widget build(BuildContext context) {
    final colors = WhoTookColors.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.joinAMatch),
        backgroundColor: colors.bg,
        surfaceTintColor: Colors.transparent,
      ),
      body: Column(
        children: <Widget>[
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: <Widget>[
                MobileScanner(
                  controller: _controller,
                  errorBuilder: (context, error) => const _CameraUnavailable(),
                  onDetect: (capture) {
                    for (final barcode in capture.barcodes) {
                      final value = barcode.rawValue;
                      if (value != null && value.isNotEmpty) {
                        unawaited(_join(value));
                        return;
                      }
                    }
                  },
                ),
                IgnorePointer(
                  child: Center(
                    child: Container(
                      width: 232,
                      height: 232,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(AppRadii.rCard),
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                    ),
                  ),
                ),
                if (_busy)
                  Container(
                    color: colors.bg.withValues(alpha: 0.85),
                    alignment: Alignment.center,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        CircularProgressIndicator(color: colors.accent),
                        const SizedBox(height: AppSpacing.s16),
                        Text(
                          context.l10n.connectingToHost,
                          style: TextStyle(fontSize: 14, color: colors.ink2),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.s20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  if (_error != null) ...<Widget>[
                    NoticeBanner(
                      message: _error!,
                      tone: StatusTone.warning,
                      icon: Icons.error_outline,
                    ),
                    const SizedBox(height: AppSpacing.s12),
                  ],
                  TextField(
                    controller: _paste,
                    textCapitalization: TextCapitalization.characters,
                    style: const TextStyle(fontSize: 14),
                    decoration: InputDecoration(
                      labelText: context.l10n.pasteInviteOrCode,
                      hintText: context.l10n.pasteInviteOrCodeHint,
                      isDense: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppRadii.rControl),
                      ),
                    ),
                    onSubmitted: (value) => unawaited(_join(value)),
                  ),
                  const SizedBox(height: AppSpacing.s12),
                  SecondaryButton(
                    label: context.l10n.useThisLink,
                    icon: Icons.link,
                    onPressed: () => unawaited(_join(_paste.text)),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Keeps the screen usable when the camera is missing, denied or busy: the
/// paste field below still gets the player into the match.
class _CameraUnavailable extends StatelessWidget {
  const _CameraUnavailable();

  @override
  Widget build(BuildContext context) {
    final colors = WhoTookColors.of(context);
    return Container(
      color: colors.raised,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(AppSpacing.s24),
      child: NoticeBanner(
        message: context.l10n.cameraUnavailable,
        tone: StatusTone.warning,
        icon: Icons.no_photography_outlined,
      ),
    );
  }
}
