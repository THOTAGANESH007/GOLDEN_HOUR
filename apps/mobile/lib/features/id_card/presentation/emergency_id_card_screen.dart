import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path_provider/path_provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:screenshot/screenshot.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../profile/domain/profile_provider.dart';
import '../../../core/localization/l10n.dart';

class EmergencyIdCardScreen extends ConsumerStatefulWidget {
  final Future<void> Function(Uint8List pngBytes)? onDownloadedPng;
  final Future<void> Function(Uint8List pngBytes)? onSharedPng;

  const EmergencyIdCardScreen({
    super.key,
    this.onDownloadedPng,
    this.onSharedPng,
  });

  @override
  ConsumerState<EmergencyIdCardScreen> createState() =>
      _EmergencyIdCardScreenState();
}

class _EmergencyIdCardScreenState extends ConsumerState<EmergencyIdCardScreen> {
  final ScreenshotController _screenshotController = ScreenshotController();
  bool _isExporting = false;

  Future<Uint8List?> _captureCardPng() async {
    return _screenshotController.capture(
      pixelRatio: 2.0,
      delay: Duration.zero,
    );
  }

  Future<void> _downloadCard() async {
    setState(() => _isExporting = true);
    try {
      final bytes = await _captureCardPng();
      if (bytes == null) {
        throw Exception('Could not render ID card PNG');
      }
      if (widget.onDownloadedPng != null) {
        await widget.onDownloadedPng!(bytes);
      } else {
        final dir = await getTemporaryDirectory();
        final file = File(
          '${dir.path}/golden_hour_id_card_${DateTime.now().millisecondsSinceEpoch}.png',
        );
        await file.writeAsBytes(bytes);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.l10n.idCardEmergencyIdCardSavedAs),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.idCardExportFailedE('$e'))),
        );
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  Future<void> _shareCard() async {
    final l = context.l10n;
    setState(() => _isExporting = true);
    try {
      final bytes = await _captureCardPng();
      if (bytes == null) {
        throw Exception('Could not render ID card PNG');
      }
      if (widget.onSharedPng != null) {
        await widget.onSharedPng!(bytes);
      } else {
        final dir = await getTemporaryDirectory();
        final file = File('${dir.path}/golden_hour_emergency_id.png');
        await file.writeAsBytes(bytes);
        await Share.shareXFiles(
          [XFile(file.path)],
          subject: l.idCardShareSubject,
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l.idCardShareFailedE('$e'))),
        );
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profileState = ref.watch(profileNotifierProvider);
    final profile = profileState.profile;
    final contacts = profileState.contacts;
    final ins = profile?.insuranceInfo;
    final qrData = profile?.qrUid != null && profile!.qrUid!.isNotEmpty
        ? '${AppConstants.defaultResponderWebUrl}/${profile.qrUid}'
        : AppConstants.defaultResponderWebUrl;

    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.idCardDigitalEmergencyIdCard),
        actions: [
          IconButton(
            tooltip: context.l10n.idCardEditInsurance,
            icon: const Icon(Icons.edit_note_rounded),
            onPressed: () => context.push('/profile/insurance'),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: AppSpacing.screenPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Screenshot(
                controller: _screenshotController,
                child: Container(
                  key: const Key('wallet_id_card_container'),
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFB71C1C), Color(0xFF880E4F)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.16),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header Row
                      Row(
                        children: [
                          const Icon(
                            Icons.health_and_safety_rounded,
                            color: Colors.white,
                            size: 26,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              context.l10n.idCardGoldenHourEmergencyId,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.8,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              profile?.bloodGroup ?? context.l10n.idCardBlood,
                              style: const TextStyle(
                                color: Color(0xFFB71C1C),
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Holder + Mini QR Row
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  profile?.fullName ??
                                      context.l10n.idCardPatientProfile,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  context.l10n.idCardAllergiesLine(
                                      (profile?.allergies ?? []).isEmpty
                                          ? context.l10n.idCardNoneListed
                                          : profile!.allergies.join(', ')),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  context.l10n.idCardContactsLine(contacts
                                          .isEmpty
                                      ? context.l10n.commonNone
                                      : contacts
                                          .take(2)
                                          .map((c) => '${c.name} (${c.phone})')
                                          .join(', ')),
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: QrImageView(
                              data: qrData,
                              size: 72,
                              backgroundColor: Colors.white,
                            ),
                          ),
                        ],
                      ),
                      const Divider(color: Colors.white30, height: 22),

                      // Insurance strip inside Wallet ID Card
                      Text(
                        ins == null
                            ? context.l10n.idCardInsuranceNotConfigured
                            : context.l10n.idCardInsuranceLine(
                                    ins.providerName, ins.policyNumber) +
                                (ins.validUntil != null
                                    ? context.l10n.idCardInsuranceExpiry(
                                        '${ins.validUntil}')
                                    : ''),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      key: const Key('download_id_card_button'),
                      onPressed: _isExporting ? null : _downloadCard,
                      icon: const Icon(Icons.download_rounded),
                      label: Text(context.l10n.idCardDownloadIdCard),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      key: const Key('share_id_card_button'),
                      onPressed: _isExporting ? null : _shareCard,
                      icon: const Icon(Icons.share_rounded),
                      label: Text(context.l10n.idCardShareCard),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.account_balance_wallet_outlined),
                  title: Text(context.l10n.idCardAddToGoogleWalletComing),
                  subtitle: Text(
                    context.l10n.idCardDownloadAsPngNowTo,
                    style: const TextStyle(fontSize: 12),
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
