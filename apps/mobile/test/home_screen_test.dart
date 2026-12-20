import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:golden_hour/core/theme/app_theme.dart';
import 'package:golden_hour/features/profile/data/profile_models.dart';
import 'package:golden_hour/features/profile/data/profile_repository.dart';
import 'package:golden_hour/features/profile/domain/profile_provider.dart';
import 'package:golden_hour/features/profile/domain/profile_state.dart';
import 'package:golden_hour/features/profile/presentation/emergency_contacts_screen.dart';
import 'package:golden_hour/features/profile/presentation/profile_home_screen.dart';
import 'package:golden_hour/features/profile/presentation/widgets/add_contact_sheet.dart';
import 'package:golden_hour/l10n/app_localizations.dart';

class _FakeRepo implements ProfileRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Records the calls Home and the contacts screen make.
class _RecordingNotifier extends ProfileNotifier {
  _RecordingNotifier(ProfileState s) : super(_FakeRepo()) {
    state = s;
  }

  final qrToggles = <bool>[];
  final added = <EmergencyContact>[];
  final removed = <String>[];

  @override
  Future<void> loadProfileData() async {}

  @override
  Future<bool> toggleQrActive(bool isActive) async {
    qrToggles.add(isActive);
    state = state.copyWith(
      profile: PatientProfile(
        id: state.profile!.id,
        userId: state.profile!.userId,
        fullName: state.profile!.fullName,
        qrIsActive: isActive,
        wizardCompleted: state.profile!.wizardCompleted,
      ),
    );
    return true;
  }

  @override
  Future<bool> addEmergencyContact(EmergencyContact contact) async {
    added.add(contact);
    state = state.copyWith(contacts: [...state.contacts, contact]);
    return true;
  }

  @override
  Future<bool> deleteEmergencyContact(String contactId) async {
    removed.add(contactId);
    state = state.copyWith(
      contacts: state.contacts.where((c) => c.id != contactId).toList(),
    );
    return true;
  }
}

const _profile = PatientProfile(
  id: 'p-1',
  userId: 'u-1',
  fullName: 'Ganesh Thota',
  bloodGroup: 'O+',
  qrIsActive: true,
  wizardCompleted: true,
  allergies: ['Peanuts'],
  medications: [
    MedicationItem(name: 'Metformin', dosage: '500mg', frequency: 'Daily'),
    MedicationItem(name: 'Aspirin', dosage: '75mg', frequency: 'Daily'),
    MedicationItem(name: 'Vitamin D', dosage: '', frequency: 'Weekly'),
    MedicationItem(name: 'Insulin', dosage: '10u', frequency: 'Daily'),
  ],
);

EmergencyContact _contact(int i) => EmergencyContact(
      id: 'c-$i',
      name: 'Contact $i',
      relation: 'Friend',
      phone: '+91987654321$i',
    );

Widget _app(
  _RecordingNotifier notifier, {
  Locale locale = const Locale('en'),
  double textScale = 1.0,
  String initial = '/home',
}) {
  final router = GoRouter(
    initialLocation: initial,
    routes: [
      GoRoute(path: '/home', builder: (_, __) => const ProfileHomeScreen()),
      GoRoute(
        path: '/contacts',
        builder: (_, __) => const EmergencyContactsScreen(),
      ),
      GoRoute(
        path: '/:any(.*)',
        builder: (_, s) => Scaffold(body: Text('opened ${s.uri.path}')),
      ),
    ],
  );
  return ProviderScope(
    overrides: [profileNotifierProvider.overrideWith((ref) => notifier)],
    child: MaterialApp.router(
      theme: AppTheme.lightTheme,
      locale: locale,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: router,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
    ),
  );
}

Finder get _scrollable => find.byType(Scrollable).first;

