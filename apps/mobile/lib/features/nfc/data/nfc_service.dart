import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nfc_manager/ndef_record.dart';
import 'package:nfc_manager/nfc_manager.dart';
import 'package:nfc_manager/nfc_manager_android.dart';
import 'package:nfc_manager/nfc_manager_ios.dart';

class NfcReadResult {
  final String? url;
  final String? qrUid;
  final bool matchesProfile;

  const NfcReadResult({
    this.url,
    this.qrUid,
    required this.matchesProfile,
  });
}

/// Abstract hardware adapter so unit/widget/integration tests can run without
/// physical NFC chip hardware.
abstract class NfcAdapter {
  Future<NfcAvailability> checkAvailability();
  Future<void> writeNdef(NdefMessage message);
  Future<NdefMessage?> readNdef();
  Future<void> stopSession();
}

class PlatformNfcAdapter implements NfcAdapter {
  @override
  Future<NfcAvailability> checkAvailability() async {
    try {
      return await NfcManager.instance.checkAvailability();
    } catch (_) {
      return NfcAvailability.unsupported;
    }
  }

  @override
  Future<void> writeNdef(NdefMessage message) async {
    final completer = Completer<void>();
    await NfcManager.instance.startSession(
      pollingOptions: {NfcPollingOption.iso14443, NfcPollingOption.iso15693},
      alertMessageIos: 'Hold your NFC tag near the top of your iPhone.',
      onDiscovered: (NfcTag tag) async {
        try {
          if (defaultTargetPlatform == TargetPlatform.iOS) {
            final ndef = NdefIos.from(tag);
            if (ndef == null) {
              throw StateError('Tag does not support NDEF.');
            }
            await ndef.writeNdef(message);
          } else {
            final ndef = NdefAndroid.from(tag);
            if (ndef == null) {
              throw StateError('Tag does not support NDEF.');
            }
            if (!ndef.isWritable) {
              throw StateError('This NFC tag is read-only.');
            }
            if (message.byteLength > ndef.maxSize) {
              throw StateError('Tag storage is too small for this URL.');
            }
            await ndef.writeNdefMessage(message);
          }
          await NfcManager.instance.stopSession(
            alertMessageIos: 'Golden Hour NFC tag written!',
          );
          if (!completer.isCompleted) completer.complete();
        } catch (e) {
          await NfcManager.instance.stopSession(
            errorMessageIos: e.toString(),
          );
          if (!completer.isCompleted) completer.completeError(e);
        }
      },
    );
    return completer.future;
  }

  @override
  Future<NdefMessage?> readNdef() async {
    final completer = Completer<NdefMessage?>();
    await NfcManager.instance.startSession(
      pollingOptions: {NfcPollingOption.iso14443, NfcPollingOption.iso15693},
      alertMessageIos: 'Hold your Golden Hour NFC tag to verify.',
      onDiscovered: (NfcTag tag) async {
        try {
          NdefMessage? msg;
          if (defaultTargetPlatform == TargetPlatform.iOS) {
            final ndef = NdefIos.from(tag);
            msg = await ndef?.readNdef() ?? ndef?.cachedNdefMessage;
          } else {
            final ndef = NdefAndroid.from(tag);
            msg = await ndef?.getNdefMessage() ?? ndef?.cachedNdefMessage;
          }
          await NfcManager.instance.stopSession();
          if (!completer.isCompleted) completer.complete(msg);
        } catch (e) {
          await NfcManager.instance.stopSession(errorMessageIos: e.toString());
          if (!completer.isCompleted) completer.completeError(e);
        }
      },
    );
    return completer.future;
  }

  @override
  Future<void> stopSession() async {
    try {
      await NfcManager.instance.stopSession();
    } catch (_) {}
  }
}

class NfcService {
  static const String canonicalResponderBaseUrl =
      'https://goldenhr.pages.dev/p';

  static const Map<int, String> _uriPrefixMap = {
    0x00: '',
    0x01: 'http://www.',
    0x02: 'https://www.',
    0x03: 'http://',
    0x04: 'https://',
  };

