import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/timeline_models.dart';
import '../data/timeline_repository.dart';

class TimelineState {
  final List<TimelineEvent> events;
  final TimelineEventType? selectedType;
  final Set<String> expandedIds;
  final int page;
  final bool hasMore;
  final bool isLoading;
  final bool isLoadingMore;
  final String? errorMessage;

  const TimelineState({
    this.events = const [],
    this.selectedType,
    this.expandedIds = const {},
    this.page = 1,
    this.hasMore = false,
    this.isLoading = false,
    this.isLoadingMore = false,
    this.errorMessage,
  });

  TimelineState copyWith({
    List<TimelineEvent>? events,
    TimelineEventType? selectedType,
    bool clearSelectedType = false,
    Set<String>? expandedIds,
    int? page,
    bool? hasMore,
    bool? isLoading,
    bool? isLoadingMore,
    String? errorMessage,
    bool clearError = false,
  }) {
    return TimelineState(
      events: events ?? this.events,
      selectedType:
          clearSelectedType ? null : (selectedType ?? this.selectedType),
      expandedIds: expandedIds ?? this.expandedIds,
      page: page ?? this.page,
      hasMore: hasMore ?? this.hasMore,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

final timelineNotifierProvider =
    StateNotifierProvider<TimelineNotifier, TimelineState>((ref) {
  return TimelineNotifier(ref.watch(timelineRepositoryProvider));
});

class TimelineNotifier extends StateNotifier<TimelineState> {
  final TimelineRepository _repository;

  TimelineNotifier(this._repository) : super(const TimelineState());

  Future<void> loadTimeline() async {
    state = state.copyWith(isLoading: true, page: 1, clearError: true);
    try {
      final result = await _repository.fetchTimeline(
        page: 1,
        perPage: 20,
        eventType: state.selectedType,
      );
      state = state.copyWith(
        events: result.items,
        page: 1,
        hasMore: result.hasMore,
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
      final result = await _repository.fetchTimeline(
        page: nextPage,
        perPage: 20,
        eventType: state.selectedType,
      );
      state = state.copyWith(
        events: [...state.events, ...result.items],
        page: nextPage,
        hasMore: result.hasMore,
        isLoadingMore: false,
      );
    } catch (e) {
      state = state.copyWith(
        isLoadingMore: false,
        errorMessage: e.toString().replaceAll('Exception: ', ''),
      );
    }
  }

  Future<void> setFilter(TimelineEventType? type) async {
    if (type == null) {
      state = state.copyWith(clearSelectedType: true);
    } else {
      state = state.copyWith(selectedType: type);
    }
    await loadTimeline();
  }

  void toggleExpanded(String eventId) {
    final next = Set<String>.from(state.expandedIds);
    if (next.contains(eventId)) {
      next.remove(eventId);
    } else {
      next.add(eventId);
    }
    state = state.copyWith(expandedIds: next);
  }
}
