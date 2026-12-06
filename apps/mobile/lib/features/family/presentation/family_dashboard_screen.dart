import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../domain/family_provider.dart';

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
        title: const Text('Shared Safety Profile'),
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
                    ? const Center(child: Text('Profile unavailable'))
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
                                              'Protected Name (Private)',
                                          style: theme.textTheme.titleMedium
                                              ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Read-Only Access • Role: ${profile.role.toUpperCase()}',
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
                                  const Text(
                                    'Emergency Medical Info',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    'Allergies: ${profile.allergies.isEmpty ? 'None listed' : profile.allergies.join(', ')}',
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Conditions: ${profile.chronicConditions.isEmpty ? 'None listed' : profile.chronicConditions.join(', ')}',
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Medications: ${profile.medications.isEmpty ? 'None listed' : profile.medications.map((m) => '${m.name} (${m.dosage})').join(', ')}',
                                  ),
                                  if (profile.doctorName != null) ...[
                                    const SizedBox(height: 6),
                                    Text(
                                      'Primary Doctor: ${profile.doctorName} ${profile.doctorPhone ?? ''}',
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
                                title: const Text(
                                  'Live Shared Location',
                                  style: TextStyle(fontWeight: FontWeight.bold),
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
                                  const Text(
                                    'Recent QR Scan Alerts',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  if (!profile.isGuardian)
                                    const Text(
                                      'Scan history is only visible to Guardian-level family members.',
                                    )
                                  else if (profile.recentScans.isEmpty)
                                    const Text('No recent QR scans recorded.')
                                  else
                                    ...profile.recentScans.map(
                                      (scan) => ListTile(
                                        contentPadding: EdgeInsets.zero,
                                        leading: const Icon(
                                          Icons.qr_code_scanner_rounded,
                                          color: AppColors.primary,
                                        ),
                                        title: Text(
                                          scan.locationArea ?? 'Location N/A',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        subtitle: Text(
                                          'Responder: ${scan.responderName ?? 'Unknown'}',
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
