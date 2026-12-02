import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../domain/forum_provider.dart';

class ForumScreen extends ConsumerStatefulWidget {
  const ForumScreen({super.key});

  @override
  ConsumerState<ForumScreen> createState() => _ForumScreenState();
}

class _ForumScreenState extends ConsumerState<ForumScreen> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(forumNotifierProvider.notifier).loadThreads();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _showCreateThreadDialog() async {
    final titleCtrl = TextEditingController();
    final contentCtrl = TextEditingController();
    String category = 'safety';

    final created = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('New Community Discussion'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Thread Title',
                    hintText: 'e.g. Carrying ICE QR cards while cycling',
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: category,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: const [
                    DropdownMenuItem(value: 'safety', child: Text('Safety Tips')),
                    DropdownMenuItem(value: 'first_aid', child: Text('First Aid')),
                    DropdownMenuItem(value: 'general', child: Text('General')),
                  ],
                  onChanged: (val) {
                    if (val != null) setDialogState(() => category = val);
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: contentCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Opening Message',
                    hintText: 'Share helpful tips or questions...',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Post Thread'),
            ),
          ],
        ),
      ),
    );

    if (created == true && mounted && titleCtrl.text.trim().length >= 3) {
      await ref.read(forumNotifierProvider.notifier).createThread(
            title: titleCtrl.text.trim(),
            category: category,
            initialContent: contentCtrl.text.trim(),
          );
    }
    titleCtrl.dispose();
    contentCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = ref.watch(forumNotifierProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Community Forum'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showCreateThreadDialog,
        icon: const Icon(Icons.add_comment_rounded),
        label: const Text('New Thread'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Search safety discussions...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.send_rounded),
                    onPressed: () => ref
                        .read(forumNotifierProvider.notifier)
                        .loadThreads(search: _searchController.text),
                  ),
                ),
                onSubmitted: (val) => ref
                    .read(forumNotifierProvider.notifier)
                    .loadThreads(search: val),
              ),
            ),
            Expanded(
              child: state.isLoading && state.threads.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : state.threads.isEmpty
                      ? Center(
                          child: Padding(
                            padding: AppSpacing.screenPadding,
                            child: Text(
                              'No discussions yet. Start a community safety thread!',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodyMedium,
                            ),
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: () => ref
                              .read(forumNotifierProvider.notifier)
                              .loadThreads(),
                          child: ListView.builder(
                            padding: AppSpacing.screenPadding,
                            itemCount: state.threads.length,
                            itemBuilder: (context, index) {
                              final thread = state.threads[index];
                              return Card(
                                margin: const EdgeInsets.only(bottom: 10),
                                child: ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: AppColors.primary
                                        .withValues(alpha: 0.12),
                                    child: const Icon(
                                      Icons.forum_rounded,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                  title: Text(
                                    thread.title,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  subtitle: Text(
                                    '${thread.category.toUpperCase()} • ${thread.postCount} replies',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                  trailing: const Icon(
                                    Icons.chevron_right_rounded,
                                  ),
                                  onTap: () =>
                                      context.push('/forum/${thread.id}'),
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

