import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../data/family_models.dart';
import '../domain/family_provider.dart';
import '../../../core/localization/l10n.dart';

class FamilyMembersScreen extends ConsumerStatefulWidget {
  const FamilyMembersScreen({super.key});

  @override
  ConsumerState<FamilyMembersScreen> createState() =>
      _FamilyMembersScreenState();
}

class _FamilyMembersScreenState extends ConsumerState<FamilyMembersScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(familyNotifierProvider.notifier).loadAll(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(familyNotifierProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.familyFamilyDashboard),
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('invite_family_fab'),
        onPressed: () async {
          await context.push('/family/invite');
          if (mounted) {
            await ref.read(familyNotifierProvider.notifier).loadAll();
          }
        },
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: Text(context.l10n.familyInviteFamily),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => ref.read(familyNotifierProvider.notifier).loadAll(),
          child: state.isLoading &&
                  state.members.isEmpty &&
                  state.sharedProfiles.isEmpty
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                  padding: AppSpacing.screenPadding.copyWith(bottom: 88),
                  children: [
                    if (state.errorMessage != null)
                      Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.errorLight,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          state.errorMessage!,
                          style: const TextStyle(color: AppColors.error),
                        ),
                      ),
                    Text(
                      context.l10n.familyProfilesSharedWithMeState(
                          state.sharedProfiles.length),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (state.sharedProfiles.isEmpty)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text(
                            context.l10n.familyNoSharedFamilyProfilesYet,
                          ),
                        ),
                      )
                    else
                      ...state.sharedProfiles.map(
                        (link) => _SharedProfileCard(
                          link: link,
                          onAccept: () => ref
                              .read(familyNotifierProvider.notifier)
                              .acceptInvite(link.id),
                          onDecline: () => ref
                              .read(familyNotifierProvider.notifier)
                              .declineInvite(link.id),
                          onOpenDashboard: () =>
                              context.push('/family/dashboard/${link.userId}'),
                        ),
                      ),
                    const SizedBox(height: 24),
                    Text(
                      context.l10n.familyMyLinkedFamilyMembersState(
                          state.members.length),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (state.members.isEmpty)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                context.l10n.familyShareReadOnlyAccessTo,
                              ),
                              const SizedBox(height: 12),
                              FilledButton.icon(
                                onPressed: () => context.push('/family/invite'),
                                icon:
                                    const Icon(Icons.person_add_alt_1_rounded),
                                label: Text(
                                    context.l10n.familyInviteAFamilyMember),
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      ...state.members.map(
                        (member) => Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: member.isGuardian
                                  ? AppColors.primaryLight
                                  : AppColors.infoLight,
                              child: Icon(
                                member.isGuardian
                                    ? Icons.shield_rounded
                                    : Icons.visibility_rounded,
                                color: member.isGuardian
                                    ? AppColors.primary
                                    : AppColors.info,
                              ),
                            ),
                            title: Text(
                              member.invitedName?.isNotEmpty == true
                                  ? member.invitedName!
                                  : member.invitedContact,
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            subtitle: Text(
                              '${member.invitedContact} • '
                              '${member.role.toUpperCase()} • '
                              '${member.status.toUpperCase()}',
                              style: const TextStyle(fontSize: 12),
                            ),
                            trailing: IconButton(
                              key: Key('revoke_link_${member.id}'),
                              tooltip: context.l10n.familyRevokeAccess,
                              icon: const Icon(
                                Icons.person_remove_outlined,
                                color: AppColors.error,
                              ),
                              onPressed: () => ref
                                  .read(familyNotifierProvider.notifier)
                                  .revokeLink(member.id),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _SharedProfileCard extends StatelessWidget {
  final FamilyLink link;
  final VoidCallback onAccept;
  final VoidCallback onDecline;
  final VoidCallback onOpenDashboard;

  const _SharedProfileCard({
    required this.link,
    required this.onAccept,
    required this.onDecline,
    required this.onOpenDashboard,
  });

  @override
  Widget build(BuildContext context) {
    final displayOwner = link.ownerName?.isNotEmpty == true
        ? link.ownerName!
        : 'Family Member (${link.userId.substring(0, 6)})';

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: AppColors.primaryLight,
                  child: Text(
                    link.ownerBloodGroup ?? 'ID',
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        displayOwner,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      Text(
                        context.l10n.familyRoleLinkRoleTouppercaseStatus(
                            link.role.toUpperCase(), link.status.toUpperCase()),
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (link.isPending)
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(
                    onPressed: onDecline,
                    child: Text(context.l10n.familyDecline),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    key: Key('accept_invite_${link.id}'),
                    onPressed: onAccept,
                    icon: const Icon(Icons.check_rounded, size: 16),
                    label: Text(context.l10n.familyAccept),
                  ),
                ],
              )
            else if (link.isActive)
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.icon(
                  key: Key('view_dashboard_${link.userId}'),
                  onPressed: onOpenDashboard,
                  icon: const Icon(Icons.dashboard_outlined, size: 16),
                  label: Text(context.l10n.familyViewSafetyDashboard),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
