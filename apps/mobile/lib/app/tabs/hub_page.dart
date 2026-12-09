import 'package:flutter/material.dart';

import '../../shared/widgets/widgets.dart';

/// One navigation entry on a hub page.
class HubItem {
  const HubItem({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.route,
    this.tone,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final String route;
  final AppTone? tone;
}

/// A titled group of [HubItem]s.
class HubSection {
  const HubSection({required this.title, required this.items});

  final String title;
  final List<HubItem> items;
}

/// Shared layout for tab root pages: a large title that collapses into the
/// app bar on scroll, an optional header, then grouped navigation rows.
class HubPage extends StatelessWidget {
  const HubPage({
    super.key,
    required this.title,
    required this.sections,
    required this.onOpen,
    this.subtitle,
    this.header,
  });

  final String title;
  final String? subtitle;

  /// Content shown above the sections (profile card, hint banner…).
  final Widget? header;
  final List<HubSection> sections;
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        SliverAppBar.medium(
          title: Text(title),
          pinned: true,
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          surfaceTintColor: Colors.transparent,
        ),
        SliverPadding(
          // Bottom padding keeps the last row clear of the SOS button.
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.gutter, 0, AppSpacing.gutter, 104),
          sliver: SliverList.list(
            children: [
              if (subtitle != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.lg - 4),
                  child: Text(
                    subtitle!,
                    style: context.text.bodyMedium
                        ?.copyWith(color: context.colors.onSurfaceVariant),
                  ),
                ),
              if (header != null) ...[
                header!,
                const SizedBox(height: AppSpacing.sectionGap - 4),
              ],
              for (final section in sections) ...[
                SectionHeader(title: section.title),
                AppListGroup(
                  children: [
                    for (final item in section.items)
                      AppListRow(
                        title: item.title,
                        subtitle: item.subtitle,
                        icon: item.icon,
                        tone: item.tone,
                        onTap: () => onOpen(item.route),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sectionGap - 4),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
