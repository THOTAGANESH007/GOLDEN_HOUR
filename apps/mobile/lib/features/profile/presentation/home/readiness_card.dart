import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/l10n.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../data/profile_models.dart';
import '../../domain/profile_provider.dart';
import '../widgets/profile_labels.dart';

/// The hero card on Home: who the responder will see, how complete the
/// emergency profile is, whether the QR tag is live, and the two things
/// people open most (the QR code and the Medical ID card).
class ReadinessCard extends ConsumerWidget {
  const ReadinessCard({super.key, this.profile, this.completion});

  final PatientProfile? profile;
  final ProfileCompletion? completion;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final p = profile;
    final name = (p?.fullName?.trim().isNotEmpty ?? false) ? p!.fullName! : '';
    final qrActive = p?.qrIsActive ?? true;
    final score = completion?.score;

    final facts = <Widget>[
      if (p?.bloodGroup != null)
        Semantics(
          label: l.homeBloodGroupLabel(p!.bloodGroup!),
          excludeSemantics: true,
          child: StatusPill(
            label: p.bloodGroup!,
            icon: Icons.water_drop_rounded,
            type: StatusPillType.error,
            isSolid: true,
          ),
        ),
      if (p?.age != null)
        StatusPill(
            label: l.homeAgeYears(p!.age!), type: StatusPillType.neutral),
      if (p?.gender != null)
        StatusPill(
            label: genderLabel(l, p!.gender!), type: StatusPillType.neutral),
    ];

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md + 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              AppAvatar(
                name: name.isEmpty ? '?' : name,
                imageUrl: p?.photoUrl,
                size: 56,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (name.isNotEmpty)
                      Text(
                        name,
                        style: context.text.titleLarge,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    if (facts.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xs + 2),
                      Wrap(
                        spacing: AppSpacing.xs + 2,
                        runSpacing: AppSpacing.xs + 2,
                        children: facts,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (score != null) ...[
            const SizedBox(height: AppSpacing.md + 4),
            _ReadinessMeter(score: score, missing: completion!.missing),
          ],
          const SizedBox(height: AppSpacing.md),
          _QrStatusRow(
            active: qrActive,
            onChanged: p == null
                ? null
                : (v) => ref
                    .read(profileNotifierProvider.notifier)
                    .toggleQrActive(v),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  key: const Key('home_show_qr'),
                  style: _compact,
                  onPressed: () => context.push('/qr'),
                  icon: const Icon(Icons.qr_code_2_rounded),
                  label: Text(l.homeShowQr),
                ),
              ),
              const SizedBox(width: AppSpacing.sm + 4),
              Expanded(
                child: OutlinedButton.icon(
                  style: _compact,
                  onPressed: () => context.push('/id-card'),
                  icon: const Icon(Icons.badge_outlined),
                  label: Text(l.homeMedicalId),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Side-by-side buttons need less horizontal padding than the theme default
/// so labels like "Medical ID" stay on one line on 360dp phones.
final _compact = ButtonStyle(
  padding: WidgetStateProperty.all(
    const EdgeInsets.symmetric(horizontal: AppSpacing.sm + 4),
  ),
);

class _ReadinessMeter extends StatelessWidget {
  const _ReadinessMeter({required this.score, required this.missing});

  final int score;
  final List<String> missing;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tone = score >= 80
        ? AppTone.success
        : (score >= 50 ? AppTone.warning : AppTone.error);
    final color = context.tone(tone).solid;
    final value = (score.clamp(0, 100)) / 100;

    return Semantics(
      label: l.homeReadiness,
      value: l.homeReadinessPercent(score),
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(l.homeReadiness, style: context.text.titleSmall),
              ),
              Text(
                l.homeReadinessPercent(score),
                style: context.text.titleSmall?.copyWith(color: color),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppSpacing.radiusRound),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: value),
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 700),
              curve: Curves.easeOutCubic,
              builder: (_, v, __) => LinearProgressIndicator(
                value: v,
                minHeight: 8,
                color: color,
                backgroundColor: context.tokens.skeleton,
              ),
            ),
          ),
          if (score < 100 && missing.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              l.homeMissing(
                  missing.map((m) => missingFieldLabel(l, m)).join(', ')),
              style: context.text.bodySmall,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
    );
  }
}

class _QrStatusRow extends StatelessWidget {
  const _QrStatusRow({required this.active, required this.onChanged});

  final bool active;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tone = active ? AppTone.success : AppTone.warning;
    return Container(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.sm + 4, AppSpacing.sm, AppSpacing.xs, AppSpacing.sm),
      decoration: BoxDecoration(
        color: context.tokens.surfaceSubtle,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      ),
      child: MergeSemantics(
        child: Row(
          children: [
            IconBadge(
              icon: active
                  ? Icons.qr_code_2_rounded
                  : Icons.pause_circle_outline_rounded,
              tone: tone,
              size: 36,
            ),
            const SizedBox(width: AppSpacing.sm + 4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(active ? l.homeQrActive : l.homeQrPaused,
                      style: context.text.titleSmall),
                  Text(
                    active ? l.homeQrActiveHint : l.homeQrPausedHint,
                    style: context.text.bodySmall,
                  ),
                ],
              ),
            ),
            Switch(
              key: const Key('home_qr_switch'),
              value: active,
              onChanged: onChanged,
            ),
          ],
        ),
      ),
    );
  }
}
