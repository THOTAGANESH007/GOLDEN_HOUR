import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../../features/profile/data/profile_models.dart';

typedef PdfCacheDirProvider = Future<Directory> Function();
typedef PdfLogoLoader = Future<Uint8List?> Function();
typedef PdfShareFn = Future<void> Function(
  List<XFile> files, {
  String? subject,
  String? text,
});

class PdfReportService {
  static const int maxFileSizeBytes = 5 * 1024 * 1024; // 5 MB target ceiling
  static const String defaultLogoAssetPath = 'assets/images/app_icon.png';
  static const String disclaimerText =
      'MEDICAL & LEGAL DISCLAIMER: This Emergency Health Report is a self-declared summary generated directly by the user via Golden Hour. It is intended solely to assist first responders and does not replace certified clinical records or medical diagnosis. Handle shared files securely under DPDPA 2023.';

  final PdfCacheDirProvider _cacheDirProvider;
  final PdfLogoLoader _logoLoader;
  final PdfShareFn _shareFn;

  PdfReportService({
    PdfCacheDirProvider? cacheDirProvider,
    PdfLogoLoader? logoLoader,
    PdfShareFn? shareFn,
  })  : _cacheDirProvider = cacheDirProvider ?? getTemporaryDirectory,
        _logoLoader = logoLoader ?? _defaultLoadLogo,
        _shareFn = shareFn ?? _defaultShareFiles;

  static Future<Uint8List?> _defaultLoadLogo() async {
    try {
      final data = await rootBundle.load(defaultLogoAssetPath);
      return data.buffer.asUint8List();
    } catch (_) {
      return null;
    }
  }

  static Future<void> _defaultShareFiles(
    List<XFile> files, {
    String? subject,
    String? text,
  }) async {
    await Share.shareXFiles(files, subject: subject, text: text);
  }

