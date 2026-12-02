import '../data/guidance_models.dart';

class GuidanceState {
  final bool isLoading;
  final AiGuidanceResponse? guidance;
  final String? errorMessage;

  const GuidanceState({
    this.isLoading = false,
    this.guidance,
    this.errorMessage,
  });

  GuidanceState copyWith({
    bool? isLoading,
    AiGuidanceResponse? guidance,
    String? errorMessage,
    bool clearError = false,
    bool clearGuidance = false,
  }) {
    return GuidanceState(
      isLoading: isLoading ?? this.isLoading,
      guidance: clearGuidance ? null : (guidance ?? this.guidance),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

