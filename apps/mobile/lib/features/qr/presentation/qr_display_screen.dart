import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path_provider/path_provider.dart';
import 'package:screenshot/screenshot.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/widgets.dart';
import '../../profile/domain/profile_provider.dart';
import '../domain/qr_provider.dart';
import 'widgets/emergency_qr_card.dart';
import '../../../core/localization/l10n.dart';

/// The user's emergency QR: show it, share or preview it, write it to an
/// NFC tag, download it as a PNG card, or regenerate it.
class QRDisplayScreen extends ConsumerStatefulWidget {
  const QRDisplayScreen({super.key, this.onDownloadedQrPng});

  /// Receives the PNG instead of writing it to disk (used by tests).
  final Future<void> Function(Uint8List pngBytes)? onDownloadedQrPng;

  @override
  ConsumerState<QRDisplayScreen> createState() => _QRDisplayScreenState();
}

class _QRDisplayScreenState extends ConsumerState<QRDisplayScreen> {
  final _cardCapture = ScreenshotController();
  bool _downloading = false;

  Future<void> _downloadCard() async {
    final l = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _downloading = true);
    try {
      final png =
          await _cardCapture.capture(pixelRatio: 2.0, delay: Duration.zero);
      if (png == null) throw Exception('Unable to render QR card PNG');
      if (widget.onDownloadedQrPng != null) {
        await widget.onDownloadedQrPng!(png);
      } else {
        final dir = await getTemporaryDirectory();
        final name =
            'golden_hour_qr_card_${DateTime.now().millisecondsSinceEpoch}.png';
        await File('${dir.path}/$name').writeAsBytes(png);
      }
      messenger.showSnackBar(
        SnackBar(
          content: Text(l.qrPersonalizedQrCardSavedAs),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text(l.qrFailedToDownloadQrCard('$e'))),
      );
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  Future<void> _confirmRegenerate() async {
    final l = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.qrRegenerateQrCode),
        content: Text(
          l.qrThisWillPermanentlyDeactivateYour,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l.contactsCancel),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: Text(l.qrYesRegenerate),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final ok = await ref.read(qrNotifierProvider.notifier).regenerateQr();
    if (!mounted) return;
    final err = ref.read(qrNotifierProvider).errorMessage;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
            ok ? l.qrNewQrCodeGeneratedOld : (err ?? l.qrRegenerateFailed)),
        backgroundColor: ok ? AppColors.success : AppColors.error,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final qr = ref.watch(qrNotifierProvider);
    final profile = ref.watch(profileNotifierProvider.select((s) => s.profile));
    final isQrActive = profile?.qrIsActive ?? true;
    final hasQr = qr.qrUrl != null && qr.qrUrl!.isNotEmpty;
    final previewPath = qr.qrUid == null
        ? null
        : '/qr/preview?uid=${Uri.encodeQueryComponent(qr.qrUid!)}';

    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.qrEmergencyQrCode),
        leading: IconButton(
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.visibility_outlined),
            tooltip: context.l10n.qrPreviewResponderPage,
            onPressed:
                previewPath == null ? null : () => context.push(previewPath),
          ),
          IconButton(
            icon: const Icon(Icons.share_rounded),
            tooltip: context.l10n.qrShareQr,
            onPressed:
                qr.qrUrl != null ? () => context.push('/qr/share') : null,
          ),
        ],
      ),
      body: SafeArea(
        child: qr.isLoading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: AppSpacing.screenPadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (qr.isOffline) ...[
                      InfoBanner(
                        tone: AppTone.warning,
                        icon: Icons.offline_bolt_rounded,
                        message: context.l10n.qrViewingOfflineCachedQrCode,
                      ),
                      const SizedBox(height: 16),
                    ],
                    if (!isQrActive) ...[
                      InfoBanner(
                        tone: AppTone.error,
                        icon: Icons.warning_amber_rounded,
                        message: context.l10n.qrQrTagIsCurrentlyDeactivated,
                      ),
                      const SizedBox(height: 16),
                    ],
                    Screenshot(
                      controller: _cardCapture,
                      child: EmergencyQrCard(
                        qrUrl: qr.qrUrl,
                        qrUid: qr.qrUid,
                        fullName:
                            profile?.fullName ?? context.l10n.commonPatient,
                        bloodGroup: profile?.bloodGroup ?? 'Unknown',
                        photoUrl: (profile?.showPhoto ?? false)
                            ? profile?.photoUrl
                            : null,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () => context.push('/qr/share'),
                            icon: const Icon(Icons.share_rounded),
                            label: Text(context.l10n.qrShareSave),
                            style: FilledButton.styleFrom(
                                minimumSize: const Size.fromHeight(48)),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: previewPath == null
                                ? null
                                : () => context.push(previewPath),
                            icon: const Icon(Icons.preview_rounded),
                            label: Text(context.l10n.qrPreviewPage),
                            style: OutlinedButton.styleFrom(
                                minimumSize: const Size.fromHeight(48)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: qr.qrUid != null
                          ? () => context.push('/nfc/write')
                          : null,
                      icon: const Icon(Icons.nfc_rounded),
                      label: Text(context.l10n.nfcWriteNfcTag),
                      style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(48)),
                    ),
                    if (hasQr) ...[
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        key: const Key('download_qr_card_button'),
                        onPressed: _downloading ? null : _downloadCard,
                        icon: const Icon(Icons.download_rounded),
                        label: Text(_downloading
                            ? context.l10n.qrGeneratingPng
                            : context.l10n.qrDownloadQrCard),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Center(
                      child: TextButton.icon(
                        onPressed:
                            qr.isRegenerating ? null : _confirmRegenerate,
                        icon: qr.isRegenerating
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.refresh_rounded,
                                color: AppColors.error),
                        label: Text(
                          qr.isRegenerating
                              ? context.l10n.qrRegenerating
                              : context.l10n.qrRegenerateQrCode2,
                          style: const TextStyle(color: AppColors.error),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
      ),
    );
  }
}
