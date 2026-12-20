import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nfc_manager/nfc_manager.dart';

import '../../../core/theme/app_colors.dart';
import '../../qr/domain/qr_provider.dart';
import '../data/nfc_service.dart';
import '../../../core/localization/l10n.dart';

class NfcReadScreen extends ConsumerStatefulWidget {
  const NfcReadScreen({super.key});

  @override
  ConsumerState<NfcReadScreen> createState() => _NfcReadScreenState();
}

class _NfcReadScreenState extends ConsumerState<NfcReadScreen> {
  late final NfcService _nfcService;
  NfcAvailability? _availability;
  bool _isReading = false;
  NfcReadResult? _result;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _nfcService = ref.read(nfcServiceProvider);
    _checkNfc();
  }

  Future<void> _checkNfc() async {
    final availability = await _nfcService.checkAvailability();
    if (mounted) setState(() => _availability = availability);
  }

  Future<void> _scanTag(String? expectedUid) async {
    setState(() {
      _isReading = true;
      _errorMessage = null;
      _result = null;
    });

    try {
      final result =
          await _nfcService.readAndVerifyTag(expectedQrUid: expectedUid);
      if (!mounted) return;
      setState(() {
        _isReading = false;
        _result = result;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isReading = false;
        _errorMessage = e.toString().replaceAll('Exception: ', '');
      });
    }
  }

  @override
  void dispose() {
    _nfcService.cancelSession();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final expectedUid = ref.watch(qrNotifierProvider.select((s) => s.qrUid));
    final isEnabled = _availability == NfcAvailability.enabled;

    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.nfcVerifyNfcTag)),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.nfc_rounded,
                        size: 56,
                        color: AppColors.primary,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        context.l10n.nfcTapNfcTagToVerify,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        expectedUid != null
                            ? context.l10n
                                .nfcExpectedProfileUidExpecteduid(expectedUid)
                            : context.l10n.nfcScanTagToInspectStored,
                        style: const TextStyle(fontSize: 13),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        key: const Key('start_nfc_read_button'),
                        onPressed: (!isEnabled || _isReading)
                            ? null
                            : () => _scanTag(expectedUid),
                        icon: const Icon(Icons.search_rounded),
                        label: Text(_isReading
                            ? context.l10n.nfcScanning
                            : context.l10n.nfcScanNfcTag),
                      ),
                    ],
                  ),
                ),
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 16),
                Text(
                  _errorMessage!,
                  style: const TextStyle(color: AppColors.error),
                ),
              ],
              if (_result != null) ...[
                const SizedBox(height: 16),
                Card(
                  color: _result!.matchesProfile
                      ? AppColors.success.withValues(alpha: 0.1)
                      : AppColors.warning.withValues(alpha: 0.12),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              _result!.matchesProfile
                                  ? Icons.verified_rounded
                                  : Icons.warning_amber_rounded,
                              color: _result!.matchesProfile
                                  ? AppColors.success
                                  : AppColors.warning,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _result!.matchesProfile
                                  ? context.l10n.nfcVerifiedMatchesYourProfile
                                  : context.l10n.nfcScannedUrlDoesNotMatch,
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(context.l10n.nfcStoredUrl(
                            _result!.url ?? context.l10n.commonNone)),
                        Text(context.l10n.nfcDetectedUid(
                            _result!.qrUid ?? context.l10n.commonNotAvailable)),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
