import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nfc_manager/nfc_manager.dart';

import '../../../core/theme/app_colors.dart';
import '../../qr/domain/qr_provider.dart';
import '../data/nfc_service.dart';
import '../../../core/localization/l10n.dart';

class NfcWriteScreen extends ConsumerStatefulWidget {
  const NfcWriteScreen({super.key});

  @override
  ConsumerState<NfcWriteScreen> createState() => _NfcWriteScreenState();
}

class _NfcWriteScreenState extends ConsumerState<NfcWriteScreen> {
  late final NfcService _nfcService;
  NfcAvailability? _availability;
  bool _isWriting = false;
  String? _statusMessage;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _nfcService = ref.read(nfcServiceProvider);
    _checkNfc();
  }

  Future<void> _checkNfc() async {
    final availability = await _nfcService.checkAvailability();
    if (mounted) {
      setState(() => _availability = availability);
    }
  }

  Future<void> _startWrite(String qrUid) async {
    final l = context.l10n;
    setState(() {
      _isWriting = true;
      _errorMessage = null;
      _statusMessage = l.nfcHoldTag;
    });

    try {
      await _nfcService.writeEmergencyUrl(qrUid);
      if (!mounted) return;
      setState(() {
        _isWriting = false;
        _statusMessage = l.nfcTagWritten;
      });
      await _showConfirmationDialog(qrUid);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isWriting = false;
        _statusMessage = null;
        _errorMessage = e.toString().replaceAll('Exception: ', '');
      });
    }
  }

  Future<void> _showConfirmationDialog(String qrUid) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.check_circle_rounded,
                color: AppColors.success, size: 28),
            const SizedBox(width: 10),
            Expanded(child: Text(context.l10n.nfcNfcTagReady)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.l10n.nfcYourGoldenHourEmergencyProfile,
            ),
            const SizedBox(height: 8),
            SelectableText(
              NfcService.buildTagUrl(qrUid),
              style: const TextStyle(
                fontFamily: 'monospace',
                fontSize: 12,
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(context.l10n.nfcDone),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.of(ctx).pop();
              context.push('/nfc/read');
            },
            icon: const Icon(Icons.verified_outlined, size: 18),
            label: Text(context.l10n.nfcVerifyTag),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _nfcService.cancelSession();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final qrUid = ref.watch(qrNotifierProvider.select((s) => s.qrUid));
    final theme = Theme.of(context);
    final isNfcEnabled = _availability == NfcAvailability.enabled;

    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.nfcWriteNfcEmergencyTag),
        actions: [
          IconButton(
            icon: const Icon(Icons.nfc_rounded),
            tooltip: context.l10n.nfcReadVerifyTag,
            onPressed: () => context.push('/nfc/read'),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_availability != null && !isNfcEnabled)
                Container(
                  key: const Key('nfc_unavailable_banner'),
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.warning.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.warning.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.nfc_rounded, color: AppColors.warning),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _availability == NfcAvailability.disabled
                              ? context.l10n.nfcNfcIsTurnedOffOn
                              : context.l10n.nfcNfcHardwareIsNotSupported,
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      AnimatedScale(
                        scale: _isWriting ? 1.12 : 1.0,
                        duration: const Duration(milliseconds: 350),
                        child: Container(
                          width: 84,
                          height: 84,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.primary.withValues(alpha: 0.12),
                          ),
                          child: const Icon(
                            Icons.contactless_rounded,
                            color: AppColors.primary,
                            size: 46,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        context.l10n.nfcProgramEmergencyTag,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        qrUid != null && qrUid.isNotEmpty
                            ? context.l10n
                                .nfcEncodesNfcserviceBuildtagurlQruidInto(
                                    NfcService.buildTagUrl(qrUid))
                            : context.l10n.nfcGenerateYourQrCodeFirst,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.7),
                        ),
                      ),
                      const SizedBox(height: 18),
                      if (_statusMessage != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text(
                            _statusMessage!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: AppColors.info,
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      if (_errorMessage != null)
                        Container(
                          key: const Key('nfc_write_error'),
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.errorLight,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            _errorMessage!,
                            style: const TextStyle(
                              color: AppColors.error,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          key: const Key('start_nfc_write_button'),
                          onPressed: (!isNfcEnabled ||
                                  _isWriting ||
                                  qrUid == null ||
                                  qrUid.isEmpty)
                              ? null
                              : () => _startWrite(qrUid),
                          icon: _isWriting
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.nfc_rounded),
                          label: Text(_isWriting
                              ? context.l10n.nfcWaitingForTag
                              : context.l10n.nfcWriteNfcTag),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.l10n.nfcCompatibleTagsNtag213Ntag215,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          Chip(
                            avatar: const Icon(Icons.watch_rounded, size: 16),
                            label: Text(context.l10n.nfcWristband),
                          ),
                          Chip(
                            avatar:
                                const Icon(Icons.credit_card_rounded, size: 16),
                            label: Text(context.l10n.nfcWalletCard),
                          ),
                          Chip(
                            avatar: const Icon(Icons.vpn_key_rounded, size: 16),
                            label: Text(context.l10n.nfcKeychain),
                          ),
                          Chip(
                            avatar: const Icon(Icons.sports_motorsports_rounded,
                                size: 16),
                            label: Text(context.l10n.nfcHelmetSticker),
                          ),
                        ],
                      ),
                    ],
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
