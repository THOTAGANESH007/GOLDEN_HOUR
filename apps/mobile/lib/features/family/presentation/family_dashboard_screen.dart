import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../domain/family_provider.dart';
import '../../../core/localization/l10n.dart';

class FamilyDashboardScreen extends ConsumerStatefulWidget {
  final String memberUserId;

  const FamilyDashboardScreen({super.key, required this.memberUserId});

  @override
  ConsumerState<FamilyDashboardScreen> createState() =>
      _FamilyDashboardScreenState();
}

class _FamilyDashboardScreenState extends ConsumerState<FamilyDashboardScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref
          .read(familyNotifierProvider.notifier)
          .loadMemberProfile(widget.memberUserId),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(familyNotifierProvider);
    final profile = state.selectedProfile;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.familySharedSafetyProfile),
      ),
      body: SafeArea(
        child: state.isLoading && profile == null
            ? const Center(child: CircularProgressIndicator())
            : state.errorMessage != null && profile == null
                ? Center(
                    child: Padding(
                      padding: AppSpacing.screenPadding,
                      child: Text(
                        state.errorMessage!,
                        style: const TextStyle(color: AppColors.error),
                      ),
                    ),
                  )
                : profile == null
                    ? Center(child: Text(context.l10n.familyProfileUnavailable))
                    : ListView(
                        padding: AppSpacing.screenPadding,
                        children: [
                          // Read-Only Header Card
                          Card(
                            color: AppColors.primaryLight,
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    radius: 26,
                                    backgroundColor: AppColors.primary,
                                    child: Text(
                                      profile.bloodGroup ?? '?',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          profile.fullName ??
                                              context.l10n
                                                  .familyProtectedNamePrivate,
                                          style: theme.textTheme.titleMedium
                                              ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          context.l10n
                                              .familyReadOnlyAccessRoleProfile(
                                                  profile.role.toUpperCase()),
                                          style: const TextStyle(
                                            color: AppColors.primary,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Medical Details
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    context.l10n.profileEmergencyMedicalInfo,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    context.l10n.idCardAllergiesLine(
                                        profile.allergies.isEmpty
                                            ? context.l10n.idCardNoneListed
                                            : profile.allergies.join(', ')),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    context.l10n.familyConditionsLine(profile
                                            .chronicConditions.isEmpty
                                        ? context.l10n.idCardNoneListed
                                        : profile.chronicConditions.join(', ')),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    context.l10n.familyMedicationsLine(
                                        profile.medications.isEmpty
                                            ? context.l10n.idCardNoneListed
                                            : profile.medications
                                                .map((m) =>
                                                    '${m.name} (${m.dosage})')
                                                .join(', ')),
                                  ),
                                  if (profile.doctorName != null) ...[
                                    const SizedBox(height: 6),
                                    Text(
                                      context.l10n.familyDoctorLine(
                                          '${profile.doctorName}',
                                          profile.doctorPhone ?? ''),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Live Shared Location (if actively sharing)
                          if (profile.liveLocation != null) ...[
                            Card(
                              child: ListTile(
                                leading: const CircleAvatar(
                                  backgroundColor: AppColors.successLight,
                                  child: Icon(
                                    Icons.my_location_rounded,
                                    color: AppColors.success,
                                  ),
                                ),
                                title: Text(
                                  context.l10n.familyLiveSharedLocation,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold),
                                ),
                                subtitle: Text(
                                  '${profile.liveLocation!.latitude.toStringAsFixed(4)}, '
                                  '${profile.liveLocation!.longitude.toStringAsFixed(4)}',
                                ),
                                trailing: IconButton(
                                  icon: const Icon(Icons.map_outlined),
                                  onPressed: () {
                                    final loc = profile.liveLocation!;
                                    launchUrl(
                                      Uri.parse(
                                        'https://maps.google.com/?q=${loc.latitude},${loc.longitude}',
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                          ],

                          // Recent QR Scans (Guardian role only)
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    context.l10n.familyRecentQrScanAlerts,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  if (!profile.isGuardian)
                                    Text(
                                      context
                                          .l10n.familyScanHistoryIsOnlyVisible,
                                    )
                                  else if (profile.recentScans.isEmpty)
                                    Text(context
                                        .l10n.familyNoRecentQrScansRecorded)
                                  else
                                    ...profile.recentScans.map(
                                      (scan) => ListTile(
                                        contentPadding: EdgeInsets.zero,
                                        leading: const Icon(
                                          Icons.qr_code_scanner_rounded,
                                          color: AppColors.primary,
                                        ),
                                        title: Text(
                                          scan.locationArea ??
                                              context.l10n.familyLocationNA,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        subtitle: Text(
                                          context.l10n.familyResponderLine(
                                              scan.responderName ??
                                                  context.l10n.commonUnknown),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
      ),
    );
  }
}
