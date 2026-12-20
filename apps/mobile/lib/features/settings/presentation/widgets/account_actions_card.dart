import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../../auth/domain/auth_provider.dart';

/// Log out and the DPDPA "right to erasure" account deletion, each behind a
/// confirmation dialog.
class AccountActionsCard extends ConsumerStatefulWidget {
  const AccountActionsCard({super.key});

  @override
  ConsumerState<AccountActionsCard> createState() => _AccountActionsCardState();
}

class _AccountActionsCardState extends ConsumerState<AccountActionsCard> {
  bool _isDeletingAccount = false;

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Log Out?'),
        content: const Text(
          'Are you sure you want to log out of Golden Hour? You will need to verify your phone number with OTP to log back in.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
            child: const Text('Log Out'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await ref.read(authNotifierProvider.notifier).logout();
      if (mounted) context.go('/login');
    }
  }

  Future<void> _confirmDeleteAccount() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: AppColors.error),
            SizedBox(width: 8),
            Text('Delete Account?'),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Under the Digital Personal Data Protection Act (DPDPA 2023) Right to Erasure, deleting your account will permanently wipe:',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
            SizedBox(height: 8),
            Text('• Your entire medical profile and emergency contacts'),
            Text('• All encrypted medical records & uploaded documents'),
            Text('• Your emergency QR code (scanners will show invalid)'),
            Text('• All emergency scan history and responder logs'),
            SizedBox(height: 12),
            Text(
              'This action cannot be undone.',
              style: TextStyle(
                  color: AppColors.error, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Permanently Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    setState(() => _isDeletingAccount = true);
    final success =
        await ref.read(authNotifierProvider.notifier).deleteAccount();
    if (!mounted) return;
    setState(() => _isDeletingAccount = false);

    final messenger = ScaffoldMessenger.of(context);
    if (success) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
              'Your account and all personal data have been completely deleted.'),
          backgroundColor: AppColors.textPrimary,
        ),
      );
      context.go('/login');
    } else {
      final error = ref.read(authNotifierProvider).errorMessage;
      messenger.showSnackBar(
        SnackBar(
          content: Text(error ?? 'Failed to delete account. Please try again.'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppListGroup(
      children: [
        AppListRow(
          icon: Icons.logout_rounded,
          tone: AppTone.neutral,
          title: 'Log Out',
          subtitle:
              'Sign out of this device. Your emergency QR will remain active.',
          showChevron: false,
          onTap: _confirmLogout,
        ),
        AppListRow(
          icon: Icons.delete_forever_rounded,
          leading: _isDeletingAccount
              ? const SizedBox(
                  width: 40,
                  height: 40,
                  child: Padding(
                    padding: EdgeInsets.all(10),
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              : null,
          destructive: true,
          title: 'Delete Account',
          subtitle:
              'DPDPA Right to Erasure: Permanently delete all profile and medical data',
          showChevron: false,
          onTap: _isDeletingAccount ? null : _confirmDeleteAccount,
        ),
      ],
    );
  }
}
