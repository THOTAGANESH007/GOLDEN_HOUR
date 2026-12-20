import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/localization/l10n.dart';
import '../../core/theme/app_tokens.dart';
import '../../features/notifications/services/fcm_service.dart';
import '../../features/sos/presentation/sos_button_widget.dart';

/// One bottom-navigation destination.
class AppTab {
  const AppTab({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String Function(AppLocalizations l10n) label;
}

/// Order must match the branches of the `StatefulShellRoute` in the router.
final appTabs = <AppTab>[
  AppTab(
    icon: Icons.home_outlined,
    selectedIcon: Icons.home_rounded,
    label: (l) => l.tabHome,
  ),
  AppTab(
    icon: Icons.favorite_outline_rounded,
    selectedIcon: Icons.favorite_rounded,
    label: (l) => l.tabHealth,
  ),
  AppTab(
    icon: Icons.shield_outlined,
    selectedIcon: Icons.shield_rounded,
    label: (l) => l.tabSafety,
  ),
  AppTab(
    icon: Icons.person_outline_rounded,
    selectedIcon: Icons.person_rounded,
    label: (l) => l.tabAccount,
  ),
];

/// The signed-in app frame: bottom navigation, the always-available SOS
/// button, and app-wide side effects that must run exactly once
/// (push-notification wiring).
///
/// Each tab is a separate navigation branch, so switching tabs keeps its
/// scroll position and state. Detail screens are pushed on the root navigator
/// and cover the tab bar.
class AppShell extends ConsumerStatefulWidget {
  const AppShell({
    super.key,
    required this.navigationShell,
    this.initializePushNotifications = true,
  });

  final StatefulNavigationShell navigationShell;

  /// Disabled in widget tests, which have no Firebase.
  final bool initializePushNotifications;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  @override
  void initState() {
    super.initState();
    if (widget.initializePushNotifications) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _initPush());
    }
  }

  Future<void> _initPush() async {
    final fcm = ref.read(fcmServiceProvider);
    await fcm.initialize(
      onForegroundMessage: (message) {
        if (!mounted) return;
        final tokens = context.tokens;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: tokens.emergency,
            duration: const Duration(seconds: 8),
            content: Row(
              children: [
                Icon(Icons.emergency_rounded, color: tokens.onEmergency),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        message.notification?.title ??
                            context.l10n.appEmergencyAlert,
                        style: context.text.titleSmall
                            ?.copyWith(color: tokens.onEmergency),
                      ),
                      Text(
                        message.notification?.body ??
                            context.l10n.appYourQrWasScanned,
                        style: context.text.bodySmall
                            ?.copyWith(color: tokens.onEmergency),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            action: SnackBarAction(
              label: context.l10n.appView,
              textColor: tokens.onEmergency,
              onPressed: () => context.push('/scan-history'),
            ),
          ),
        );
      },
      onNotificationClick: (message) {
        if (!mounted) return;
        final data = message.data;
        final route = data['route']?.toString();
        if (route != null && route.isNotEmpty) {
          context.push(route);
        } else if (data['type'] == 'profile_nudge') {
          context.push('/profile/edit');
        } else {
          context.push('/scan-history');
        }
      },
    );
    await fcm.syncTokenWithBackend();
  }

  void _onDestinationSelected(int index) {
    final shell = widget.navigationShell;
    if (index != shell.currentIndex) HapticFeedback.selectionClick();
    // Re-tapping the active tab returns it to its first screen.
    shell.goBranch(index, initialLocation: index == shell.currentIndex);
  }

  @override
  Widget build(BuildContext context) {
    final shell = widget.navigationShell;
    final l10n = context.l10n;
    final onHome = shell.currentIndex == 0;

    return PopScope(
      // Android back on another tab returns to Home before leaving the app.
      canPop: onHome,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) shell.goBranch(0);
      },
      child: Scaffold(
        body: shell,
        floatingActionButton: const SosButtonWidget(),
        floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
        bottomNavigationBar: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: context.tokens.border)),
          ),
          child: NavigationBar(
            selectedIndex: shell.currentIndex,
            onDestinationSelected: _onDestinationSelected,
            destinations: [
              for (final tab in appTabs)
                NavigationDestination(
                  icon: Icon(tab.icon),
                  selectedIcon: Icon(tab.selectedIcon),
                  label: tab.label(l10n),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