  final NfcAdapter _adapter;

  NfcService({NfcAdapter? adapter})
      : _adapter = adapter ?? PlatformNfcAdapter();

  /// Builds canonical tag URL (`https://goldenhr.pages.dev/p/{uid}`).
  static String buildTagUrl(String uid,
      {String baseUrl = canonicalResponderBaseUrl}) {
    final cleanUid = uid.trim();
    final cleanBase = baseUrl.replaceAll(RegExp(r'/$'), '');
    return '$cleanBase/$cleanUid';
  }

  /// Extracts trailing QR UID segment from an emergency responder URL.
  static String? extractQrUid(String url) {
    final uri = Uri.tryParse(url.trim());
    if (uri == null || uri.pathSegments.isEmpty) return null;
    final nonEmpty = uri.pathSegments.where((s) => s.isNotEmpty).toList();
    if (nonEmpty.isEmpty) return null;
    return nonEmpty.last;
  }

  /// Encodes a URL into an NFC Forum Well-Known URI RTD NdefMessage.
  static NdefMessage createUriNdefMessage(String url) {
    final trimmed = url.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('NFC URL cannot be empty');
    }

    int prefixCode = 0x00;
    String remainder = trimmed;
    if (trimmed.startsWith('https://www.')) {
      prefixCode = 0x02;
      remainder = trimmed.substring('https://www.'.length);
    } else if (trimmed.startsWith('http://www.')) {
      prefixCode = 0x01;
      remainder = trimmed.substring('http://www.'.length);
    } else if (trimmed.startsWith('https://')) {
      prefixCode = 0x04;
      remainder = trimmed.substring('https://'.length);
    } else if (trimmed.startsWith('http://')) {
      prefixCode = 0x03;
      remainder = trimmed.substring('http://'.length);
    }

    final payload = Uint8List.fromList([prefixCode, ...utf8.encode(remainder)]);
    return NdefMessage(
      records: [
        NdefRecord(
          typeNameFormat: TypeNameFormat.wellKnown,
          type: Uint8List.fromList([0x55]), // 'U' URI RTD
          identifier: Uint8List(0),
          payload: payload,
        ),
      ],
    );
  }

  /// Parses the first URI record found inside an NdefMessage.
  static String? parseUriFromNdefMessage(NdefMessage? message) {
    if (message == null || message.records.isEmpty) return null;
    for (final record in message.records) {
      if (record.typeNameFormat == TypeNameFormat.wellKnown &&
          record.type.length == 1 &&
          record.type[0] == 0x55 &&
          record.payload.isNotEmpty) {
        final code = record.payload[0];
        final prefix = _uriPrefixMap[code] ?? '';
        final rest =
            utf8.decode(record.payload.sublist(1), allowMalformed: true);
        return '$prefix$rest';
      }
      if (record.typeNameFormat == TypeNameFormat.absoluteUri &&
          record.payload.isNotEmpty) {
        return utf8.decode(record.payload, allowMalformed: true);
      }
    }
    return null;
  }

  Future<NfcAvailability> checkAvailability() => _adapter.checkAvailability();

  Future<NdefMessage> writeEmergencyUrl(String uid) async {
    final url = buildTagUrl(uid);
    final message = createUriNdefMessage(url);
    await _adapter.writeNdef(message);
    return message;
  }

  Future<NfcReadResult> readAndVerifyTag({String? expectedQrUid}) async {
    final msg = await _adapter.readNdef();
    final url = parseUriFromNdefMessage(msg);
    final uid = url != null ? extractQrUid(url) : null;
    final matches = expectedQrUid != null &&
        expectedQrUid.isNotEmpty &&
        uid == expectedQrUid;
    return NfcReadResult(
      url: url,
      qrUid: uid,
      matchesProfile: matches,
    );
  }

  Future<void> cancelSession() => _adapter.stopSession();
}

final nfcServiceProvider = Provider<NfcService>((ref) {
  return NfcService();
});
