import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../domain/forum_provider.dart';
import '../../../core/localization/l10n.dart';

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
          title: Text(context.l10n.forumNewCommunityDiscussion),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleCtrl,
                  decoration: InputDecoration(
                    labelText: context.l10n.forumThreadTitle,
                    hintText: context.l10n.forumEGCarryingIceQr,
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: category,
                  decoration:
                      InputDecoration(labelText: context.l10n.forumCategory),
                  items: [
                    DropdownMenuItem(
                        value: 'safety',
                        child: Text(context.l10n.forumSafetyTips)),
                    DropdownMenuItem(
                        value: 'first_aid',
                        child: Text(context.l10n.forumFirstAid)),
                    DropdownMenuItem(
                        value: 'general',
                        child: Text(context.l10n.forumGeneral)),
                  ],
                  onChanged: (val) {
                    if (val != null) setDialogState(() => category = val);
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: contentCtrl,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: context.l10n.forumOpeningMessage,
                    hintText: context.l10n.forumShareHelpfulTipsOrQuestions,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(context.l10n.contactsCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(context.l10n.forumPostThread),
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
        title: Text(context.l10n.forumCommunityForum),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showCreateThreadDialog,
        icon: const Icon(Icons.add_comment_rounded),
        label: Text(context.l10n.forumNewThread),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: context.l10n.forumSearchSafetyDiscussions,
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
                              context.l10n.forumNoDiscussionsYetStartA,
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
                                    context.l10n
                                        .forumThreadCategoryTouppercaseThreadPostcount(
                                            thread.category.toUpperCase(),
                                            thread.postCount),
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
