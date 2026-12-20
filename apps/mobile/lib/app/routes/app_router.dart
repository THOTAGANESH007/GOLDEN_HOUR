import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import '../shell/app_shell.dart';
import '../tabs/account_tab.dart';
import '../tabs/health_tab.dart';
import '../tabs/safety_tab.dart';
import '../../features/auth/presentation/otp_verify_screen.dart';
import '../../features/auth/presentation/phone_input_screen.dart';
import '../../features/auth/presentation/splash_screen.dart';
import '../../features/documents/presentation/documents_screen.dart';
import '../../features/location/presentation/live_map_screen.dart';
import '../../features/notifications/presentation/notifications_screen.dart';
import '../../features/notifications/presentation/notification_centre_screen.dart';
import '../../features/offline_guides/presentation/guide_detail_screen.dart';
import '../../features/offline_guides/presentation/guides_screen.dart';
import '../../features/onboarding/presentation/onboarding_screen.dart';
import '../../features/profile/presentation/contact_group_screen.dart';
import '../../features/profile/presentation/emergency_contacts_screen.dart';
import '../../features/profile/presentation/edit_profile_screen.dart';
import '../../features/profile/presentation/health_report_screen.dart';
import '../../features/profile/presentation/privacy_settings_screen.dart';
import '../../features/profile/presentation/profile_home_screen.dart';
import '../../features/profile/presentation/wizard/profile_wizard_screen.dart';
import '../../features/qr/presentation/qr_display_screen.dart';
import '../../features/qr/presentation/qr_preview_webview.dart';
import '../../features/qr/presentation/qr_share_screen.dart';
import '../../features/scan_history/data/scan_models.dart';
import '../../features/scan_history/presentation/scan_detail_screen.dart';
import '../../features/scan_history/presentation/scan_history_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/wearable/presentation/wearable_watch_screen.dart';
import '../../features/ai_guidance/presentation/ai_guidance_screen.dart';
import '../../features/forum/presentation/forum_screen.dart';
import '../../features/forum/presentation/thread_detail_screen.dart';
import '../../features/nfc/presentation/nfc_read_screen.dart';
import '../../features/nfc/presentation/nfc_write_screen.dart';
import '../../features/profile/data/profile_models.dart';
import '../../features/reminders/presentation/add_reminder_screen.dart';
import '../../features/reminders/presentation/reminders_screen.dart';
import '../../features/family/presentation/family_dashboard_screen.dart';
import '../../features/family/presentation/family_members_screen.dart';
import '../../features/family/presentation/invite_screen.dart';
import '../../features/nearby/presentation/nearby_screen.dart';
import '../../features/timeline/presentation/timeline_screen.dart';
import '../../features/insurance/presentation/insurance_form_screen.dart';
import '../../features/id_card/presentation/emergency_id_card_screen.dart';
import '../../features/sos/presentation/sos_active_screen.dart';

