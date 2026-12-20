import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../domain/notification_centre_provider.dart';
import '../../../core/localization/l10n.dart';

class NotificationBellButton extends ConsumerWidget {
  const NotificationBellButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unreadCount = ref.watch(
      notificationCentreProvider.select((s) => s.unreadCount),
    );

    return IconButton(
      key: const Key('notification_bell_button'),
      tooltip: context.l10n.notificationsNotificationCentre,
      icon: Badge(
        key: const Key('inbox_unread_badge'),
        isLabelVisible: unreadCount > 0,
        backgroundColor: AppColors.error,
        label: Text(
          unreadCount > 99 ? '99+' : '$unreadCount',
          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
        ),
        child: const Icon(Icons.notifications_outlined),
      ),
      onPressed: () => context.push('/notifications/inbox'),
    );
  }
}
