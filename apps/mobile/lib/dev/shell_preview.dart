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
import '../features/profile/presentation/emergency_contacts_screen.dart';
import '../features/profile/presentation/profile_home_screen.dart';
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
            GoRoute(
                path: '/home', builder: (_, __) => const ProfileHomeScreen()),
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
        path: '/contacts',
        builder: (_, __) => const EmergencyContactsScreen(),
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

  void toggleTheme() => setState(
      () => _mode = _mode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark);

  void cycleLocale() => setState(() => _locale = switch (_locale.languageCode) {
        'en' => const Locale('hi'),
        'hi' => const Locale('te'),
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
        builder: (context, child) => Stack(
          children: [
            child!,
            Positioned(
              left: 8,
              bottom: 96,
              child: _PreviewControls(app: this),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tiny floating controls so the preview can switch theme and language.
class _PreviewControls extends StatelessWidget {
  const _PreviewControls({required this.app});
  final _ShellPreviewAppState app;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black54,
      shape: const StadiumBorder(),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: 'Toggle dark mode',
            icon: const Icon(Icons.contrast_rounded, color: Colors.white),
            onPressed: app.toggleTheme,
          ),
          IconButton(
            tooltip: 'Switch language (EN → HI → TE)',
            icon: const Icon(Icons.translate_rounded, color: Colors.white),
            onPressed: app.cycleLocale,
          ),
        ],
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
        gender: 'Male',
        dateOfBirth: '1998-04-12',
        qrIsActive: true,
        wizardCompleted: true,
        allergies: ['Penicillin', 'Peanuts'],
        chronicConditions: ['Asthma'],
        medications: [
          MedicationItem(
              name: 'Salbutamol', dosage: '100mcg', frequency: 'As needed'),
          MedicationItem(
              name: 'Montelukast', dosage: '10mg', frequency: 'Daily'),
        ],
      ),
      completion:
          ProfileCompletion(score: 75, missing: ['insurance', 'doctor_phone']),
      contacts: [
        EmergencyContact(
            id: 'c1',
            name: 'Lakshmi Thota',
            relation: 'Parent',
            phone: '+919876543210'),
        EmergencyContact(
            id: 'c2',
            name: 'Ravi Kumar',
            relation: 'Friend',
            phone: '+919812345678'),
      ],
    );
  }

  @override
  Future<void> loadProfileData() async {}

  @override
  Future<bool> toggleQrActive(bool isActive) async {
    final p = state.profile!;
    state = state.copyWith(
      profile: PatientProfile(
        id: p.id,
        userId: p.userId,
        fullName: p.fullName,
        bloodGroup: p.bloodGroup,
        gender: p.gender,
        dateOfBirth: p.dateOfBirth,
        allergies: p.allergies,
        chronicConditions: p.chronicConditions,
        medications: p.medications,
        wizardCompleted: p.wizardCompleted,
        qrIsActive: isActive,
      ),
    );
    return true;
  }

  @override
  Future<bool> addEmergencyContact(EmergencyContact contact) async {
    state = state.copyWith(contacts: [
      ...state.contacts,
      EmergencyContact(
        id: 'c${state.contacts.length + 1}',
        name: contact.name,
        relation: contact.relation,
        phone: contact.phone,
      ),
    ]);
    return true;
  }

  @override
  Future<bool> deleteEmergencyContact(String contactId) async {
    state = state.copyWith(
        contacts: state.contacts.where((c) => c.id != contactId).toList());
    return true;
  }
}
