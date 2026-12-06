import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/notification_inbox_models.dart';
import '../data/notification_inbox_repository.dart';

class NotificationCentreState {
  final List<InAppNotificationItem> items;
  final int unreadCount;
  final bool unreadOnly;
  final int page;
  final bool hasMore;
  final bool isLoading;
  final bool isLoadingMore;
  final String? errorMessage;

  const NotificationCentreState({
    this.items = const [],
    this.unreadCount = 0,
    this.unreadOnly = false,
    this.page = 1,
    this.hasMore = false,
    this.isLoading = false,
    this.isLoadingMore = false,
    this.errorMessage,
  });

  NotificationCentreState copyWith({
    List<InAppNotificationItem>? items,
    int? unreadCount,
    bool? unreadOnly,
    int? page,
    bool? hasMore,
    bool? isLoading,
    bool? isLoadingMore,
    String? errorMessage,
    bool clearError = false,
  }) {
    return NotificationCentreState(
      items: items ?? this.items,
      unreadCount: unreadCount ?? this.unreadCount,
      unreadOnly: unreadOnly ?? this.unreadOnly,
      page: page ?? this.page,
      hasMore: hasMore ?? this.hasMore,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

final notificationCentreProvider = StateNotifierProvider<
    NotificationCentreNotifier, NotificationCentreState>((ref) {
  return NotificationCentreNotifier(
    ref.watch(notificationInboxRepositoryProvider),
  );
});

class NotificationCentreNotifier
    extends StateNotifier<NotificationCentreState> {
  final NotificationInboxRepository _repository;

  NotificationCentreNotifier(this._repository)
      : super(const NotificationCentreState());

  Future<void> loadInbox() async {
    state = state.copyWith(isLoading: true, page: 1, clearError: true);
    try {
      final res = await _repository.fetchInbox(
        page: 1,
        pageSize: 20,
        unreadOnly: state.unreadOnly,
      );
      state = state.copyWith(
        items: res.items,
        unreadCount: res.unreadCount,
        page: 1,
        hasMore: res.hasMore,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString().replaceAll('Exception: ', ''),
      );
    }
  }

  Future<void> loadMore() async {
    if (state.isLoadingMore || !state.hasMore) return;
    final nextPage = state.page + 1;
    state = state.copyWith(isLoadingMore: true);
    try {
      final res = await _repository.fetchInbox(
        page: nextPage,
        pageSize: 20,
        unreadOnly: state.unreadOnly,
      );
      state = state.copyWith(
        items: [...state.items, ...res.items],
        unreadCount: res.unreadCount,
        page: nextPage,
        hasMore: res.hasMore,
        isLoadingMore: false,
      );
    } catch (e) {
      state = state.copyWith(
        isLoadingMore: false,
        errorMessage: e.toString().replaceAll('Exception: ', ''),
      );
    }
  }

  Future<void> setUnreadOnly(bool unreadOnly) async {
    if (state.unreadOnly == unreadOnly) return;
    state = state.copyWith(unreadOnly: unreadOnly);
    await loadInbox();
  }

  Future<void> markAsRead(String notificationId) async {
    final targetIdx = state.items.indexWhere((i) => i.id == notificationId);
    final wasUnread =
        targetIdx != -1 && !state.items[targetIdx].read;

    final updatedList = state.unreadOnly
        ? state.items.where((i) => i.id != notificationId).toList()
        : state.items
            .map((i) => i.id == notificationId ? i.copyWith(read: true) : i)
            .toList();

    state = state.copyWith(
      items: updatedList,
      unreadCount: wasUnread
          ? (state.unreadCount - 1).clamp(0, 999999)
          : state.unreadCount,
    );

    try {
      await _repository.markAsRead(notificationId);
    } catch (_) {}
  }

  Future<void> markAllRead() async {
    final updatedList = state.unreadOnly
        ? <InAppNotificationItem>[]
        : state.items.map((i) => i.copyWith(read: true)).toList();

    state = state.copyWith(items: updatedList, unreadCount: 0);
    try {
      await _repository.markAllRead();
    } catch (_) {}
  }

  String routeForItem(InAppNotificationItem item) {
    return item.category.routePath;
  }
}