CustomTransitionPage<void> _buildSmoothTransition({
  required GoRouterState state,
  required Widget child,
}) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 250),
    reverseTransitionDuration: const Duration(milliseconds: 200),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final fade = CurvedAnimation(parent: animation, curve: Curves.easeInOut);
      final slide = Tween<Offset>(
        begin: const Offset(0.04, 0),
        end: Offset.zero,
      ).animate(
        CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
      );
      return FadeTransition(
        opacity: fade,
        child: SlideTransition(position: slide, child: child),
      );
    },
  );
}

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/splash',
    observers: [SentryNavigatorObserver()],
    routes: [
      GoRoute(
        path: '/splash',
        pageBuilder: (context, state) => _buildSmoothTransition(
          state: state,
          child: const SplashScreen(),
        ),
      ),
      GoRoute(
        path: '/onboarding',
        pageBuilder: (context, state) => _buildSmoothTransition(
          state: state,
          child: const OnboardingScreen(),
        ),
      ),
      GoRoute(
        path: '/login',
        pageBuilder: (context, state) => _buildSmoothTransition(
          state: state,
          child: const PhoneInputScreen(),
        ),
      ),
      GoRoute(
        path: '/verify-otp',
        pageBuilder: (context, state) => _buildSmoothTransition(
          state: state,
          child: const OtpVerifyScreen(),
        ),
      ),
      // Signed-in app: four tabs with independent navigation stacks.
      // Every other route below is top-level, so it opens full-screen over
      // the tab bar with a back button.
      StatefulShellRoute.indexedStack(
        pageBuilder: (context, state, navigationShell) =>
            _buildSmoothTransition(
          state: state,
          child: AppShell(navigationShell: navigationShell),
        ),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/home',
              pageBuilder: (context, state) =>
                  const NoTransitionPage(child: ProfileHomeScreen()),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/health',
              pageBuilder: (context, state) =>
                  const NoTransitionPage(child: HealthTab()),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/safety',
              pageBuilder: (context, state) =>
                  const NoTransitionPage(child: SafetyTab()),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/account',
              pageBuilder: (context, state) =>
                  const NoTransitionPage(child: AccountTab()),
            ),
          ]),
        ],
      ),
      GoRoute(
        path: '/profile/wizard',
        pageBuilder: (context, state) => _buildSmoothTransition(
          state: state,
          child: const ProfileWizardScreen(),
        ),
      ),
      GoRoute(
        path: '/profile/edit',
        pageBuilder: (context, state) => _buildSmoothTransition(
          state: state,
          child: const EditProfileScreen(),
        ),
      ),
      GoRoute(
        path: '/profile/privacy',
        pageBuilder: (context, state) => _buildSmoothTransition(
          state: state,
          child: const PrivacySettingsScreen(),
        ),
      ),
      GoRoute(
        path: '/profile/health-report',
        pageBuilder: (context, state) => _buildSmoothTransition(
          state: state,
          child: const HealthReportScreen(),
        ),
      ),
      GoRoute(
        path: '/qr',
        pageBuilder: (context, state) => _buildSmoothTransition(
          state: state,
          child: const QRDisplayScreen(),
        ),
      ),
      GoRoute(
        path: '/qr/share',
        pageBuilder: (context, state) => _buildSmoothTransition(
          state: state,
          child: const QRShareScreen(),
        ),
      ),
      GoRoute(
        path: '/qr/preview',
        pageBuilder: (context, state) => _buildSmoothTransition(
          state: state,
          child: QRPreviewWebview(
            initialUid: state.uri.queryParameters['uid'],
          ),
        ),
      ),
      GoRoute(
        path: '/notifications',
        pageBuilder: (context, state) => _buildSmoothTransition(
          state: state,
          child: const NotificationsScreen(),
        ),
      ),
      GoRoute(
        path: '/notifications/inbox',
        pageBuilder: (context, state) => _buildSmoothTransition(
          state: state,
          child: const NotificationCentreScreen(),
        ),
      ),
      GoRoute(
        path: '/documents',
        pageBuilder: (context, state) => _buildSmoothTransition(
          state: state,
          child: const DocumentsScreen(),
        ),
      ),
      GoRoute(
        path: '/scan-history',
        pageBuilder: (context, state) => _buildSmoothTransition(
          state: state,
          child: const ScanHistoryScreen(),
        ),
      ),
      GoRoute(
        path: '/scan-history/detail',
        pageBuilder: (context, state) {
          final scanId = state.uri.queryParameters['id'] ?? '';
          final initial = state.extra;
          return _buildSmoothTransition(
            state: state,
            child: ScanDetailScreen(
              scanId: scanId,
              // The history list passes the item so details show instantly.
              initialEvent: initial is ScanHistoryItem ? initial : null,
            ),
          );
        },
      ),
      GoRoute(
        path: '/settings',
        pageBuilder: (context, state) => _buildSmoothTransition(
          state: state,
          child: const SettingsScreen(),
        ),
      ),
      GoRoute(
        path: '/guides',
        pageBuilder: (context, state) => _buildSmoothTransition(
          state: state,
          child: const GuidesScreen(),
        ),
      ),
      GoRoute(
        path: '/guides/:id',
        pageBuilder: (context, state) {
          final guideId = state.pathParameters['id'] ?? '';
          return _buildSmoothTransition(
            state: state,
            child: GuideDetailScreen(guideId: guideId),
          );
        },
      ),
      GoRoute(
        path: '/contacts',
        pageBuilder: (context, state) => _buildSmoothTransition(
          state: state,
          child: const EmergencyContactsScreen(),
        ),
      ),
      GoRoute(
        path: '/contacts/groups',
        pageBuilder: (context, state) => _buildSmoothTransition(
          state: state,
          child: const ContactGroupScreen(),
        ),
      ),
      GoRoute(
        path: '/location/map',
        pageBuilder: (context, state) => _buildSmoothTransition(
          state: state,
          child: const LiveMapScreen(),
        ),
      ),
      GoRoute(
        path: '/wearable',
        pageBuilder: (context, state) => _buildSmoothTransition(
          state: state,
          child: const WearableWatchScreen(),
        ),
      ),
      GoRoute(
        path: '/ai-guidance',
        pageBuilder: (context, state) => _buildSmoothTransition(
          state: state,
          child: const AiGuidanceScreen(),
        ),
      ),
      GoRoute(
        path: '/forum',
        pageBuilder: (context, state) => _buildSmoothTransition(
          state: state,
          child: const ForumScreen(),
        ),
      ),
      GoRoute(
        path: '/forum/:id',
        pageBuilder: (context, state) {
          final threadId = state.pathParameters['id'] ?? '';
          return _buildSmoothTransition(
            state: state,
            child: ThreadDetailScreen(threadId: threadId),
          );
        },
      ),
      GoRoute(
        path: '/sos-active',
        pageBuilder: (context, state) => _buildSmoothTransition(
          state: state,
          child: const SosActiveScreen(),
        ),
      ),
      GoRoute(
        path: '/nfc/write',
        pageBuilder: (context, state) => _buildSmoothTransition(
          state: state,
          child: const NfcWriteScreen(),
        ),
      ),
      GoRoute(
        path: '/nfc/read',
        pageBuilder: (context, state) => _buildSmoothTransition(
          state: state,
          child: const NfcReadScreen(),
        ),
      ),
      GoRoute(
        path: '/reminders',
        pageBuilder: (context, state) => _buildSmoothTransition(
          state: state,
          child: const RemindersScreen(),
        ),
      ),
      GoRoute(
        path: '/reminders/add',
        pageBuilder: (context, state) {
          final med = state.extra is MedicationItem
              ? state.extra as MedicationItem
              : null;
          return _buildSmoothTransition(
            state: state,
            child: AddReminderScreen(initialMedication: med),
          );
        },
      ),
      GoRoute(
        path: '/family',
        pageBuilder: (context, state) => _buildSmoothTransition(
          state: state,
          child: const FamilyMembersScreen(),
        ),
      ),
      GoRoute(
        path: '/family/invite',
        pageBuilder: (context, state) => _buildSmoothTransition(
          state: state,
          child: const InviteScreen(),
        ),
      ),
      GoRoute(
        path: '/family/dashboard/:userId',
        pageBuilder: (context, state) {
          final userId = state.pathParameters['userId'] ?? '';
          return _buildSmoothTransition(
            state: state,
            child: FamilyDashboardScreen(memberUserId: userId),
          );
        },
      ),
      GoRoute(
        path: '/nearby',
        pageBuilder: (context, state) => _buildSmoothTransition(
          state: state,
          child: const NearbyScreen(),
        ),
      ),
      GoRoute(
        path: '/timeline',
        pageBuilder: (context, state) => _buildSmoothTransition(
          state: state,
          child: const TimelineScreen(),
        ),
      ),
      GoRoute(
        path: '/profile/insurance',
        pageBuilder: (context, state) => _buildSmoothTransition(
          state: state,
          child: const InsuranceFormScreen(),
        ),
      ),
      GoRoute(
        path: '/id-card',
        pageBuilder: (context, state) => _buildSmoothTransition(
          state: state,
          child: const EmergencyIdCardScreen(),
        ),
      ),
    ],
  );
});
