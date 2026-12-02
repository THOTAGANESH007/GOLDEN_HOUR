import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../data/forum_models.dart';
import '../data/forum_repository.dart';

class ForumState {
  final List<ForumThread> threads;
  final ForumThread? activeThread;
  final bool isLoading;
  final bool isSubmitting;
  final String searchQuery;
  final String? errorMessage;

  const ForumState({
    this.threads = const [],
    this.activeThread,
    this.isLoading = false,
    this.isSubmitting = false,
    this.searchQuery = '',
    this.errorMessage,
  });

  ForumState copyWith({
    List<ForumThread>? threads,
    ForumThread? activeThread,
    bool? isLoading,
    bool? isSubmitting,
    String? searchQuery,
    String? errorMessage,
    bool clearError = false,
  }) {
    return ForumState(
      threads: threads ?? this.threads,
      activeThread: activeThread ?? this.activeThread,
      isLoading: isLoading ?? this.isLoading,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      searchQuery: searchQuery ?? this.searchQuery,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class ForumNotifier extends StateNotifier<ForumState> {
  final ForumRepository _repo;

  ForumNotifier(this._repo) : super(const ForumState());

  Future<void> loadThreads({String? search}) async {
    final query = search ?? state.searchQuery;
    state = state.copyWith(isLoading: true, searchQuery: query, clearError: true);
    try {
      final list = await _repo.fetchThreads(search: query);
      state = state.copyWith(isLoading: false, threads: list);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: ApiClient.getErrorMessage(e),
      );
    }
  }

  Future<ForumThread?> createThread({
    required String title,
    String category = 'general',
    String? initialContent,
  }) async {
    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      final created = await _repo.createThread(
        title: title,
        category: category,
        initialContent: initialContent,
      );
      state = state.copyWith(
        isSubmitting: false,
        threads: [created, ...state.threads],
        activeThread: created,
      );
      return created;
    } catch (e) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: ApiClient.getErrorMessage(e),
      );
      return null;
    }
  }

  Future<void> loadThreadDetail(String threadId) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final detail = await _repo.fetchThreadDetail(threadId);
      state = state.copyWith(isLoading: false, activeThread: detail);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: ApiClient.getErrorMessage(e),
      );
    }
  }

  Future<bool> addReply(String threadId, String content) async {
    if (content.trim().isEmpty) return false;
    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      final post = await _repo.createPost(threadId: threadId, content: content);
      final current = state.activeThread;
      if (current != null && current.id == threadId) {
        final updated = ForumThread(
          id: current.id,
          authorId: current.authorId,
          title: current.title,
          category: current.category,
          isLocked: current.isLocked,
          postCount: current.posts.length + 1,
          createdAt: current.createdAt,
          updatedAt: post.createdAt,
          posts: [...current.posts, post],
        );
        state = state.copyWith(isSubmitting: false, activeThread: updated);
      } else {
        state = state.copyWith(isSubmitting: false);
      }
      return true;
    } catch (e) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: ApiClient.getErrorMessage(e),
      );
      return false;
    }
  }
}

final forumNotifierProvider =
    StateNotifierProvider<ForumNotifier, ForumState>((ref) {
  final repo = ref.watch(forumRepositoryProvider);
  return ForumNotifier(repo);
});

