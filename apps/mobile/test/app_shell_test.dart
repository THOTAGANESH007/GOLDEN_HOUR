import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:golden_hour/app/routes/app_router.dart';
import 'package:golden_hour/app/shell/app_shell.dart';
import 'package:golden_hour/app/tabs/account_tab.dart';
import 'package:golden_hour/app/tabs/health_tab.dart';
import 'package:golden_hour/app/tabs/safety_tab.dart';
import 'package:golden_hour/core/theme/app_theme.dart';
import 'package:golden_hour/features/auth/data/auth_repository.dart';
import 'package:golden_hour/features/auth/domain/auth_provider.dart';
import 'package:golden_hour/features/auth/domain/auth_state.dart';
import 'package:golden_hour/features/profile/data/profile_models.dart';
import 'package:golden_hour/features/profile/data/profile_repository.dart';
import 'package:golden_hour/features/profile/domain/profile_provider.dart';
import 'package:golden_hour/features/profile/domain/profile_state.dart';
import 'package:golden_hour/features/sos/data/sos_repository.dart';
import 'package:golden_hour/features/sos/domain/sos_provider.dart';
import 'package:golden_hour/features/sos/presentation/sos_button_widget.dart';
import 'package:golden_hour/l10n/app_localizations.dart';

class _FakeAuthRepository implements AuthRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeProfileRepository implements ProfileRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSosRepository implements SosRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAlarm implements SosAlarmController {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _AuthNotifier extends AuthNotifier {
  _AuthNotifier(AuthState s) : super(_FakeAuthRepository()) {
    state = s;
  }
}

class _ProfileNotifier extends ProfileNotifier {
  _ProfileNotifier(ProfileState s) : super(_FakeProfileRepository()) {
    state = s;
  }
}

const _profile = PatientProfile(
  id: 'p-1',
  userId: 'user-1',
  fullName: 'Ganesh Thota',
  bloodGroup: 'O+',
  qrIsActive: true,
);

/// Same shell/branch structure as the production router, with a stand-in
/// Home tab and a stand-in detail route.
GoRouter _testRouter() => GoRouter(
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
                path: '/home',
                builder: (_, __) => const _HomeStandIn(),
              ),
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
            appBar: AppBar(),
            body: Text('detail ${state.uri.path}'),
          ),
        ),
      ],
    );

class _HomeStandIn extends StatefulWidget {
  const _HomeStandIn();

  @override
  State<_HomeStandIn> createState() => _HomeStandInState();
}

class _HomeStandInState extends State<_HomeStandIn> {
  int taps = 0;

  @override
  Widget build(BuildContext context) => Center(
        child: TextButton(
          onPressed: () => setState(() => taps++),
          child: Text('home taps: $taps'),
        ),
      );
}

Widget _app(GoRouter router, {Locale locale = const Locale('en')}) {
  return ProviderScope(
    overrides: [
      authNotifierProvider.overrideWith((ref) => _AuthNotifier(
          const AuthState(
              status: AuthStatus.authenticated,
              phone: '+919876543210',
              userId: 'user-1'))),
      profileNotifierProvider.overrideWith(
          (ref) => _ProfileNotifier(const ProfileState(profile: _profile))),
      sosNotifierProvider.overrideWith((ref) => SosNotifier(
            repo: _FakeSosRepository(),
            locationFetcher: () async => (lat: 0.0, lon: 0.0),
            alarmController: _FakeAlarm(),
          )),
    ],
    child: MaterialApp.router(
      theme: AppTheme.lightTheme,
      routerConfig: router,
      locale: locale,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
    ),
  );
}

Finder _tab(String label) => find.descendant(
    of: find.byType(NavigationBar), matching: find.text(label));

/// Every path pattern registered in a route tree, including shell branches.
Set<String> _paths(List<RouteBase> routes, [String prefix = '']) {
  final out = <String>{};
  for (final r in routes) {
    var p = prefix;
    if (r is GoRoute) {
      p = r.path.startsWith('/') ? r.path : '$prefix/${r.path}';
      out.add(p);
    }
    out.addAll(_paths(r.routes, p));
  }
  return out;
}

