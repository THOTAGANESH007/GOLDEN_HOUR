import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../data/notification_inbox_models.dart';
import '../domain/notification_centre_provider.dart';
import '../../../core/localization/l10n.dart';

class NotificationCentreScreen extends ConsumerStatefulWidget {
  final ValueChanged<String>? onNavigateRoute;

  const NotificationCentreScreen({super.key, this.onNavigateRoute});

  @override
  ConsumerState<NotificationCentreScreen> createState() =>
      _NotificationCentreScreenState();
}

class _NotificationCentreScreenState
    extends ConsumerState<NotificationCentreScreen> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    Future.microtask(
      () => ref.read(notificationCentreProvider.notifier).loadInbox(),
    );
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 180) {
      ref.read(notificationCentreProvider.notifier).loadMore();
    }
  }

  Color _accentForCategory(InboxCategory cat) {
    switch (cat) {
      case InboxCategory.sosAlert:
        return AppColors.error;
      case InboxCategory.scanEvent:
        return AppColors.primary;
      case InboxCategory.medicationReminder:
        return AppColors.success;
      case InboxCategory.profileNudge:
        return AppColors.warning;
      case InboxCategory.systemUpdate:
        return AppColors.info;
    }
  }

  Future<void> _onTapItem(InAppNotificationItem item) async {
    final notifier = ref.read(notificationCentreProvider.notifier);
    if (!item.read) {
      await notifier.markAsRead(item.id);
    }
    final route = notifier.routeForItem(item);
    if (widget.onNavigateRoute != null) {
      widget.onNavigateRoute!(route);
      return;
    }
    if (mounted) {
      final router = GoRouter.maybeOf(context);
      router?.push(route);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(notificationCentreProvider);
    final notifier = ref.read(notificationCentreProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.notificationsNotificationCentre),
        actions: [
          if (state.unreadCount > 0)
            IconButton(
              key: const Key('mark_all_read_button'),
              tooltip: context.l10n.notificationsMarkAllRead,
              onPressed: notifier.markAllRead,
              icon: const Icon(Icons.done_all_rounded),
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilterChip(
                    key: const Key('inbox_filter_all'),
                    label: Text(context.l10n.notificationsAll),
                    selected: !state.unreadOnly,
                    onSelected: (_) => notifier.setUnreadOnly(false),
                  ),
                  FilterChip(
                    key: const Key('inbox_filter_unread'),
                    label: Text(context.l10n
                        .notificationsUnreadStateUnreadcount(
                            state.unreadCount)),
                    selected: state.unreadOnly,
                    onSelected: (_) => notifier.setUnreadOnly(true),
                  ),
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: notifier.loadInbox,
                child: state.isLoading && state.items.isEmpty
                    ? const Center(child: CircularProgressIndicator())
                    : state.items.isEmpty
                        ? ListView(
                            padding: AppSpacing.screenPadding,
                            children: [
                              const SizedBox(height: 64),
                              const Icon(
                                Icons.notifications_none_rounded,
                                size: 60,
                                color: AppColors.primary,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                context.l10n.notificationsYouAreAllCaughtUp,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          )
                        : ListView.builder(
                            controller: _scrollController,
                            padding: AppSpacing.screenPadding,
                            itemCount:
                                state.items.length + (state.hasMore ? 1 : 0),
                            itemBuilder: (context, index) {
                              if (index == state.items.length) {
                                return const Padding(
                                  padding: EdgeInsets.all(16),
                                  child: Center(
                                    child: CircularProgressIndicator(),
                                  ),
                                );
                              }

                              final item = state.items[index];
                              final cat = item.category;
                              final accent = _accentForCategory(cat);

                              return Dismissible(
                                key: Key('inbox_item_${item.id}'),
                                direction: item.read
                                    ? DismissDirection.none
                                    : DismissDirection.endToStart,
                                confirmDismiss: (_) async {
                                  if (state.unreadOnly) {
                                    return true;
                                  }
                                  await notifier.markAsRead(item.id);
                                  return false;
                                },
                                background: Container(
                                  alignment: Alignment.centerRight,
                                  padding: const EdgeInsets.only(right: 20),
                                  margin: const EdgeInsets.only(bottom: 10),
                                  decoration: BoxDecoration(
                                    color: AppColors.success,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.done_rounded,
                                          color: Colors.white),
                                      const SizedBox(width: 6),
                                      Flexible(
                                        child: Text(
                                          context.l10n.notificationsMarkRead,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                onDismissed: (_) =>
                                    notifier.markAsRead(item.id),
                                child: Card(
                                  margin: const EdgeInsets.only(bottom: 10),
                                  color: item.read
                                      ? null
                                      : accent.withValues(alpha: 0.08),
                                  child: ListTile(
                                    onTap: () => _onTapItem(item),
                                    leading: CircleAvatar(
                                      backgroundColor:
                                          accent.withValues(alpha: 0.16),
                                      child: Icon(cat.icon, color: accent),
                                    ),
                                    title: Row(
                                      children: [
                                        if (!item.read)
                                          Container(
                                            key: Key('unread_dot_${item.id}'),
                                            width: 8,
                                            height: 8,
                                            margin:
                                                const EdgeInsets.only(right: 6),
                                            decoration: BoxDecoration(
                                              color: accent,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                        Expanded(
                                          child: Text(
                                            item.title,
                                            style: TextStyle(
                                              fontWeight: item.read
                                                  ? FontWeight.w500
                                                  : FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    subtitle: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const SizedBox(height: 2),
                                        Text(item.body),
                                        const SizedBox(height: 4),
                                        Text(
                                          '${cat.label} • ${DateFormat('dd MMM, HH:mm').format(item.createdAt.toLocal())}',
                                          style: const TextStyle(fontSize: 11),
                                        ),
                                      ],
                                    ),
                                    isThreeLine: true,
                                  ),
                                ),
                              );
                            },
                          ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
