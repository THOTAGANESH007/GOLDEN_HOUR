class ForumPost {
  final String id;
  final String threadId;
  final String authorId;
  final String content;
  final bool isEdited;
  final DateTime createdAt;
  final DateTime updatedAt;

  const ForumPost({
    required this.id,
    required this.threadId,
    required this.authorId,
    required this.content,
    required this.isEdited,
    required this.createdAt,
    required this.updatedAt,
  });

  factory ForumPost.fromJson(Map<String, dynamic> json) {
    return ForumPost(
      id: json['id']?.toString() ?? '',
      threadId: json['thread_id']?.toString() ?? '',
      authorId: json['author_id']?.toString() ?? '',
      content: json['content']?.toString() ?? '',
      isEdited: json['is_edited'] as bool? ?? false,
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '') ??
          DateTime.now().toUtc(),
      updatedAt: DateTime.tryParse(json['updated_at']?.toString() ?? '') ??
          DateTime.now().toUtc(),
    );
  }
}

class ForumThread {
  final String id;
  final String authorId;
  final String title;
  final String category;
  final bool isLocked;
  final int postCount;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<ForumPost> posts;

  const ForumThread({
    required this.id,
    required this.authorId,
    required this.title,
    required this.category,
    required this.isLocked,
    required this.postCount,
    required this.createdAt,
    required this.updatedAt,
    this.posts = const [],
  });

  factory ForumThread.fromJson(Map<String, dynamic> json) {
    return ForumThread(
      id: json['id']?.toString() ?? '',
      authorId: json['author_id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      category: json['category']?.toString() ?? 'general',
      isLocked: json['is_locked'] as bool? ?? false,
      postCount: (json['post_count'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '') ??
          DateTime.now().toUtc(),
      updatedAt: DateTime.tryParse(json['updated_at']?.toString() ?? '') ??
          DateTime.now().toUtc(),
      posts: (json['posts'] as List<dynamic>?)
              ?.map((p) => ForumPost.fromJson(Map<String, dynamic>.from(p as Map)))
              .toList() ??
          const [],
    );
  }
}

