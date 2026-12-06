import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

typedef ClockFn = DateTime Function();

final nudgeClockProvider = Provider<ClockFn>((ref) {
  return () => DateTime.now().toUtc();
});

class NudgeBannerState {
  final bool isDismissedWithinCooldown;
  final DateTime? dismissedAt;

  const NudgeBannerState({
    this.isDismissedWithinCooldown = false,
    this.dismissedAt,
  });

  NudgeBannerState copyWith({
    bool? isDismissedWithinCooldown,
    DateTime? dismissedAt,
  }) {
    return NudgeBannerState(
      isDismissedWithinCooldown:
          isDismissedWithinCooldown ?? this.isDismissedWithinCooldown,
      dismissedAt: dismissedAt ?? this.dismissedAt,
    );
  }
}

final nudgeBannerProvider =
    StateNotifierProvider<NudgeBannerNotifier, NudgeBannerState>((ref) {
  return NudgeBannerNotifier(ref.watch(nudgeClockProvider));
});

class NudgeBannerNotifier extends StateNotifier<NudgeBannerState> {
  static const String prefsKey = 'profile_nudge_dismissed_at';
  static const Duration cooldown = Duration(days: 7);

  final ClockFn _clock;

  NudgeBannerNotifier(this._clock) : super(const NudgeBannerState()) {
    refreshCooldownState();
  }

  Future<void> refreshCooldownState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(prefsKey);
      if (raw == null || raw.isEmpty) {
        if (mounted) {
          state = const NudgeBannerState(isDismissedWithinCooldown: false);
        }
        return;
      }
      final parsed = DateTime.tryParse(raw)?.toUtc();
      if (parsed == null) return;
      final elapsed = _clock().toUtc().difference(parsed);
      final activeCooldown = elapsed < cooldown;
      if (mounted) {
        state = NudgeBannerState(
          isDismissedWithinCooldown: activeCooldown,
          dismissedAt: parsed,
        );
      }
    } catch (_) {}
  }

  Future<void> dismissForSevenDays() async {
    final now = _clock().toUtc();
    state = NudgeBannerState(
      isDismissedWithinCooldown: true,
      dismissedAt: now,
    );
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(prefsKey, now.toIso8601String());
    } catch (_) {}
  }
}
