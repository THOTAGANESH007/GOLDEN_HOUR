import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../domain/family_provider.dart';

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
          content: Text('Invite ready for ${created.invitedContact}'),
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
      appBar: AppBar(title: const Text('Invite Family Member')),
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
                  decoration: const InputDecoration(
                    labelText: 'Phone or Email *',
                    hintText: '+919900001111 or family@example.com',
                    prefixIcon: Icon(Icons.contact_mail_outlined),
                  ),
                  validator: (val) {
                    if (val == null || val.trim().length < 3) {
                      return 'Enter a valid phone number or email';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('invite_name_field'),
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Name (optional)',
                    hintText: 'e.g., Meera (Spouse)',
                    prefixIcon: Icon(Icons.person_outline_rounded),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Permission Level',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment<String>(
                      value: 'viewer',
                      label: Text('Viewer'),
                      icon: Icon(Icons.visibility_outlined),
                    ),
                    ButtonSegment<String>(
                      value: 'guardian',
                      label: Text('Guardian'),
                      icon: Icon(Icons.shield_outlined),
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
                      ? 'Guardian: Views profile, recent scan history, live location, and receives QR scan & SOS alerts.'
                      : 'Viewer: Read-only access to medical summary & live location if shared.',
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
                        ? 'Creating Invite...'
                        : 'Create Family Invite',
                  ),
                ),
                if (invite != null) ...[
                  const SizedBox(height: 24),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          const Text(
                            'Share QR or Invite Link',
                            style: TextStyle(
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
                              label: const Text('Share Invite Link'),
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
