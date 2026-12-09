import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../shared/widgets/widgets.dart';

/// Living style guide for the design system. Run with:
///
///   flutter run -t lib/main_gallery.dart
///
/// Not part of the production app.
class DesignSystemGalleryApp extends StatefulWidget {
  const DesignSystemGalleryApp({super.key});

  @override
  State<DesignSystemGalleryApp> createState() => _DesignSystemGalleryAppState();
}

class _DesignSystemGalleryAppState extends State<DesignSystemGalleryApp> {
  ThemeMode _mode = ThemeMode.light;
  Color _accent = const Color(0xFFDC2626);

  static const _accents = <String, Color>{
    'Crimson': Color(0xFFDC2626),
    'Teal': Color(0xFF0F766E),
    'Indigo': Color(0xFF4F46E5),
  };

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Golden Hour — Design System',
      themeMode: _mode,
      theme: AppTheme.buildLightTheme(_accent),
      darkTheme: AppTheme.buildDarkTheme(_accent),
      home: _Gallery(
        mode: _mode,
        accent: _accent,
        accents: _accents,
        onMode: (m) => setState(() => _mode = m),
        onAccent: (c) => setState(() => _accent = c),
      ),
    );
  }
}

class _Gallery extends StatelessWidget {
  const _Gallery({
    required this.mode,
    required this.accent,
    required this.accents,
    required this.onMode,
    required this.onAccent,
  });

  final ThemeMode mode;
  final Color accent;
  final Map<String, Color> accents;
  final ValueChanged<ThemeMode> onMode;
  final ValueChanged<Color> onAccent;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Design system'),
        actions: [
          IconButton(
            tooltip: 'Toggle dark mode',
            icon: Icon(mode == ThemeMode.dark
                ? Icons.light_mode_rounded
                : Icons.dark_mode_rounded),
            onPressed: () => onMode(
                mode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.gutter, AppSpacing.sm, AppSpacing.gutter, 48),
            children: [
              _accentPicker(context),
              const SizedBox(height: AppSpacing.sectionGap),
              const _Sample(),
              const SizedBox(height: AppSpacing.sectionGap),
              const _Components(),
              const SizedBox(height: AppSpacing.sectionGap),
              const _TypeScale(),
              const SizedBox(height: AppSpacing.sectionGap),
              const _Palette(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _accentPicker(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.sm,
      children: [
        for (final e in accents.entries)
          ChoiceChip(
            label: Text(e.key),
            selected: e.value == accent,
            onSelected: (_) => onAccent(e.value),
            avatar: CircleAvatar(backgroundColor: e.value, radius: 7),
          ),
      ],
    );
  }
}

/// A realistic composition, to judge the components together.
class _Sample extends StatelessWidget {
  const _Sample();

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader(
            title: 'Sample composition',
            subtitle: 'How the pieces look together'),
        AppCard(
          child: Row(
            children: [
              const AppAvatar(name: 'Ganesh Thota', size: 52),
              const SizedBox(width: AppSpacing.md - 2),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Ganesh Thota', style: context.text.titleMedium),
                    const SizedBox(height: 2),
                    Text('Blood group O+  ·  Organ donor',
                        style: context.text.bodySmall),
                  ],
                ),
              ),
              const StatusPill(
                  label: 'QR active',
                  icon: Icons.check_rounded,
                  type: StatusPillType.success),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        const InfoBanner(
          tone: AppTone.warning,
          title: 'Your profile is 70% complete',
          message: 'Add allergies and current medications so responders can treat you safely.',
          actionLabel: 'Complete profile',
          onAction: _noop,
        ),
        const SizedBox(height: AppSpacing.md),
        Material(
          color: tokens.emergency,
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
          child: InkWell(
            onTap: () {},
            borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md + 2),
              child: Row(
                children: [
                  Icon(Icons.sos_rounded, color: tokens.onEmergency, size: 32),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Emergency SOS',
                            style: context.text.titleMedium
                                ?.copyWith(color: tokens.onEmergency)),
                        Text('Hold for 3 seconds to alert your contacts',
                            style: context.text.bodySmall?.copyWith(
                                color: tokens.onEmergency
                                    .withValues(alpha: 0.9))),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        const Row(
          children: [
            Expanded(child: QuickActionTile(icon: Icons.qr_code_2_rounded, label: 'My QR', onTap: _noop)),
            SizedBox(width: AppSpacing.sm + 4),
            Expanded(child: QuickActionTile(icon: Icons.local_hospital_rounded, label: 'Nearby help', tone: AppTone.emergency, onTap: _noop)),
            SizedBox(width: AppSpacing.sm + 4),
            Expanded(child: QuickActionTile(icon: Icons.medication_rounded, label: 'Reminders', tone: AppTone.info, onTap: _noop, badgeCount: 2)),
          ],
        ),
        const SizedBox(height: AppSpacing.sectionGap - 8),
        const SectionHeader(title: 'Emergency contacts', actionLabel: 'Manage', onAction: _noop),
        const AppListGroup(children: [
          AppListRow(
            leading: AppAvatar(name: 'Madhu Thota', size: 40),
            title: 'Madhu Thota',
            subtitle: 'Mother  ·  +91 98•• ••• 210',
            trailing: StatusPill(label: 'WhatsApp', type: StatusPillType.success),
            onTap: _noop,
          ),
          AppListRow(
            leading: AppAvatar(name: 'Ravi Kumar', size: 40),
            title: 'Ravi Kumar',
            subtitle: 'Brother  ·  +91 90•• ••• 455',
            onTap: _noop,
          ),
        ]),
      ],
    );
  }
}

class _Components extends StatelessWidget {
  const _Components();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader(title: 'Components'),
        const GoldenButton(label: 'Primary', icon: Icons.check_rounded, onPressed: _noop),
        const SizedBox(height: AppSpacing.sm),
        const GoldenButton(label: 'Secondary', variant: GoldenButtonVariant.secondary, onPressed: _noop),
        const SizedBox(height: AppSpacing.sm),
        const GoldenButton(label: 'Outlined', variant: GoldenButtonVariant.outlined, onPressed: _noop),
        const SizedBox(height: AppSpacing.sm),
        const GoldenButton(label: 'Saving…', isLoading: true, onPressed: _noop),
        const SizedBox(height: AppSpacing.md),
        const Wrap(spacing: AppSpacing.sm, runSpacing: AppSpacing.sm, children: [
          StatusPill(label: 'Delivered', type: StatusPillType.success),
          StatusPill(label: 'Pending', type: StatusPillType.warning),
          StatusPill(label: 'Failed', type: StatusPillType.error),
          StatusPill(label: 'Info', type: StatusPillType.info),
          StatusPill(label: 'Draft', type: StatusPillType.neutral),
          StatusPill(label: 'Solid', type: StatusPillType.success, isSolid: true),
        ]),
        const SizedBox(height: AppSpacing.md),
        for (final tone in [AppTone.success, AppTone.info, AppTone.error]) ...[
          InfoBanner(tone: tone, message: '${tone.name[0].toUpperCase()}${tone.name.substring(1)} banner message.'),
          const SizedBox(height: AppSpacing.sm),
        ],
        const SizedBox(height: AppSpacing.sm),
        const AppCard(
          child: Column(children: [
            KeyValueRow(label: 'Blood group', value: 'O+', emphasize: true, icon: Icons.bloodtype_rounded),
            Divider(),
            KeyValueRow(label: 'Allergies', value: 'Penicillin', icon: Icons.warning_amber_rounded),
            Divider(),
            KeyValueRow(label: 'Medications', value: null, emptyText: 'None recorded', icon: Icons.medication_rounded),
          ]),
        ),
        const SizedBox(height: AppSpacing.md),
        const AppListGroup(children: [
          AppListRow(title: 'Notifications', subtitle: 'Push, WhatsApp and SMS alerts', icon: Icons.notifications_rounded, onTap: _noop),
          AppListRow(title: 'Privacy', subtitle: 'What responders can see', icon: Icons.lock_rounded, tone: AppTone.success, onTap: _noop),
          AppListRow(title: 'Delete account', icon: Icons.delete_outline_rounded, destructive: true, onTap: _noop),
        ]),
        const SizedBox(height: AppSpacing.md),
        const AppCard(
          padding: EdgeInsets.zero,
          child: Column(children: [SkeletonListRow(), SkeletonListRow()]),
        ),
        const SizedBox(height: AppSpacing.md),
        const AppCard(
          child: EmptyStateWidget(
            icon: Icons.folder_open_rounded,
            title: 'No medical records yet',
            description: 'Prescriptions and reports you upload will appear here.',
            buttonLabel: 'Upload a document',
            buttonIcon: Icons.upload_rounded,
            onButtonPressed: _noop,
          ),
        ),
      ],
    );
  }
}

