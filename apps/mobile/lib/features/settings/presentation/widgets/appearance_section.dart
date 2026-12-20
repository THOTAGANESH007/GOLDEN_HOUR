import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/locale_provider.dart';
import '../../../../core/theme/theme_customizer.dart';
import '../../../../core/theme/theme_provider.dart';
import 'settings_account_card.dart';
import '../../../../core/localization/l10n.dart';

/// Theme mode, accent colour and app language.
class AppearanceSection extends ConsumerWidget {
  const AppearanceSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final activeAccent = ref.watch(accentColorProvider);
    final accentOptions = ref.watch(accentOptionsProvider);
    final activeOption = ThemeCustomizer.fromColor(activeAccent);
    final currentLocale = ref.watch(localeProvider);
    final supportedLanguages = ref.watch(supportedLanguagesProvider);
    final activeLanguage = AppLocales.fromCode(currentLocale.languageCode);
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.7);
    final divider = Divider(
      height: 1,
      color: theme.colorScheme.outline.withValues(alpha: 0.15),
    );

    void setMode(ThemeMode m) =>
        ref.read(themeModeProvider.notifier).setThemeMode(m);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SettingsSectionLabel(l10n.appearanceAndTheme),
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
                color: theme.colorScheme.outline.withValues(alpha: 0.18)),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Theme mode
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: activeAccent.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(Icons.palette_outlined,
                          color: activeAccent, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.l10n.themeMode,
                            style: const TextStyle(
                                fontSize: 14, fontWeight: FontWeight.w600),
                          ),
                          Text(
                            switch (themeMode) {
                              ThemeMode.system => context.l10n.systemDefault,
                              ThemeMode.dark => context.l10n.highContrastDark,
                              ThemeMode.light => context.l10n.daylightLight,
                            },
                            style: TextStyle(fontSize: 12, color: muted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _SegmentedTrack(
                  children: [
                    for (final (id, label, icon, mode) in [
                      (
                        'System',
                        l10n.system,
                        Icons.brightness_auto_rounded,
                        ThemeMode.system
                      ),
                      (
                        'Light',
                        l10n.light,
                        Icons.light_mode_rounded,
                        ThemeMode.light
                      ),
                      (
                        'Dark',
                        l10n.dark,
                        Icons.dark_mode_rounded,
                        ThemeMode.dark
                      ),
                    ])
                      _SegmentButton(
                        key: ValueKey('theme_mode_$id'),
                        semanticLabel: l10n.settingsTitleTheme(label),
                        selected: themeMode == mode,
                        accent: theme.colorScheme.primary,
                        onTap: () => setMode(mode),
                        leading: Icon(icon, size: 16),
                        label: label,
                        fontSize: 13,
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                divider,
                const SizedBox(height: 16),

                // Accent colour
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        context.l10n.accentColor,
                        style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w600),
                      ),
                    ),
                    Flexible(
                      child: Text(
                        activeOption.name,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: activeAccent,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 52,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: accentOptions.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 12),
                    itemBuilder: (_, index) {
                      final option = accentOptions[index];
                      return _AccentSwatch(
                        option: option,
                        selected: option.id == activeOption.id,
                        onTap: () => ref
                            .read(accentColorProvider.notifier)
                            .setAccentColor(option),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 20),
                divider,
                const SizedBox(height: 16),

                // Language
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.translate_rounded, size: 18, color: muted),
                        const SizedBox(width: 8),
                        Text(
                          l10n.language,
                          style: const TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                    Text(
                      activeLanguage.nativeName,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: activeAccent,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _SegmentedTrack(
                  children: [
                    for (final lang in supportedLanguages)
                      _SegmentButton(
                        key: ValueKey('language_${lang.code}'),
                        semanticLabel:
                            context.l10n.settingsLangNameLanguage(lang.name),
                        selected: lang.code == currentLocale.languageCode,
                        accent: activeAccent,
                        onTap: () => ref
                            .read(localeProvider.notifier)
                            .setLocale(lang.code),
                        leading: Text(lang.flag,
                            style: const TextStyle(fontSize: 14)),
                        label: lang.nativeName,
                        fontSize: 12,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Rounded grey track that holds a row of [_SegmentButton]s.
class _SegmentedTrack extends StatelessWidget {
  const _SegmentedTrack({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.all(4),
      child: Row(
        children: [for (final c in children) Expanded(child: c)],
      ),
    );
  }
}

/// One option in a segmented control; the selected one is raised and
/// tinted with [accent].
class _SegmentButton extends StatelessWidget {
  const _SegmentButton({
    super.key,
    required this.semanticLabel,
    required this.selected,
    required this.accent,
    required this.onTap,
    required this.leading,
    required this.label,
    required this.fontSize,
  });

  final String semanticLabel;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;
  final Widget leading;
  final String label;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color =
        selected ? accent : theme.colorScheme.onSurface.withValues(alpha: 0.7);

    return Semantics(
      label: semanticLabel,
      button: true,
      selected: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: selected ? theme.colorScheme.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: IconTheme.merge(
            data: IconThemeData(color: color),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                leading,
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: fontSize,
                      fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                      color: color,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A round colour swatch; the selected one has a ring, glow and tick.
class _AccentSwatch extends StatelessWidget {
  const _AccentSwatch({
    required this.option,
    required this.selected,
    required this.onTap,
  });

  final AccentColorOption option;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: context.l10n.settingsAccentColorOptionName(option.name),
      button: true,
      selected: selected,
      child: GestureDetector(
        key: ValueKey('accent_color_${option.id}'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: option.color,
            shape: BoxShape.circle,
            border: Border.all(
              color: selected
                  ? Theme.of(context).colorScheme.onSurface
                  : Colors.transparent,
              width: selected ? 3 : 0,
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: option.color.withValues(alpha: 0.4),
                      blurRadius: 8,
                      spreadRadius: 2,
                    ),
                  ]
                : null,
          ),
          child: selected
              ? const Center(
                  child:
                      Icon(Icons.check_rounded, color: Colors.white, size: 24),
                )
              : null,
        ),
      ),
    );
  }
}
