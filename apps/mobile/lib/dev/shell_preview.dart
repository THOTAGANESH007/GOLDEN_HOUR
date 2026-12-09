import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../app/shell/app_shell.dart';
import '../app/tabs/account_tab.dart';
import '../app/tabs/health_tab.dart';
import '../app/tabs/safety_tab.dart';
import '../core/theme/app_theme.dart';
import '../features/auth/data/auth_repository.dart';
import '../features/auth/domain/auth_provider.dart';
import '../features/auth/domain/auth_state.dart';
import '../features/profile/data/profile_models.dart';
import '../features/profile/data/profile_repository.dart';
import '../features/profile/domain/profile_provider.dart';
import '../features/profile/domain/profile_state.dart';
import '../l10n/app_localizations.dart';
import '../shared/widgets/widgets.dart';

/// Dev-only preview of the tab shell with sample data (no login, no backend):
///   flutter run -t lib/main_shell_preview.dart
class ShellPreviewApp extends StatefulWidget {
  const ShellPreviewApp({super.key});

  @override
  State<ShellPreviewApp> createState() => _ShellPreviewAppState();
}

class _ShellPreviewAppState extends State<ShellPreviewApp> {
  ThemeMode _mode = ThemeMode.light;
  Locale _locale = const Locale('en');

  late final GoRouter _router = GoRouter(
    initialLocation: '/home',
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(
          navigationShell: shell,
          initializePushNotifications: false,
        ),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(path: '/home', builder: (_, __) => _HomePlaceholder(this)),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/health', builder: (_, __) => const HealthTab()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/safety', builder: (_, __) => const SafetyTab()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/account', builder: (_, __) => const AccountTab()),
          ]),
        ],
      ),
      GoRoute(
        path: '/:any(.*)',
        builder: (_, state) => Scaffold(
          appBar: AppBar(title: Text(state.uri.path)),
          body: const EmptyStateWidget(
            icon: Icons.construction_rounded,
            title: 'Detail screen',
            description: 'In the real app this opens the existing screen.',
          ),
        ),
      ),
    ],
  );

  void toggleTheme() => setState(() =>
      _mode = _mode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark);

  void cycleLocale() => setState(() => _locale = switch (_locale.languageCode) {
        'en' => const Locale('hi'),
        'hi' => const Locale('es'),
        _ => const Locale('en'),
      });

  @override
  Widget build(BuildContext context) {
    return ProviderScope(
      overrides: [
        authNotifierProvider.overrideWith((ref) => _PreviewAuth()),
        profileNotifierProvider.overrideWith((ref) => _PreviewProfile()),
      ],
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        title: 'Golden Hour — Shell preview',
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: _mode,
        locale: _locale,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: _router,
      ),
    );
  }
}

class _HomePlaceholder extends StatelessWidget {
  const _HomePlaceholder(this.app);
  final _ShellPreviewAppState app;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Home')),
      body: Padding(
        padding: const EdgeInsets.all(AppSpacing.gutter),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const InfoBanner(
              message: 'The Home screen is redesigned in Phase 3. '
                  'Use the tabs below to preview Health, Safety and Account.',
            ),
            const SizedBox(height: AppSpacing.md),
            GoldenButton(
              label: 'Toggle dark mode',
              variant: GoldenButtonVariant.outlined,
              onPressed: app.toggleTheme,
            ),
            const SizedBox(height: AppSpacing.sm),
            GoldenButton(
              label: 'Switch language (EN → HI → ES)',
              variant: GoldenButtonVariant.outlined,
              onPressed: app.cycleLocale,
            ),
          ],
        ),
      ),
    );
  }
}

class _NoAuthRepo implements AuthRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _NoProfileRepo implements ProfileRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _PreviewAuth extends AuthNotifier {
  _PreviewAuth() : super(_NoAuthRepo()) {
    state = const AuthState(
      status: AuthStatus.authenticated,
      phone: '+91 98765 43210',
      userId: 'preview',
    );
  }
}

class _PreviewProfile extends ProfileNotifier {
  _PreviewProfile() : super(_NoProfileRepo()) {
    state = const ProfileState(
      profile: PatientProfile(
        id: 'preview',
        userId: 'preview',
        fullName: 'Ganesh Thota',
        bloodGroup: 'O+',
        qrIsActive: true,
      ),
    );
  }
}
