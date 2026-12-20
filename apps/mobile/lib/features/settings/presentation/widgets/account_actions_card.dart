import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../../auth/domain/auth_provider.dart';
import '../../../../core/localization/l10n.dart';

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
        title: Text(context.l10n.settingsLogOut),
        content: Text(
          context.l10n.settingsAreYouSureYouWant,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(context.l10n.contactsCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
            child: Text(context.l10n.logOut),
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
        title: Row(
          children: [
            const Icon(Icons.warning_amber_rounded, color: AppColors.error),
            const SizedBox(width: 8),
            Text(context.l10n.settingsDeleteAccount),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.l10n.settingsUnderTheDigitalPersonalData,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
            const SizedBox(height: 8),
            Text(context.l10n.settingsYourEntireMedicalProfileAnd),
            Text(context.l10n.settingsAllEncryptedMedicalRecordsUploaded),
            Text(context.l10n.settingsYourEmergencyQrCodeScanners),
            Text(context.l10n.settingsAllEmergencyScanHistoryAnd),
            const SizedBox(height: 12),
            Text(
              context.l10n.settingsThisActionCannotBeUndone,
              style: const TextStyle(
                  color: AppColors.error, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(context.l10n.contactsCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            child: Text(context.l10n.settingsPermanentlyDelete),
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
        SnackBar(
          content: Text(context.l10n.settingsYourAccountAndAllPersonal),
          backgroundColor: AppColors.textPrimary,
        ),
      );
      context.go('/login');
    } else {
      final error = ref.read(authNotifierProvider).errorMessage;
      messenger.showSnackBar(
        SnackBar(
          content:
              Text(error ?? context.l10n.settingsFailedToDeleteAccountPlease),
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
          title: context.l10n.logOut,
          subtitle: context.l10n.logOutSubtitle,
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
          title: context.l10n.deleteAccount,
          subtitle: context.l10n.settingsDpdpaRightToErasurePermanently,
          showChevron: false,
          onTap: _isDeletingAccount ? null : _confirmDeleteAccount,
        ),
      ],
    );
  }
}
