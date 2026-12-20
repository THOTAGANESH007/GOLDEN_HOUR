import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_hour/l10n/app_localizations.dart';

Map<String, dynamic> _arb(String lang) =>
    jsonDecode(File('lib/l10n/app_$lang.arb').readAsStringSync())
        as Map<String, dynamic>;

/// Message keys (skipping @metadata and @@locale).
Iterable<String> _keys(Map<String, dynamic> arb) =>
    arb.keys.where((k) => !k.startsWith('@'));

/// Top-level placeholder names in an ICU message, e.g. {name}, {count, plural…}.
Set<String> _placeholders(String message) {
  final out = <String>{};
  var depth = 0;
  for (var i = 0; i < message.length; i++) {
    final c = message[i];
    if (c == '{') {
      if (depth == 0) {
        final m = RegExp(r'\{(\w+)').matchAsPrefix(message, i);
        if (m != null) out.add(m.group(1)!);
      }
      depth++;
    } else if (c == '}') {
      depth--;
    }
  }
  return out;
}

void main() {
  final en = _arb('en');

  for (final lang in ['hi', 'te']) {
    group('$lang translations', () {
      final other = _arb(lang);

      test('cover every English key', () {
        final missing = _keys(en).where((k) => !other.containsKey(k)).toList();
        expect(missing, isEmpty, reason: 'untranslated keys in app_$lang.arb');
      });

      test('use the same placeholders as English', () {
        final mismatched = <String>[];
        for (final k in _keys(en)) {
          final v = other[k];
          if (v is! String) continue;
          if (!_placeholders(v).containsAll(_placeholders(en[k] as String))) {
            mismatched.add(k);
          }
        }
        expect(mismatched, isEmpty,
            reason: 'translation drops a {placeholder} the code passes in');
      });

      test('contain no empty strings', () {
        final empty =
            _keys(other).where((k) => (other[k] as String).trim().isEmpty);
        expect(empty, isEmpty);
      });
    });
  }

  test('plurals pick the right form', () {
    final enL = lookupAppLocalizations(const Locale('en'));
    final teL = lookupAppLocalizations(const Locale('te'));
    final hiL = lookupAppLocalizations(const Locale('hi'));

    expect(enL.syncPendingTooltip('Synced', 1),
        'Synced • 1 pending change (tap to sync)');
    expect(enL.syncPendingTooltip('Synced', 3),
        'Synced • 3 pending changes (tap to sync)');
    expect(teL.remindersDosesTaken(1), '1 మోతాదు తీసుకున్నారు');
    expect(teL.remindersDosesTaken(2), '2 మోతాదులు తీసుకున్నారు');
    expect(hiL.remindersDosesTaken(2), '2 खुराक ली गई');
  });
}
