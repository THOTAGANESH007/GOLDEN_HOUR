import 'package:flutter/widgets.dart';

import '../../l10n/app_localizations.dart';

export '../../l10n/app_localizations.dart';

extension L10nContext on BuildContext {
  /// Localized strings for the current locale.
  ///
  /// Falls back to English when no `AppLocalizations` delegate is in the tree
  /// (e.g. widget tests that build a bare `MaterialApp`), instead of throwing.
  AppLocalizations get l10n =>
      AppLocalizations.of(this) ?? lookupAppLocalizations(const Locale('en'));
}
