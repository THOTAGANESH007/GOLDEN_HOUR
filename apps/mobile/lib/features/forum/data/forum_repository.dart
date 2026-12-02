import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import 'forum_models.dart';

final forumRepositoryProvider = Provider<ForumRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return ForumRepository(dio: apiClient.dio);
});

class ForumRepository {
  final Dio _dio;

  ForumRepository({required Dio dio}) : _dio = dio;

  Future<List<ForumThread>> fetchThreads({String? search, int page = 1}) async {
    final response = await _dio.get(
      '/forum/threads',
      queryParameters: {
        'page': page,
        'page_size': 25,
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      },
    );
    final data = Map<String, dynamic>.from(response.data as Map);
    final items = (data['items'] as List<dynamic>? ?? []);
    return items
        .map((e) => ForumThread.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<ForumThread> createThread({
    required String title,
    String category = 'general',
    String? initialContent,
  }) async {
    final response = await _dio.post(
      '/forum/threads',
      data: {
        'title': title.trim(),
        'category': category,
        if (initialContent != null && initialContent.trim().isNotEmpty)
          'initial_content': initialContent.trim(),
      },
    );
    return ForumThread.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );
  }

  Future<ForumThread> fetchThreadDetail(String threadId) async {
    final response = await _dio.get('/forum/threads/$threadId');
    return ForumThread.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );
  }

  Future<ForumPost> createPost({
    required String threadId,
    required String content,
  }) async {
    final response = await _dio.post(
      '/forum/threads/$threadId/posts',
      data: {'content': content.trim()},
    );
    return ForumPost.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );
  }

  Future<void> deletePost(String postId) async {
    await _dio.delete('/forum/posts/$postId');
  }
}

