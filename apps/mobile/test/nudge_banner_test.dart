import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:golden_hour/core/theme/app_theme.dart';
import 'package:golden_hour/features/profile/data/profile_models.dart';
import 'package:golden_hour/features/profile/data/profile_repository.dart';
import 'package:golden_hour/features/profile/domain/nudge_banner_provider.dart';
import 'package:golden_hour/features/profile/domain/profile_provider.dart';
import 'package:golden_hour/features/profile/domain/profile_state.dart';
import 'package:golden_hour/features/profile/presentation/profile_home_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeProfileRepository implements ProfileRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _StubProfileNotifier extends ProfileNotifier {
  _StubProfileNotifier(ProfileState initialState)
      : super(_FakeProfileRepository()) {
    state = initialState;
  }

  @override
  Future<void> loadProfileData() async {}
}

Widget _buildHomeApp({
  required ProfileState profileState,
  required DateTime Function() clock,
}) {
  final router = GoRouter(
    initialLocation: '/home',
    routes: [
      GoRoute(
        path: '/home',
        builder: (context, state) => const ProfileHomeScreen(),
      ),
      GoRoute(
        path: '/profile/edit',
        builder: (context, state) => const Scaffold(
          body: Center(child: Text('Edit Profile Page')),
        ),
      ),
    ],
  );

  return ProviderScope(
    overrides: [
      profileNotifierProvider.overrideWith(
        (ref) => _StubProfileNotifier(profileState),
      ),
      nudgeClockProvider.overrideWithValue(clock),
    ],
    child: MaterialApp.router(
      theme: AppTheme.lightTheme,
      routerConfig: router,
    ),
  );
}

PatientProfile _sampleProfile() {
  return const PatientProfile(
    id: 'profile-1',
    userId: 'user-1',
    fullName: 'Asha Rao',
    bloodGroup: 'O+',
    wizardCompleted: true,
  );
}

void main() {
  group('Phase 18 — Profile Completion Nudge Banner', () {
    testWidgets('renders banner when score < 80% and hides when score >= 80%',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final baseTime = DateTime.utc(2026, 12, 6, 9, 0);

      await tester.pumpWidget(
        _buildHomeApp(
          profileState: ProfileState(
            profile: _sampleProfile(),
            completion: const ProfileCompletion(
              score: 45,
              missing: ['allergies', 'medications', 'emergency_contacts'],
            ),
          ),
          clock: () => baseTime,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('profile_nudge_banner')), findsOneWidget);
      expect(
        find.text('Complete your profile to help responders save your life'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('nudge_later_button')), findsOneWidget);
      expect(find.byKey(const Key('nudge_complete_now_button')), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await tester.pumpWidget(
        _buildHomeApp(
          profileState: ProfileState(
            profile: _sampleProfile(),
            completion: const ProfileCompletion(score: 80, missing: []),
          ),
          clock: () => baseTime,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('profile_nudge_banner')), findsNothing);
    });

    testWidgets('dismisses on Later and enforces 7-day cooldown',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      DateTime now = DateTime.utc(2026, 12, 6, 9, 0);

      final lowCompletionState = ProfileState(
        profile: _sampleProfile(),
        completion: const ProfileCompletion(
          score: 55,
          missing: ['medications'],
        ),
      );

      await tester.pumpWidget(
        _buildHomeApp(
          profileState: lowCompletionState,
          clock: () => now,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('profile_nudge_banner')), findsOneWidget);

      await tester.tap(find.byKey(const Key('nudge_later_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('profile_nudge_banner')), findsNothing);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(NudgeBannerNotifier.prefsKey), isNotNull);

      // Rebuild at now + 3 days: still within 7-day cooldown.
      now = now.add(const Duration(days: 3));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await tester.pumpWidget(
        _buildHomeApp(
          profileState: lowCompletionState,
          clock: () => now,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('profile_nudge_banner')), findsNothing);

      // Rebuild at +8 days total (5 days after +3): cooldown expired -> banner returns.
      now = now.add(const Duration(days: 5));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await tester.pumpWidget(
        _buildHomeApp(
          profileState: lowCompletionState,
          clock: () => now,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('profile_nudge_banner')), findsOneWidget);
    });

    testWidgets('tapping Complete Now navigates to /profile/edit',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final baseTime = DateTime.utc(2026, 12, 6, 9, 0);

      await tester.pumpWidget(
        _buildHomeApp(
          profileState: ProfileState(
            profile: _sampleProfile(),
            completion: const ProfileCompletion(
              score: 60,
              missing: ['allergies'],
            ),
          ),
          clock: () => baseTime,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('nudge_complete_now_button')));
      await tester.pumpAndSettle();

      expect(find.text('Edit Profile Page'), findsOneWidget);
    });
  });
}
