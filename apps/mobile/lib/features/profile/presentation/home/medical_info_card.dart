import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/l10n.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../data/profile_models.dart';

/// Allergies, conditions and medications at a glance — the details a
/// responder needs first.
class MedicalInfoCard extends StatelessWidget {
  const MedicalInfoCard({super.key, this.profile});

  final PatientProfile? profile;

  static const _maxMedications = 3;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final allergies = profile?.allergies ?? const [];
    final conditions = profile?.chronicConditions ?? const [];
    final meds = profile?.medications ?? const [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: l.homeMedicalInfo,
          actionLabel: l.homeEdit,
          onAction: () => context.push('/profile/wizard'),
        ),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _ChipGroup(
                label: l.homeAllergies,
                icon: Icons.warning_amber_rounded,
                tone: AppTone.error,
                items: allergies,
              ),
              const Divider(height: AppSpacing.lg),
              _ChipGroup(
                label: l.homeConditions,
                icon: Icons.monitor_heart_outlined,
                tone: AppTone.warning,
                items: conditions,
              ),
              const Divider(height: AppSpacing.lg),
              _ChipGroup(
                label: l.homeMedications,
                icon: Icons.medication_outlined,
                tone: AppTone.info,
                items: [
                  for (final m in meds.take(_maxMedications))
                    m.dosage.trim().isEmpty
                        ? m.name
                        : '${m.name} · ${m.dosage}',
                  if (meds.length > _maxMedications)
                    l.homeMoreCount(meds.length - _maxMedications),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ChipGroup extends StatelessWidget {
  const _ChipGroup({
    required this.label,
    required this.icon,
    required this.tone,
    required this.items,
  });

  final String label;
  final IconData icon;
  final AppTone tone;
  final List<String> items;

  @override
  Widget build(BuildContext context) {
    final c = context.tone(tone);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 18, color: c.solid),
            const SizedBox(width: AppSpacing.xs + 2),
            Text(label, style: context.text.labelLarge),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        if (items.isEmpty)
          Text(context.l10n.homeNoneRecorded, style: context.text.bodySmall)
        else
          Wrap(
            spacing: AppSpacing.xs + 2,
            runSpacing: AppSpacing.xs + 2,
            children: [
              for (final item in items)
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm + 2, vertical: AppSpacing.xs),
                  decoration: BoxDecoration(
                    color: c.background,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                  ),
                  child: Text(
                    item,
                    style:
                        context.text.labelMedium?.copyWith(color: c.foreground),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}