  /// Generates an A4 Emergency Health Report PDF document for [profile] and [contacts].
  Future<Uint8List> generateHealthReportPdf({
    required PatientProfile profile,
    required List<EmergencyContact> contacts,
    DateTime? generatedAt,
    bool compress = true,
  }) async {
    final ts = (generatedAt ?? DateTime.now()).toUtc();
    final formattedDate = DateFormat('yyyy-MM-dd HH:mm').format(ts);
    final logoBytes = await _logoLoader();
    final logoImage =
        logoBytes != null && logoBytes.isNotEmpty ? pw.MemoryImage(logoBytes) : null;

    final doc = pw.Document(
      compress: compress,
      title: 'Golden Hour Emergency Health Report',
      author: 'Golden Hour App',
      subject: 'Emergency Medical Profile Summary',
    );

    final primaryRed = PdfColor.fromHex('#C62828');
    final softRed = PdfColor.fromHex('#FFEBEE');
    final slateDark = PdfColor.fromHex('#1F2937');
    final slateMuted = PdfColor.fromHex('#4B5563');
    final borderGrey = PdfColor.fromHex('#E5E7EB');
    final cardBg = PdfColor.fromHex('#F9FAFB');

    final displayName = (profile.fullName != null && profile.fullName!.trim().isNotEmpty)
        ? _asciiSafe(profile.fullName!)
        : 'Not Provided';
    final bloodGroup =
        (profile.bloodGroup != null && profile.bloodGroup!.trim().isNotEmpty)
            ? _asciiSafe(profile.bloodGroup!)
            : 'Unknown';

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        header: (context) => _buildHeader(
          logoImage: logoImage,
          primaryRed: primaryRed,
          slateMuted: slateMuted,
          borderGrey: borderGrey,
          formattedTimestamp: '$formattedDate UTC',
          qrUid: _asciiSafe(profile.qrUid ?? 'N/A'),
        ),
        footer: (context) => _buildFooter(
          context: context,
          slateMuted: slateMuted,
          borderGrey: borderGrey,
          formattedTimestamp: '$formattedDate UTC',
        ),
        build: (context) => [
          // Blood group + Patient Identity Card
          pw.Container(
            padding: const pw.EdgeInsets.all(14),
            decoration: pw.BoxDecoration(
              color: cardBg,
              borderRadius: pw.BorderRadius.circular(8),
              border: pw.Border.all(color: borderGrey),
            ),
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'PATIENT IDENTITY',
                        style: pw.TextStyle(
                          fontSize: 9,
                          fontWeight: pw.FontWeight.bold,
                          color: slateMuted,
                          letterSpacing: 1.0,
                        ),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        displayName,
                        style: pw.TextStyle(
                          fontSize: 16,
                          fontWeight: pw.FontWeight.bold,
                          color: slateDark,
                        ),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        'DOB: ${_asciiSafe(profile.dateOfBirth ?? 'Not specified')}'
                        '${profile.age != null ? ' (${profile.age} yrs)' : ''}'
                        '  |  Gender: ${_asciiSafe(profile.gender ?? 'Not specified')}',
                        style: pw.TextStyle(fontSize: 10, color: slateMuted),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        'Organ Donor: ${profile.isOrganDonor ? 'YES' : 'No'}'
                        '  |  Treating Doctor: ${_asciiSafe(profile.doctorName ?? 'Not listed')}'
                        '${profile.doctorPhone != null && profile.doctorPhone!.isNotEmpty ? ' (${_asciiSafe(profile.doctorPhone!)})' : ''}',
                        style: pw.TextStyle(fontSize: 10, color: slateMuted),
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(width: 12),
                pw.Container(
                  width: 82,
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 10,
                  ),
                  decoration: pw.BoxDecoration(
                    color: softRed,
                    borderRadius: pw.BorderRadius.circular(8),
                    border: pw.Border.all(color: primaryRed, width: 1.5),
                  ),
                  child: pw.Column(
                    children: [
                      pw.Text(
                        'BLOOD GROUP',
                        style: pw.TextStyle(
                          fontSize: 8,
                          fontWeight: pw.FontWeight.bold,
                          color: primaryRed,
                        ),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        bloodGroup,
                        style: pw.TextStyle(
                          fontSize: 20,
                          fontWeight: pw.FontWeight.bold,
                          color: primaryRed,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 16),

          // Allergies Section
          _buildSectionTitle('ALLERGIES & CRITICAL ALERTS', primaryRed),
          pw.SizedBox(height: 6),
          _buildListCard(
            items: profile.allergies,
            emptyText: 'No known allergies declared.',
            borderColor: primaryRed.shade(0.2),
            bgColor: softRed,
            textColor: slateDark,
          ),
          pw.SizedBox(height: 14),

          // Chronic Conditions Section
          _buildSectionTitle('CHRONIC CONDITIONS & MEDICAL HISTORY', slateDark),
          pw.SizedBox(height: 6),
          _buildListCard(
            items: [
              ...profile.chronicConditions,
              if (profile.pastSurgeries.isNotEmpty)
                'Past Surgeries: ${profile.pastSurgeries.join(', ')}',
              if (profile.implants.isNotEmpty)
                'Medical Implants: ${profile.implants.join(', ')}',
            ],
            emptyText: 'No chronic conditions, surgeries, or implants recorded.',
            borderColor: borderGrey,
            bgColor: cardBg,
            textColor: slateDark,
          ),
          pw.SizedBox(height: 14),

          // Medications Table
          _buildSectionTitle('CURRENT MEDICATIONS', slateDark),
          pw.SizedBox(height: 6),
          _buildMedicationsTable(
            medications: profile.medications,
            borderGrey: borderGrey,
            headerBg: cardBg,
            slateDark: slateDark,
            slateMuted: slateMuted,
          ),
          pw.SizedBox(height: 16),

          // Emergency Contacts Table
          _buildSectionTitle('EMERGENCY CONTACTS', slateDark),
          pw.SizedBox(height: 6),
          _buildContactsTable(
            contacts: contacts,
            borderGrey: borderGrey,
            headerBg: cardBg,
            slateDark: slateDark,
            slateMuted: slateMuted,
          ),
        ],
      ),
    );

    return doc.save();
  }

  /// Writes generated PDF bytes into the application temporary cache directory.
  Future<File> saveReportToCache({
    required PatientProfile profile,
    required List<EmergencyContact> contacts,
    Uint8List? existingBytes,
    String? fileName,
  }) async {
    final bytes = existingBytes ??
        await generateHealthReportPdf(profile: profile, contacts: contacts);
    final cacheDir = await _cacheDirProvider();
    if (!cacheDir.existsSync()) {
      cacheDir.createSync(recursive: true);
    }

    final safeId = (profile.qrUid ?? profile.id)
        .replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '');
    final resolvedName = fileName ??
        'golden_hour_health_report_${safeId.isEmpty ? 'profile' : safeId}.pdf';
    final file = File('${cacheDir.path}${Platform.pathSeparator}$resolvedName');
    file.writeAsBytesSync(bytes, flush: true);
    return file;
  }

  /// Saves report to cache and opens the OS share / email sheet.
  Future<File> shareHealthReport({
    required PatientProfile profile,
    required List<EmergencyContact> contacts,
    Uint8List? existingBytes,
  }) async {
    final file = await saveReportToCache(
      profile: profile,
      contacts: contacts,
      existingBytes: existingBytes,
    );
    await _shareFn(
      [XFile(file.path, mimeType: 'application/pdf')],
      subject: 'Golden Hour Emergency Health Report',
      text:
          'Emergency Health Report generated by Golden Hour for ${profile.fullName ?? 'Patient'}.',
    );
    return file;
  }

  pw.Widget _buildHeader({
    required pw.MemoryImage? logoImage,
    required PdfColor primaryRed,
    required PdfColor slateMuted,
    required PdfColor borderGrey,
    required String formattedTimestamp,
    required String qrUid,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.only(bottom: 10),
      margin: const pw.EdgeInsets.only(bottom: 14),
      decoration: pw.BoxDecoration(
        border: pw.Border(
          bottom: pw.BorderSide(color: primaryRed, width: 2),
        ),
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          if (logoImage != null) ...[
            pw.ClipRRect(
              horizontalRadius: 6,
              verticalRadius: 6,
              child: pw.Image(logoImage, width: 34, height: 34),
            ),
            pw.SizedBox(width: 10),
          ] else ...[
            pw.Container(
              width: 34,
              height: 34,
              alignment: pw.Alignment.center,
              decoration: pw.BoxDecoration(
                color: primaryRed,
                borderRadius: pw.BorderRadius.circular(6),
              ),
              child: pw.Text(
                'GH',
                style: pw.TextStyle(
                  color: PdfColors.white,
                  fontWeight: pw.FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ),
            pw.SizedBox(width: 10),
          ],
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'GOLDEN HOUR - EMERGENCY HEALTH REPORT',
                  style: pw.TextStyle(
                    fontSize: 13,
                    fontWeight: pw.FontWeight.bold,
                    color: primaryRed,
                  ),
                ),
                pw.SizedBox(height: 2),
                pw.Text(
                  'Universal Emergency Medical Summary  |  QR ID: $qrUid',
                  style: pw.TextStyle(fontSize: 9, color: slateMuted),
                ),
              ],
            ),
          ),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Text(
                'Generated',
                style: pw.TextStyle(fontSize: 8, color: slateMuted),
              ),
              pw.Text(
                formattedTimestamp,
                style: pw.TextStyle(
                  fontSize: 9,
                  fontWeight: pw.FontWeight.bold,
                  color: slateMuted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  pw.Widget _buildFooter({
    required pw.Context context,
    required PdfColor slateMuted,
    required PdfColor borderGrey,
    required String formattedTimestamp,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.only(top: 8),
      margin: const pw.EdgeInsets.only(top: 10),
      decoration: pw.BoxDecoration(
        border: pw.Border(top: pw.BorderSide(color: borderGrey)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            disclaimerText,
            style: pw.TextStyle(fontSize: 7.5, color: slateMuted, lineSpacing: 1.5),
          ),
          pw.SizedBox(height: 4),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'Generated on $formattedTimestamp',
                style: pw.TextStyle(fontSize: 8, color: slateMuted),
              ),
              pw.Text(
                'Page ${context.pageNumber} of ${context.pagesCount}',
                style: pw.TextStyle(fontSize: 8, color: slateMuted),
              ),
            ],
          ),
        ],
      ),
    );
  }

