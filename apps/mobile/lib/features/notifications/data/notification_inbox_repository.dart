import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import 'notification_inbox_models.dart';
import 'notification_local_cache.dart';

final notificationLocalCacheProvider = Provider<NotificationLocalCache>((ref) {
  return SqfliteNotificationLocalCache();
});

final notificationInboxRepositoryProvider =
    Provider<NotificationInboxRepository>((ref) {
  return NotificationInboxRepository(
    ref.watch(apiClientProvider),
    ref.watch(notificationLocalCacheProvider),
  );
});

class NotificationInboxRepository {
  final ApiClient _apiClient;
  final NotificationLocalCache _localCache;

  NotificationInboxRepository(this._apiClient, this._localCache);

  Future<InboxPageResponse> fetchInbox({
    int page = 1,
    int pageSize = 20,
    bool unreadOnly = false,
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '/notifications/inbox',
        queryParameters: {
          'page': page,
          'page_size': pageSize,
          'unread_only': unreadOnly,
        },
      );
      final parsed =
          InboxPageResponse.fromJson(response.data as Map<String, dynamic>);
      await _localCache.upsertAll(parsed.items);
      return parsed;
    } catch (e) {
      // Fallback to SQLite offline cache when disconnected
      final cached = await _localCache.readCached(unreadOnly: unreadOnly);
      if (cached.isNotEmpty) {
        final unread = cached.where((n) => !n.read).length;
        return InboxPageResponse(
          items: cached,
          total: cached.length,
          unreadCount: unread,
          page: 1,
          pageSize: cached.length,
          hasMore: false,
        );
      }
      throw Exception(ApiClient.getErrorMessage(e));
    }
  }

  Future<InAppNotificationItem> markAsRead(String notificationId) async {
    await _localCache.markRead(notificationId);
    try {
      final response = await _apiClient.dio.patch(
        '/notifications/inbox/$notificationId/read',
      );
      return InAppNotificationItem.fromJson(
        response.data as Map<String, dynamic>,
      );
    } catch (e) {
      throw Exception(ApiClient.getErrorMessage(e));
    }
  }

  Future<void> markAllRead() async {
    await _localCache.markAllRead();
    try {
      await _apiClient.dio.post('/notifications/inbox/read-all');
    } catch (e) {
      throw Exception(ApiClient.getErrorMessage(e));
    }
  }
}