void main() {
  // Phone-sized viewport (Pixel 7: 412x915 dp).
  setUp(() {
    final binding = TestWidgetsFlutterBinding.ensureInitialized();
    binding.platformDispatcher.views.first
      ..physicalSize = const Size(1236, 2745)
      ..devicePixelRatio = 3.0;
  });
  tearDown(() {
    TestWidgetsFlutterBinding.instance.platformDispatcher.views.first
      ..resetPhysicalSize()
      ..resetDevicePixelRatio();
  });

  testWidgets('bottom navigation switches between the four tabs',
      (tester) async {
    await tester.pumpWidget(_app(_testRouter()));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    for (final label in ['Home', 'Health', 'Safety', 'Account']) {
      expect(_tab(label), findsOneWidget);
    }

    await tester.tap(_tab('Health'));
    await tester.pumpAndSettle();
    expect(find.text('Medical details'), findsOneWidget);

    await tester.tap(_tab('Safety'));
    await tester.pumpAndSettle();
    expect(find.text('Nearby hospitals & blood banks'), findsOneWidget);

    await tester.tap(_tab('Account'));
    await tester.pumpAndSettle();
    expect(find.text('Ganesh Thota'), findsOneWidget);
    expect(find.text('+919876543210'), findsOneWidget);
  });

  testWidgets('SOS button is available on every tab', (tester) async {
    await tester.pumpWidget(_app(_testRouter()));
    await tester.pumpAndSettle();
    for (final label in ['Home', 'Health', 'Safety', 'Account']) {
      await tester.tap(_tab(label));
      await tester.pumpAndSettle();
      expect(find.byType(SosButtonWidget), findsOneWidget, reason: label);
    }
  });

  testWidgets('each tab keeps its state when switching away and back',
      (tester) async {
    await tester.pumpWidget(_app(_testRouter()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('home taps: 0'));
    await tester.pump();
    await tester.tap(find.text('home taps: 1'));
    await tester.pumpAndSettle();

    await tester.tap(_tab('Safety'));
    await tester.pumpAndSettle();
    await tester.tap(_tab('Home'));
    await tester.pumpAndSettle();

    expect(find.text('home taps: 2'), findsOneWidget);
  });

  testWidgets('detail screens open full-screen over the tab bar',
      (tester) async {
    await tester.pumpWidget(_app(_testRouter()));
    await tester.pumpAndSettle();

    await tester.tap(_tab('Health'));
    await tester.pumpAndSettle();
    await tester.dragUntilVisible(
      find.text('Medication reminders'),
      find.byType(CustomScrollView).hitTestable(),
      const Offset(0, -300),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Medication reminders'));
    await tester.pumpAndSettle();

    expect(find.text('detail /reminders'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);

    // Back returns to the Health tab with the bar visible again.
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Medical details'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('Android back on another tab returns to Home instead of exiting',
      (tester) async {
    await tester.pumpWidget(_app(_testRouter()));
    await tester.pumpAndSettle();

    await tester.tap(_tab('Account'));
    await tester.pumpAndSettle();
    expect(find.text('Ganesh Thota'), findsOneWidget);

    final handled = await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(handled, isTrue, reason: 'back press must be consumed, not exit');
    expect(find.textContaining('home taps'), findsOneWidget);
  });

  testWidgets('tabs are translated (Hindi)', (tester) async {
    await tester.pumpWidget(_app(_testRouter(), locale: const Locale('hi')));
    await tester.pumpAndSettle();
    for (final label in ['होम', 'स्वास्थ्य', 'सुरक्षा', 'खाता']) {
      expect(_tab(label), findsOneWidget);
    }
  });

  test('every hub link points to a route the real router defines', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final router = container.read(appRouterProvider);
    final registered = _paths(router.configuration.routes);

    final l = lookupAppLocalizations(const Locale('en'));
    final links = [
      ...HealthTab.sections(l),
      ...SafetyTab.sections(l),
      ...AccountTab.sections(l),
    ].expand((s) => s.items).map((i) => i.route).toList();

    expect(links, isNotEmpty);
    for (final route in links) {
      expect(registered, contains(route), reason: 'broken hub link: $route');
    }
    for (final tab in ['/home', '/health', '/safety', '/account']) {
      expect(registered, contains(tab));
    }
  });
}
