import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nfc_manager/nfc_manager.dart';

import '../../../core/theme/app_colors.dart';
import '../../qr/domain/qr_provider.dart';
import '../data/nfc_service.dart';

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
    setState(() {
      _isWriting = true;
      _errorMessage = null;
      _statusMessage = 'Hold an NTAG213 / NTAG215 tag against the back of your phone...';
    });

    try {
      await _nfcService.writeEmergencyUrl(qrUid);
      if (!mounted) return;
      setState(() {
        _isWriting = false;
        _statusMessage = 'Tag written successfully!';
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
        title: const Row(
          children: [
            Icon(Icons.check_circle_rounded, color: AppColors.success, size: 28),
            SizedBox(width: 10),
            Expanded(child: Text('NFC Tag Ready!')),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Your Golden Hour emergency profile link is now stored on the NFC tag:',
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
            child: const Text('Done'),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.of(ctx).pop();
              context.push('/nfc/read');
            },
            icon: const Icon(Icons.verified_outlined, size: 18),
            label: const Text('Verify Tag'),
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
        title: const Text('Write NFC Emergency Tag'),
        actions: [
          IconButton(
            icon: const Icon(Icons.nfc_rounded),
            tooltip: 'Read & Verify Tag',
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
                              ? 'NFC is turned off on this device. Enable NFC in System Settings to write tags.'
                              : 'NFC hardware is not supported on this device.',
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
                        'Program Emergency Tag',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        qrUid != null && qrUid.isNotEmpty
                            ? 'Encodes ${NfcService.buildTagUrl(qrUid)} into an NDEF record.'
                            : 'Generate your QR code first before writing an NFC tag.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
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
                              ? 'Waiting for Tag...'
                              : 'Write NFC Tag'),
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
                        'Compatible Tags (NTAG213 / NTAG215)',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          Chip(
                            avatar: Icon(Icons.watch_rounded, size: 16),
                            label: Text('Wristband'),
                          ),
                          Chip(
                            avatar: Icon(Icons.credit_card_rounded, size: 16),
                            label: Text('Wallet Card'),
                          ),
                          Chip(
                            avatar: Icon(Icons.vpn_key_rounded, size: 16),
                            label: Text('Keychain'),
                          ),
                          Chip(
                            avatar: Icon(Icons.sports_motorsports_rounded, size: 16),
                            label: Text('Helmet Sticker'),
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