  pw.Widget _buildSectionTitle(String title, PdfColor color) {
    return pw.Text(
      title,
      style: pw.TextStyle(
        fontSize: 10.5,
        fontWeight: pw.FontWeight.bold,
        color: color,
        letterSpacing: 0.7,
      ),
    );
  }

  pw.Widget _buildListCard({
    required List<String> items,
    required String emptyText,
    required PdfColor borderColor,
    required PdfColor bgColor,
    required PdfColor textColor,
  }) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        color: bgColor,
        borderRadius: pw.BorderRadius.circular(6),
        border: pw.Border.all(color: borderColor),
      ),
      child: items.isEmpty
          ? pw.Text(
              emptyText,
              style: pw.TextStyle(fontSize: 10, color: textColor),
            )
          : pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: items
                  .map(
                    (item) => pw.Padding(
                      padding: const pw.EdgeInsets.only(bottom: 3),
                      child: pw.Text(
                        '- ${_asciiSafe(item)}',
                        style: pw.TextStyle(fontSize: 10, color: textColor),
                      ),
                    ),
                  )
                  .toList(),
            ),
    );
  }

  pw.Widget _buildMedicationsTable({
    required List<MedicationItem> medications,
    required PdfColor borderGrey,
    required PdfColor headerBg,
    required PdfColor slateDark,
    required PdfColor slateMuted,
  }) {
    if (medications.isEmpty) {
      return pw.Container(
        width: double.infinity,
        padding: const pw.EdgeInsets.all(10),
        decoration: pw.BoxDecoration(
          color: headerBg,
          borderRadius: pw.BorderRadius.circular(6),
          border: pw.Border.all(color: borderGrey),
        ),
        child: pw.Text(
          'No active medications listed.',
          style: pw.TextStyle(fontSize: 10, color: slateMuted),
        ),
      );
    }

    return pw.TableHelper.fromTextArray(
      border: pw.TableBorder.all(color: borderGrey),
      headerStyle: pw.TextStyle(
        fontSize: 9.5,
        fontWeight: pw.FontWeight.bold,
        color: slateDark,
      ),
      headerDecoration: pw.BoxDecoration(color: headerBg),
      cellStyle: pw.TextStyle(fontSize: 9.5, color: slateDark),
      cellPadding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      headers: const ['Medication', 'Dosage', 'Frequency'],
      data: medications
          .map(
            (m) => [
              _asciiSafe(m.name.isEmpty ? '-' : m.name),
              _asciiSafe(m.dosage.isEmpty ? '-' : m.dosage),
              _asciiSafe(m.frequency.isEmpty ? '-' : m.frequency),
            ],
          )
          .toList(),
    );
  }

  pw.Widget _buildContactsTable({
    required List<EmergencyContact> contacts,
    required PdfColor borderGrey,
    required PdfColor headerBg,
    required PdfColor slateDark,
    required PdfColor slateMuted,
  }) {
    if (contacts.isEmpty) {
      return pw.Container(
        width: double.infinity,
        padding: const pw.EdgeInsets.all(10),
        decoration: pw.BoxDecoration(
          color: headerBg,
          borderRadius: pw.BorderRadius.circular(6),
          border: pw.Border.all(color: borderGrey),
        ),
        child: pw.Text(
          'No emergency contacts added.',
          style: pw.TextStyle(fontSize: 10, color: slateMuted),
        ),
      );
    }

    return pw.TableHelper.fromTextArray(
      border: pw.TableBorder.all(color: borderGrey),
      headerStyle: pw.TextStyle(
        fontSize: 9.5,
        fontWeight: pw.FontWeight.bold,
        color: slateDark,
      ),
      headerDecoration: pw.BoxDecoration(color: headerBg),
      cellStyle: pw.TextStyle(fontSize: 9.5, color: slateDark),
      cellPadding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      headers: const ['Contact Name', 'Relationship', 'Phone', 'Alert Prefs'],
      data: contacts
          .map(
            (c) => [
              _asciiSafe(c.name),
              _asciiSafe(c.relation),
              _asciiSafe(c.phone),
              [
                if (c.whatsappEnabled) 'WhatsApp',
                if (c.notifyOnScan) 'QR Scan',
              ].join(', '),
            ],
          )
          .toList(),
    );
  }

  static String _asciiSafe(String input) {
    return input
        .replaceAll('—', '-')
        .replaceAll('–', '-')
        .replaceAll('•', '-')
        .replaceAll(RegExp(r'[^\x20-\x7E]'), '?');
  }
}

final pdfReportServiceProvider = Provider<PdfReportService>((ref) {
  return PdfReportService();
});
