import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../domain/family_provider.dart';
import '../../../core/localization/l10n.dart';

class InviteScreen extends ConsumerStatefulWidget {
  const InviteScreen({super.key});

  @override
  ConsumerState<InviteScreen> createState() => _InviteScreenState();
}

class _InviteScreenState extends ConsumerState<InviteScreen> {
  final _formKey = GlobalKey<FormState>();
  final _contactController = TextEditingController();
  final _nameController = TextEditingController();
  String _selectedRole = 'guardian';

  @override
  void dispose() {
    _contactController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _sendInvite() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final created =
        await ref.read(familyNotifierProvider.notifier).inviteMember(
              contact: _contactController.text.trim(),
              name: _nameController.text.trim(),
              role: _selectedRole,
            );
    if (mounted && created != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.l10n.familyInviteReadyForCreatedInvitedcontact(
              created.invitedContact)),
          backgroundColor: AppColors.success,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(familyNotifierProvider);
    final invite = state.lastCreatedInvite;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.familyInviteFamilyMember)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: AppSpacing.screenPadding,
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  key: const Key('invite_contact_field'),
                  controller: _contactController,
                  decoration: InputDecoration(
                    labelText: context.l10n.familyPhoneOrEmail,
                    hintText: context.l10n.family919900001111OrFamilyExampleCom,
                    prefixIcon: const Icon(Icons.contact_mail_outlined),
                  ),
                  validator: (val) {
                    if (val == null || val.trim().length < 3) {
                      return context.l10n.familyEnterAValidPhoneNumber;
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('invite_name_field'),
                  controller: _nameController,
                  decoration: InputDecoration(
                    labelText: context.l10n.familyNameOptional,
                    hintText: context.l10n.familyEGMeeraSpouse,
                    prefixIcon: const Icon(Icons.person_outline_rounded),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  context.l10n.familyPermissionLevel,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                SegmentedButton<String>(
                  segments: [
                    ButtonSegment<String>(
                      value: 'viewer',
                      label: Text(context.l10n.familyViewer),
                      icon: const Icon(Icons.visibility_outlined),
                    ),
                    ButtonSegment<String>(
                      value: 'guardian',
                      label: Text(context.l10n.relationGuardian),
                      icon: const Icon(Icons.shield_outlined),
                    ),
                  ],
                  selected: {_selectedRole},
                  onSelectionChanged: (selection) {
                    setState(() => _selectedRole = selection.first);
                  },
                ),
                const SizedBox(height: 8),
                Text(
                  _selectedRole == 'guardian'
                      ? context.l10n.familyGuardianViewsProfileRecentScan
                      : context.l10n.familyViewerReadOnlyAccessTo,
                  style: TextStyle(
                    fontSize: 12,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.75),
                  ),
                ),
                if (state.errorMessage != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    state.errorMessage!,
                    style: const TextStyle(color: AppColors.error),
                  ),
                ],
                const SizedBox(height: 16),
                FilledButton.icon(
                  key: const Key('send_invite_button'),
                  onPressed: state.isSubmitting ? null : _sendInvite,
                  icon: const Icon(Icons.send_rounded),
                  label: Text(
                    state.isSubmitting
                        ? context.l10n.familyCreatingInvite
                        : context.l10n.familyCreateFamilyInvite,
                  ),
                ),
                if (invite != null) ...[
                  const SizedBox(height: 24),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Text(
                            context.l10n.familyShareQrOrInviteLink,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 12),
                          if (invite.inviteUrl != null) ...[
                            QrImageView(
                              data: invite.inviteUrl!,
                              size: 160,
                              backgroundColor: Colors.white,
                            ),
                            const SizedBox(height: 10),
                            SelectableText(
                              invite.inviteUrl!,
                              style: const TextStyle(fontSize: 12),
                            ),
                            const SizedBox(height: 10),
                            OutlinedButton.icon(
                              onPressed: () => Share.share(
                                'Join my Golden Hour Family Dashboard: ${invite.inviteUrl!}',
                              ),
                              icon: const Icon(Icons.share_rounded, size: 18),
                              label: Text(context.l10n.familyShareInviteLink),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
