import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../data/timeline_models.dart';
import '../domain/timeline_provider.dart';
import '../../../core/localization/l10n.dart';

class TimelineScreen extends ConsumerStatefulWidget {
  const TimelineScreen({super.key});

  @override
  ConsumerState<TimelineScreen> createState() => _TimelineScreenState();
}

class _TimelineScreenState extends ConsumerState<TimelineScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(timelineNotifierProvider.notifier).loadTimeline(),
    );
  }

  String _dateHeaderLabel(DateTime utcOrLocal) {
    final local = utcOrLocal.toLocal();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(local.year, local.month, local.day);
    final diffDays = today.difference(target).inDays;

    if (diffDays == 0) return 'Today';
    if (diffDays == 1) return 'Yesterday';
    return DateFormat('dd MMM yyyy').format(local);
  }

  Color _accentForType(TimelineEventType type) {
    switch (type) {
      case TimelineEventType.profileUpdate:
        return AppColors.info;
      case TimelineEventType.documentUpload:
        return AppColors.secondary;
      case TimelineEventType.qrScan:
        return AppColors.primary;
      case TimelineEventType.sosTrigger:
        return AppColors.error;
      case TimelineEventType.medicationChange:
        return AppColors.success;
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(timelineNotifierProvider);
    final notifier = ref.read(timelineNotifierProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.timelineIncidentSafetyTimeline),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Event Type Filter Chips
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      key: const Key('timeline_filter_all'),
                      label: Text(context.l10n.notificationsAll),
                      selected: state.selectedType == null,
                      onSelected: (_) => notifier.setFilter(null),
                    ),
                  ),
                  ...TimelineEventType.values.map((t) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        key: Key('timeline_filter_${t.apiValue}'),
                        label: Text('${t.emoji} ${t.label}'),
                        selected: state.selectedType == t,
                        onSelected: (_) => notifier.setFilter(
                          state.selectedType == t ? null : t,
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),

            // Timeline List
            Expanded(
              child: RefreshIndicator(
                onRefresh: notifier.loadTimeline,
                child: state.isLoading && state.events.isEmpty
                    ? const Center(child: CircularProgressIndicator())
                    : state.events.isEmpty
                        ? ListView(
                            padding: AppSpacing.screenPadding,
                            children: [
                              if (state.errorMessage != null)
                                Text(
                                  state.errorMessage!,
                                  style:
                                      const TextStyle(color: AppColors.error),
                                ),
                              const SizedBox(height: 48),
                              const Icon(
                                Icons.timeline_rounded,
                                size: 56,
                                color: AppColors.primary,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                context.l10n.timelineNoSafetyOrMedicalEvents,
                                textAlign: TextAlign.center,
                              ),
                            ],
                          )
                        : ListView.builder(
                            padding: AppSpacing.screenPadding,
                            itemCount:
                                state.events.length + (state.hasMore ? 1 : 0),
                            itemBuilder: (context, index) {
                              if (index == state.events.length) {
                                return Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 12),
                                  child: OutlinedButton(
                                    onPressed: state.isLoadingMore
                                        ? null
                                        : notifier.loadMore,
                                    child: Text(
                                      state.isLoadingMore
                                          ? context.l10n.timelineLoading
                                          : context.l10n.timelineLoadMoreEvents,
                                    ),
                                  ),
                                );
                              }

                              final event = state.events[index];
                              final header = _dateHeaderLabel(event.timestamp);
                              final showHeader = index == 0 ||
                                  _dateHeaderLabel(
                                        state.events[index - 1].timestamp,
                                      ) !=
                                      header;
                              final isExpanded =
                                  state.expandedIds.contains(event.id);
                              final accent = _accentForType(event.eventType);

                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (showHeader) ...[
                                    if (index > 0) const SizedBox(height: 12),
                                    Padding(
                                      padding: const EdgeInsets.only(
                                          bottom: 8, left: 4),
                                      child: Text(
                                        header,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                    ),
                                  ],
                                  IntrinsicHeight(
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        SizedBox(
                                          width: 36,
                                          child: Column(
                                            children: [
                                              Container(
                                                width: 32,
                                                height: 32,
                                                decoration: BoxDecoration(
                                                  color: accent.withValues(
                                                      alpha: 0.14),
                                                  shape: BoxShape.circle,
                                                ),
                                                alignment: Alignment.center,
                                                child: Text(
                                                  event.eventType.emoji,
                                                  style: const TextStyle(
                                                      fontSize: 16),
                                                ),
                                              ),
                                              Expanded(
                                                child: Container(
                                                  width: 2,
                                                  color: accent.withValues(
                                                      alpha: 0.2),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Card(
                                            margin: const EdgeInsets.only(
                                                bottom: 10),
                                            child: InkWell(
                                              key: Key(
                                                  'timeline_event_${event.id}'),
                                              onTap: () => notifier
                                                  .toggleExpanded(event.id),
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              child: Padding(
                                                padding:
                                                    const EdgeInsets.all(12),
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Row(
                                                      children: [
                                                        Expanded(
                                                          child: Text(
                                                            event.title,
                                                            style:
                                                                const TextStyle(
                                                              fontWeight:
                                                                  FontWeight
                                                                      .bold,
                                                            ),
                                                          ),
                                                        ),
                                                        Text(
                                                          DateFormat('HH:mm')
                                                              .format(event
                                                                  .timestamp
                                                                  .toLocal()),
                                                          style:
                                                              const TextStyle(
                                                            fontSize: 11,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                    const SizedBox(height: 4),
                                                    Text(
                                                      event.description,
                                                      style: const TextStyle(
                                                          fontSize: 13),
                                                    ),
                                                    if (isExpanded &&
                                                        event.metadata
                                                            .isNotEmpty) ...[
                                                      const Divider(height: 16),
                                                      ...event.metadata.entries
                                                          .where((e) =>
                                                              e.value != null &&
                                                              e.value
                                                                  .toString()
                                                                  .isNotEmpty)
                                                          .map(
                                                            (e) => Padding(
                                                              padding:
                                                                  const EdgeInsets
                                                                      .only(
                                                                      bottom:
                                                                          4),
                                                              child: Text(
                                                                '${e.key.replaceAll('_', ' ')}: ${e.value}',
                                                                style:
                                                                    const TextStyle(
                                                                  fontSize: 12,
                                                                ),
                                                              ),
                                                            ),
                                                          ),
                                                    ],
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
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
