import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_hour/features/forum/data/forum_models.dart';
import 'package:golden_hour/features/forum/data/forum_repository.dart';
import 'package:golden_hour/features/forum/presentation/forum_screen.dart';
import 'package:golden_hour/features/forum/presentation/thread_detail_screen.dart';

class _FakeForumRepository extends ForumRepository {
  _FakeForumRepository() : super(dio: Dio());

  final List<ForumThread> _threads = [
    ForumThread(
      id: 'thread-1',
      authorId: 'user-1',
      title: 'Helmet ICE Sticker Best Practices',
      category: 'safety',
      isLocked: false,
      postCount: 1,
      createdAt: DateTime(2026, 12, 2),
      updatedAt: DateTime(2026, 12, 2),
      posts: [
        ForumPost(
          id: 'post-1',
          threadId: 'thread-1',
          authorId: 'user-1',
          content: 'Place the waterproof QR on the left jaw side.',
          isEdited: false,
          createdAt: DateTime(2026, 12, 2),
          updatedAt: DateTime(2026, 12, 2),
        ),
      ],
    ),
  ];

  @override
  Future<List<ForumThread>> fetchThreads({String? search, int page = 1}) async {
    if (search == null || search.trim().isEmpty) return _threads;
    return _threads
        .where((t) => t.title.toLowerCase().contains(search.toLowerCase()))
        .toList();
  }

  @override
  Future<ForumThread> fetchThreadDetail(String threadId) async {
    return _threads.firstWhere((t) => t.id == threadId);
  }

  @override
  Future<ForumPost> createPost({
    required String threadId,
    required String content,
  }) async {
    return ForumPost(
      id: 'post-2',
      threadId: threadId,
      authorId: 'user-2',
      content: content,
      isEdited: false,
      createdAt: DateTime(2026, 12, 2),
      updatedAt: DateTime(2026, 12, 2),
    );
  }
}

void main() {
  group('Flutter Community Forum Widget Tests', () {
    testWidgets('ForumScreen renders thread list and search input', (tester) async {
      final repo = _FakeForumRepository();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [forumRepositoryProvider.overrideWithValue(repo)],
          child: const MaterialApp(home: ForumScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Community Forum'), findsOneWidget);
      expect(find.text('Helmet ICE Sticker Best Practices'), findsOneWidget);
      expect(find.text('New Thread'), findsOneWidget);
    });

    testWidgets('ThreadDetailScreen renders posts and submits reply', (tester) async {
      final repo = _FakeForumRepository();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [forumRepositoryProvider.overrideWithValue(repo)],
          child: const MaterialApp(
            home: ThreadDetailScreen(threadId: 'thread-1'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Helmet ICE Sticker Best Practices'), findsOneWidget);
      expect(
        find.text('Place the waterproof QR on the left jaw side.'),
        findsOneWidget,
      );

      await tester.enterText(
        find.byType(TextField),
        'Great tip for motorcyclists!',
      );
      await tester.tap(find.text('Reply'));
      await tester.pumpAndSettle();

      expect(find.text('Great tip for motorcyclists!'), findsOneWidget);
    });
  });
}

