import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../data/guidance_repository.dart';
import 'guidance_state.dart';

class GuidanceNotifier extends StateNotifier<GuidanceState> {
  final GuidanceRepository _repository;

  GuidanceNotifier(this._repository) : super(const GuidanceState());

  Future<void> requestGuidance(String situation) async {
    final cleaned = situation.trim();
    if (cleaned.length < 3) {
      state = state.copyWith(
        errorMessage: 'Please describe the emergency situation in a few words.',
      );
      return;
    }

    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final result = await _repository.fetchGuidance(cleaned);
      state = state.copyWith(
        isLoading: false,
        guidance: result,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: ApiClient.getErrorMessage(e),
      );
    }
  }

  void clear() {
    state = const GuidanceState();
  }
}

final guidanceNotifierProvider =
    StateNotifierProvider<GuidanceNotifier, GuidanceState>((ref) {
  final repo = ref.watch(guidanceRepositoryProvider);
  return GuidanceNotifier(repo);
});

