import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// Long-form legal and safety texts shown from the Settings screen.
abstract final class LegalTexts {
  static const privacyPolicy =
      'Golden Hour complies with the Digital Personal Data Protection Act, 2023 (DPDPA):\n\n'
      '1. Purpose Limitation: Personal and medical data is collected strictly for emergency triage and trauma response identification.\n\n'
      '2. Lawful Consent: All data processing is rooted in explicit, unbundled affirmative consent captured during onboarding.\n\n'
      '3. Right to Erasure: Patients have an absolute right to wipe their entire data record at any time via the Delete Account button.\n\n'
      '4. Data Localization & Security: Sensitive health records are stored encrypted at rest with strict Row Level Security (RLS).';

  static const responderDisclaimer = 'IMPORTANT MEDICAL TRIAGE ADVISORY:\n\n'
      '• Golden Hour is an emergency identification and first-aid advisory platform, not a substitute for clinical diagnostics.\n\n'
      '• Paramedics and responders must exercise independent clinical discretion.\n\n'
      '• Responders and Good Samaritans assisting the patient are protected under the Supreme Court of India Good Samaritan Guidelines and Motor Vehicles (Amendment) Act 2019 Section 134A.';

  static const termsOfService = 'Golden Hour Terms of Service:\n\n'
      '1. Accuracy of Information: The patient is responsible for keeping their blood group, allergies, medications, and emergency contacts accurate and updated.\n\n'
      '2. Availability: While Golden Hour strives for 99.9% uptime, network dispatches depend on cellular carrier gateways (SMS/WhatsApp) and device internet connectivity.\n\n'
      '3. Emergency Services: Always dial 112 or 108 in India immediately in life-threatening trauma situations.';
}

/// A scrollable bottom sheet with a title, a long body text and an
/// "Understood" button.
Future<void> showLegalInfoSheet(
  BuildContext context, {
  required String title,
  required String body,
  IconData icon = Icons.info_outline_rounded,
}) {
  final theme = Theme.of(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: theme.colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => DraggableScrollableSheet(
      initialChildSize: 0.65,
      minChildSize: 0.4,
      maxChildSize: 0.9,
      expand: false,
      builder: (_, scrollController) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.colorScheme.outline.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Icon(icon, color: AppColors.primary, size: 24),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            Divider(
              height: 24,
              color: theme.colorScheme.outline.withValues(alpha: 0.15),
            ),
            Expanded(
              child: ListView(
                controller: scrollController,
                children: [
                  Text(
                    body,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.6,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Understood'),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
