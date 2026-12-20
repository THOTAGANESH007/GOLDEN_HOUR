import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

import '../../../core/services/pdf_report_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../profile/data/profile_models.dart';
import '../../profile/domain/profile_provider.dart';
import '../../../core/localization/l10n.dart';

class HealthReportScreen extends ConsumerStatefulWidget {
  final Widget Function(
    BuildContext context,
    Future<Uint8List> Function(PdfPageFormat format) buildPdf,
  )? previewBuilder;

  const HealthReportScreen({
    super.key,
    this.previewBuilder,
  });

  @override
  ConsumerState<HealthReportScreen> createState() => _HealthReportScreenState();
}

class _HealthReportScreenState extends ConsumerState<HealthReportScreen> {
  Uint8List? _cachedBytes;
  bool _isBusy = false;

  Future<Uint8List> _buildReportBytes(
    PatientProfile profile,
    List<EmergencyContact> contacts,
  ) async {
    final service = ref.read(pdfReportServiceProvider);
    final bytes = await service.generateHealthReportPdf(
      profile: profile,
      contacts: contacts,
    );
    _cachedBytes = bytes;
    return bytes;
  }

  Future<void> _saveToCache(
    PatientProfile profile,
    List<EmergencyContact> contacts,
  ) async {
    setState(() => _isBusy = true);
    try {
      final service = ref.read(pdfReportServiceProvider);
      final file = await service.saveReportToCache(
        profile: profile,
        contacts: contacts,
        existingBytes: _cachedBytes,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.l10n
              .profileReportSavedInCacheFile(file.uri.pathSegments.last)),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.l10n.profileCouldNotSavePdfE('$e')),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _shareReport(
    PatientProfile profile,
    List<EmergencyContact> contacts,
  ) async {
    setState(() => _isBusy = true);
    try {
      final service = ref.read(pdfReportServiceProvider);
      await service.shareHealthReport(
        profile: profile,
        contacts: contacts,
        existingBytes: _cachedBytes,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.l10n.profileCouldNotSharePdfE('$e')),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profileState = ref.watch(profileNotifierProvider);
    final profile = profileState.profile ??
        const PatientProfile(id: 'local-profile', userId: 'local-user');
    final contacts = profileState.contacts;

    Future<Uint8List> buildCallback(PdfPageFormat _) =>
        _buildReportBytes(profile, contacts);

    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.profileHealthReportPdf),
        actions: [
          IconButton(
            icon: const Icon(Icons.download_outlined),
            tooltip: context.l10n.profileSaveToCache,
            onPressed: _isBusy ? null : () => _saveToCache(profile, contacts),
          ),
          IconButton(
            icon: const Icon(Icons.share_outlined),
            tooltip: context.l10n.profileSharePdf,
            onPressed: _isBusy ? null : () => _shareReport(profile, contacts),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: widget.previewBuilder != null
                ? widget.previewBuilder!(context, buildCallback)
                : PdfPreview(
                    build: buildCallback,
                    canChangeOrientation: false,
                    canChangePageFormat: false,
                    canDebug: false,
                    pdfFileName: 'golden_hour_health_report.pdf',
                    loadingWidget: const Center(
                      child: CircularProgressIndicator(),
                    ),
                  ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                border: Border(
                  top: BorderSide(
                    color:
                        Theme.of(context).dividerColor.withValues(alpha: 0.3),
                  ),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _isBusy
                          ? null
                          : () => _saveToCache(profile, contacts),
                      icon: const Icon(Icons.save_alt_rounded, size: 18),
                      label: Text(context.l10n.profileSavePdf),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _isBusy
                          ? null
                          : () => _shareReport(profile, contacts),
                      icon: const Icon(Icons.ios_share_rounded, size: 18),
                      label: Text(context.l10n.profileShareEmail),
                    ),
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
