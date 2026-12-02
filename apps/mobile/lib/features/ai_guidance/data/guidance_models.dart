class AiGuidanceRequest {
  final String situation;

  const AiGuidanceRequest({required this.situation});

  Map<String, dynamic> toJson() => {'situation': situation};
}

class AiGuidanceResponse {
  final String logId;
  final String situation;
  final String summary;
  final List<String> steps;
  final List<String> warningSigns;
  final bool callEmergencyImmediately;
  final String disclaimer;
  final String source;
  final bool isFallback;
  final int remainingRequestsThisHour;
  final DateTime createdAt;

  const AiGuidanceResponse({
    required this.logId,
    required this.situation,
    required this.summary,
    required this.steps,
    required this.warningSigns,
    required this.callEmergencyImmediately,
    required this.disclaimer,
    required this.source,
    required this.isFallback,
    required this.remainingRequestsThisHour,
    required this.createdAt,
  });

  factory AiGuidanceResponse.fromJson(Map<String, dynamic> json) {
    return AiGuidanceResponse(
      logId: json['log_id']?.toString() ?? '',
      situation: json['situation']?.toString() ?? '',
      summary: json['summary']?.toString() ?? '',
      steps: (json['steps'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      warningSigns: (json['warning_signs'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      callEmergencyImmediately:
          json['call_emergency_immediately'] as bool? ?? true,
      disclaimer: json['disclaimer']?.toString() ?? '',
      source: json['source']?.toString() ?? 'gemini',
      isFallback: json['is_fallback'] as bool? ?? false,
      remainingRequestsThisHour:
          (json['remaining_requests_this_hour'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '') ??
          DateTime.now().toUtc(),
    );
  }
}