class _TypeScale extends StatelessWidget {
  const _TypeScale();

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    final roles = <String, TextStyle?>{
      'displaySmall 32': t.displaySmall,
      'headlineMedium 24': t.headlineMedium,
      'headlineSmall 20': t.headlineSmall,
      'titleLarge 18': t.titleLarge,
      'titleMedium 16': t.titleMedium,
      'titleSmall 14': t.titleSmall,
      'bodyLarge 16': t.bodyLarge,
      'bodyMedium 14': t.bodyMedium,
      'bodySmall 12': t.bodySmall,
      'labelLarge 15': t.labelLarge,
      'labelSmall 11': t.labelSmall,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader(title: 'Type scale'),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final e in roles.entries)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Text(e.key, style: e.value),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Palette extends StatelessWidget {
  const _Palette();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.tokens;
    final swatches = <String, Color>{
      'primary': c.primary,
      'primaryContainer': c.primaryContainer,
      'surface': c.surface,
      'surfaceContainerHigh': c.surfaceContainerHigh,
      'onSurface': c.onSurface,
      'onSurfaceVariant': c.onSurfaceVariant,
      'emergency': t.emergency,
      'success': t.success,
      'warning': t.warning,
      'info': t.info,
      'textMuted': t.textMuted,
      'border': t.border,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader(title: 'Colour roles'),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final e in swatches.entries)
              SizedBox(
                width: 120,
                child: Row(
                  children: [
                    Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        color: e.value,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: t.border),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                        child: Text(e.key,
                            style: context.text.labelSmall,
                            overflow: TextOverflow.ellipsis)),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}

void _noop() {}