void main() {
  setUp(() {
    // Phone-sized viewport (Pixel 7: 412x915 dp).
    final view = TestWidgetsFlutterBinding.ensureInitialized()
        .platformDispatcher
        .views
        .first;
    view.physicalSize = const Size(1236, 2745);
    view.devicePixelRatio = 3.0;
  });
  tearDown(() {
    final view =
        TestWidgetsFlutterBinding.instance.platformDispatcher.views.first;
    view.resetPhysicalSize();
    view.resetDevicePixelRatio();
  });

  group('greetingName', () {
    test('uses the first name and skips titles', () {
      expect(greetingName('Ganesh Thota'), 'Ganesh');
      expect(greetingName('Dr. Ramesh Rao'), 'Ramesh');
      expect(greetingName('  smt  Lakshmi  '), 'Lakshmi');
      expect(greetingName('Dr.'), 'Dr.');
      expect(greetingName(''), isNull);
      expect(greetingName(null), isNull);
    });
  });

  group('normalizePhoneNumber', () {
    test('accepts Indian mobile numbers in common formats', () {
      expect(normalizePhoneNumber('98765 43210'), '+919876543210');
      expect(normalizePhoneNumber('098765-43210'), '+919876543210');
      expect(normalizePhoneNumber('+91 98765 43210'), '+919876543210');
      expect(normalizePhoneNumber('0091 9876543210'), '+919876543210');
    });

    test('keeps foreign numbers and rejects junk', () {
      expect(normalizePhoneNumber('+1 415 555 0100'), '+14155550100');
      expect(normalizePhoneNumber('12345'), isNull);
      expect(normalizePhoneNumber(''), isNull);
      expect(normalizePhoneNumber('1234567890123456'), isNull);
    });
  });

  group('Home', () {
    testWidgets('shows the checklist prompt when setup is unfinished',
        (tester) async {
      final n = _RecordingNotifier(const ProfileState(
        profile: PatientProfile(id: 'p', userId: 'u', fullName: 'Asha'),
        completion: ProfileCompletion(score: 30, missing: ['blood_group']),
      ));
      await tester.pumpWidget(_app(n));
      await tester.pumpAndSettle();

      expect(find.text('Finish your medical setup'), findsOneWidget);
      // Only one prompt at a time: the profile nudge waits for setup.
      expect(find.byKey(const Key('profile_nudge_banner')), findsNothing);
      // Backend field names are shown as translated labels.
      expect(find.text('Missing: Blood Group'), findsOneWidget);
      expect(find.text('A few details are missing from your emergency profile'),
          findsOneWidget);

      await tester.tap(find.text('Open checklist'));
      await tester.pumpAndSettle();
      expect(find.text('opened /profile/wizard'), findsOneWidget);
    });

    testWidgets('ready profile: no prompt, ready status', (tester) async {
      final n = _RecordingNotifier(ProfileState(
        profile: _profile,
        completion: const ProfileCompletion(score: 100, missing: []),
        contacts: [_contact(1)],
      ));
      await tester.pumpWidget(_app(n));
      await tester.pumpAndSettle();

      expect(find.text('Hi, Ganesh'), findsOneWidget);
      expect(find.text('Your emergency profile is ready'), findsOneWidget);
      expect(find.text('Finish your medical setup'), findsNothing);
      expect(find.byKey(const Key('profile_nudge_banner')), findsNothing);
    });

    testWidgets('QR switch pauses and resumes the tag', (tester) async {
      final n = _RecordingNotifier(const ProfileState(profile: _profile));
      await tester.pumpWidget(_app(n));
      await tester.pumpAndSettle();

      expect(find.text('QR tag active'), findsOneWidget);
      await tester.tap(find.byKey(const Key('home_qr_switch')));
      await tester.pumpAndSettle();
      expect(n.qrToggles, [false]);
      expect(find.text('QR tag paused'), findsOneWidget);
    });

    testWidgets('quick actions and Show QR open their screens', (tester) async {
      final n = _RecordingNotifier(const ProfileState(profile: _profile));
      await tester.pumpWidget(_app(n));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('home_show_qr')));
      await tester.pumpAndSettle();
      expect(find.text('opened /qr'), findsOneWidget);
    });

    testWidgets('medications show the first three and a count of the rest',
        (tester) async {
      final n = _RecordingNotifier(const ProfileState(profile: _profile));
      await tester.pumpWidget(_app(n));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('+1 more'), 200,
          scrollable: _scrollable);

      expect(find.text('Metformin · 500mg'), findsOneWidget);
      expect(find.text('Vitamin D'), findsOneWidget); // no dosage → name only
      expect(find.text('Insulin · 10u'), findsNothing);
      expect(find.text('Peanuts'), findsOneWidget);
      expect(find.text('None recorded'), findsOneWidget); // conditions
    });

    testWidgets('medical info Edit opens the wizard, which edits those lists',
        (tester) async {
      final n = _RecordingNotifier(const ProfileState(profile: _profile));
      await tester.pumpWidget(_app(n));
      await tester.pumpAndSettle();
      final edit = find.text('Edit');
      await tester.scrollUntilVisible(edit, 200, scrollable: _scrollable);
      await tester.ensureVisible(edit);
      await tester.pumpAndSettle();

      await tester.tap(edit);
      await tester.pumpAndSettle();
      expect(find.text('opened /profile/wizard'), findsOneWidget);
    });

    testWidgets('previews three contacts and links to the full list',
        (tester) async {
      final n = _RecordingNotifier(ProfileState(
        profile: _profile,
        contacts: [for (var i = 1; i <= 5; i++) _contact(i)],
      ));
      await tester.pumpWidget(_app(n));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Contact 3'), 200,
          scrollable: _scrollable);

      expect(find.text('Contact 4'), findsNothing);
      await tester.ensureVisible(find.text('See all'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('See all'));
      await tester.pumpAndSettle();
      expect(find.text('5 of 5 · alerted when your QR is scanned'),
          findsOneWidget);
      expect(find.text('Contact 5'), findsOneWidget);
    });

    testWidgets('no contacts: add one from Home with validation',
        (tester) async {
      final n = _RecordingNotifier(const ProfileState(profile: _profile));
      await tester.pumpWidget(_app(n));
      await tester.pumpAndSettle();
      final addButton = find.text('Add contact');
      await tester.scrollUntilVisible(addButton, 200, scrollable: _scrollable);
      await tester.ensureVisible(addButton); // built offscreen ≠ on screen
      await tester.pumpAndSettle();
      expect(find.text('No emergency contacts yet'), findsOneWidget);

      await tester.tap(addButton);
      await tester.pumpAndSettle();
      expect(find.text('Add emergency contact'), findsOneWidget);

      // Empty form → both fields flagged, nothing saved.
      await tester.tap(find.byKey(const Key('add_contact_save')));
      await tester.pumpAndSettle();
      expect(find.text('Enter a name and a phone number'), findsNWidgets(2));
      expect(n.added, isEmpty);

      await tester.enterText(find.byKey(const Key('add_contact_name')), 'Ravi');
      await tester.enterText(find.byKey(const Key('add_contact_phone')), '123');
      await tester.tap(find.byKey(const Key('add_contact_save')));
      await tester.pumpAndSettle();
      expect(find.text('Enter a valid 10-digit mobile number'), findsOneWidget);

      await tester.enterText(
          find.byKey(const Key('add_contact_phone')), '98765 43210');
      await tester.tap(find.byKey(const Key('add_contact_save')));
      await tester.pumpAndSettle();

      expect(n.added.single.phone, '+919876543210');
      expect(n.added.single.relation, 'Spouse');
      expect(find.text('Add emergency contact'), findsNothing); // sheet closed
      expect(find.text('Added Ravi to emergency contacts'), findsOneWidget);
      expect(find.text('Ravi'), findsOneWidget); // now listed on Home
    });

    testWidgets('Hindi at 200% text size lays out without overflow',
        (tester) async {
      final n = _RecordingNotifier(ProfileState(
        profile: _profile,
        completion: const ProfileCompletion(score: 60, missing: ['allergies']),
        contacts: [_contact(1)],
      ));
      await tester
          .pumpWidget(_app(n, locale: const Locale('hi'), textScale: 2.0));
      await tester.pumpAndSettle();

      expect(find.text('नमस्ते, Ganesh'), findsOneWidget);
      // Missing profile fields are translated too (backend sends 'allergies').
      expect(find.text('बाकी: एलर्जी'), findsOneWidget);
      // Scroll the whole page; any RenderFlex overflow fails the test.
      for (final text in [
        'त्वरित कार्य',
        'ज़रूरी चिकित्सा जानकारी',
        'Contact 1'
      ]) {
        await tester.scrollUntilVisible(find.text(text), 300,
            scrollable: _scrollable);
      }
      expect(tester.takeException(), isNull);
    });
  });

  group('Emergency contacts screen', () {
    testWidgets('removing a contact asks first, then deletes it',
        (tester) async {
      final n = _RecordingNotifier(ProfileState(
        profile: _profile,
        contacts: [_contact(1), _contact(2)],
      ));
      await tester.pumpWidget(_app(n, initial: '/contacts'));
      await tester.pumpAndSettle();

      expect(find.text('Primary · Friend · +919876543211'), findsOneWidget);
      await tester.tap(find.byTooltip('Remove Contact 2'));
      await tester.pumpAndSettle();
      expect(find.text('Remove contact?'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(n.removed, isEmpty);

      await tester.tap(find.byTooltip('Remove Contact 2'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Remove'));
      await tester.pumpAndSettle();
      expect(n.removed, ['c-2']);
      expect(find.text('Removed Contact 2'), findsOneWidget);
      expect(find.text('Contact 2'), findsNothing);
    });

    testWidgets('at the limit the add button is replaced by a notice',
        (tester) async {
      final n = _RecordingNotifier(ProfileState(
        profile: _profile,
        contacts: [for (var i = 1; i <= 5; i++) _contact(i)],
      ));
      await tester.pumpWidget(_app(n, initial: '/contacts'));
      await tester.pumpAndSettle();

      expect(find.byType(FloatingActionButton), findsNothing);
      expect(find.text('You can add up to 5 contacts'), findsOneWidget);
    });

    testWidgets('links to contact groups', (tester) async {
      final n = _RecordingNotifier(
          ProfileState(profile: _profile, contacts: [_contact(1)]));
      await tester.pumpWidget(_app(n, initial: '/contacts'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Contact groups'));
      await tester.pumpAndSettle();
      expect(find.text('opened /contacts/groups'), findsOneWidget);
    });
  });
}
