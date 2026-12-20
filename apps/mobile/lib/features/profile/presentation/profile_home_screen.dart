import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/l10n.dart';
import '../../../core/widgets/sync_status_badge.dart';
import '../../../shared/widgets/widgets.dart';
import '../../notifications/presentation/notification_bell_button.dart';
import '../domain/profile_provider.dart';
import 'home/home_sections.dart';
import 'home/medical_info_card.dart';
import 'home/readiness_card.dart';

const _titles = {'dr', 'mr', 'mrs', 'ms', 'miss', 'prof', 'shri', 'smt', 'sri'};

/// The name to greet someone by: their first name, skipping titles such as
/// "Dr." or "Smt.". Returns null when there is no usable name.
String? greetingName(String? fullName) {
  final parts = (fullName ?? '')
      .trim()
      .split(RegExp(r'\s+'))
      .where((p) => p.isNotEmpty)
      .toList();
  for (final p in parts) {
    if (!_titles.contains(p.replaceAll('.', '').toLowerCase())) return p;
  }
  return parts.isEmpty ? null : parts.first;
}

/// The Home tab: am I emergency-ready, and the few things I need right now.
///
/// Everything else lives in the Health, Safety and Account tabs.
class ProfileHomeScreen extends ConsumerWidget {
  const ProfileHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final state = ref.watch(profileNotifierProvider);
    final profile = state.profile;
    final firstName = greetingName(profile?.fullName);

    final Widget body;
    if (state.isLoading && profile == null) {
      body = const _HomeSkeleton();
    } else if (profile == null && state.errorMessage != null) {
      body = ErrorViewWidget(
        message: state.errorMessage!,
        onRetry: () =>
            ref.read(profileNotifierProvider.notifier).loadProfileData(),
      );
    } else {
      final ready = (state.completion?.score ?? 0) >= 80 &&
          (profile?.wizardCompleted ?? false);
      body = RefreshIndicator(
        onRefresh: () =>
            ref.read(profileNotifierProvider.notifier).loadProfileData(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          // Bottom padding keeps the last section clear of the SOS button.
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.gutter, AppSpacing.xs, AppSpacing.gutter, 104),
          children: [
            Text(
              (firstName?.isNotEmpty ?? false)
                  ? l.homeGreeting(firstName!)
                  : l.homeGreetingFallback,
              style: context.text.headlineSmall,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              ready ? l.homeStatusReady : l.homeStatusIncomplete,
              style: context.text.bodyMedium
                  ?.copyWith(color: context.colors.onSurfaceVariant),
            ),
            const SizedBox(height: AppSpacing.lg - 4),
            HomeSetupPrompt(profile: profile, completion: state.completion),
            ReadinessCard(profile: profile, completion: state.completion),
            const SizedBox(height: AppSpacing.sectionGap),
            const HomeQuickActions(),
            const SizedBox(height: AppSpacing.sectionGap),
            MedicalInfoCard(profile: profile),
            const SizedBox(height: AppSpacing.sectionGap),
            HomeContactsPreview(contacts: state.contacts),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        titleSpacing: AppSpacing.gutter,
        title: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(AppSpacing.radiusSm + 2),
              child: Image.asset(
                'assets/images/app_icon.png',
                width: 28,
                height: 28,
                cacheWidth: 84,
                cacheHeight: 84,
                excludeFromSemantics: true,
              ),
            ),
            const SizedBox(width: AppSpacing.sm + 2),
            Flexible(
              child:
                  Text(context.l10n.appTitle, overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
        actions: const [
          Center(child: SyncStatusBadge()),
          NotificationBellButton(),
          SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: SafeArea(top: false, bottom: false, child: body),
    );
  }
}

/// Placeholder layout while the profile loads for the first time.
class _HomeSkeleton extends StatelessWidget {
  const _HomeSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.gutter, AppSpacing.xs, AppSpacing.gutter, 0),
      children: const [
        SkeletonBox(width: 180, height: 28),
        SizedBox(height: AppSpacing.sm),
        SkeletonBox(width: 240),
        SizedBox(height: AppSpacing.lg),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                SkeletonBox(width: 56, height: 56, circle: true),
                SizedBox(width: AppSpacing.md),
                Expanded(child: SkeletonBox(height: 20)),
              ]),
              SizedBox(height: AppSpacing.lg),
              SkeletonBox(height: 8),
              SizedBox(height: AppSpacing.lg),
              SkeletonBox(height: 44),
            ],
          ),
        ),
        SizedBox(height: AppSpacing.sectionGap),
        SkeletonBox(height: 96),
        SizedBox(height: AppSpacing.sectionGap),
        SkeletonBox(height: 140),
      ],
    );
  }
}
