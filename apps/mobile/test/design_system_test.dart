import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_hour/core/theme/app_colors.dart';
import 'package:golden_hour/core/theme/app_theme.dart';
import 'package:golden_hour/shared/widgets/widgets.dart';

double _luminance(Color c) {
  double ch(double v) =>
      v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * ch(c.r) + 0.7152 * ch(c.g) + 0.0722 * ch(c.b);
}

double contrast(Color a, Color b) {
  final la = _luminance(a), lb = _luminance(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

Widget _host(Widget child, {ThemeData? theme, double textScale = 1.0}) {
  return MaterialApp(
    theme: theme,
    home: MediaQuery(
      data: MediaQueryData(
        size: const Size(360, 800),
        textScaler: TextScaler.linear(textScale),
        disableAnimations: true,
      ),
      child: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.gutter),
          child: child,
        ),
      ),
    ),
  );
}

/// Every component once, as a screen would use them.
Widget _kitchenSink() {
  return const Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SectionHeader(title: 'Emergency contacts', actionLabel: 'See all', onAction: _noop),
      InfoBanner(
        tone: AppTone.warning,
        title: 'Profile incomplete',
        message: 'Add your blood group so responders can help faster.',
        actionLabel: 'Complete now',
        onAction: _noop,
        onDismiss: _noop,
      ),
      SizedBox(height: 12),
      AppCard(
        child: Column(children: [
          KeyValueRow(label: 'Blood group', value: 'O+', emphasize: true),
          KeyValueRow(label: 'Allergies', value: null),
        ]),
      ),
      SizedBox(height: 12),
      AppListGroup(children: [
        AppListRow(
          title: 'Medication reminders',
          subtitle: '2 reminders today',
          icon: Icons.medication_rounded,
          tone: AppTone.info,
          onTap: _noop,
        ),
        AppListRow(
          title: 'Delete account',
          icon: Icons.delete_outline_rounded,
          destructive: true,
          onTap: _noop,
        ),
      ]),
      SizedBox(height: 12),
      Row(children: [
        Expanded(child: QuickActionTile(icon: Icons.qr_code_2_rounded, label: 'My QR', onTap: _noop)),
        SizedBox(width: 12),
        Expanded(child: QuickActionTile(icon: Icons.local_hospital_rounded, label: 'Nearby help', onTap: _noop, badgeCount: 3)),
      ]),
      SizedBox(height: 12),
      Wrap(spacing: 8, children: [
        StatusPill(label: 'Active', type: StatusPillType.success),
        StatusPill(label: 'Pending', type: StatusPillType.warning, isSolid: true),
      ]),
      SizedBox(height: 12),
      Row(children: [AppAvatar(name: 'Ganesh Thota'), SizedBox(width: 12), SkeletonBox(width: 120)]),
      SkeletonListRow(),
      GoldenButton(label: 'Trigger SOS', icon: Icons.sos_rounded, variant: GoldenButtonVariant.danger, onPressed: _noop),
    ],
  );
}

void _noop() {}

void main() {
  group('Theme', () {
    test('light and dark themes carry their own semantic tokens', () {
      expect(AppTheme.lightTheme.extension<AppTokens>(), AppTokens.light);
      expect(AppTheme.darkTheme.extension<AppTokens>(), AppTokens.dark);
    });

    test('a single type scale is defined for every role', () {
      final t = AppTheme.lightTheme.textTheme;
      expect(t.titleMedium?.fontSize, 16);
      expect(t.bodyMedium?.fontSize, 14);
      expect(t.labelLarge?.fontSize, 15);
      expect(t.displaySmall?.fontSize, 32);
    });

    test('accent colour drives primary but never the emergency colour', () {
      const teal = Color(0xFF0F766E);
      final themed = AppTheme.buildLightTheme(teal);
      expect(themed.colorScheme.primary, teal);
      expect(themed.extension<AppTokens>()!.emergency, AppColors.primary);
    });

    test('text on surfaces meets WCAG AA (4.5:1) in light and dark', () {
      for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
        final s = theme.colorScheme;
        final t = theme.extension<AppTokens>()!;
        final name = theme.brightness.name;
        expect(contrast(s.onSurface, s.surface), greaterThan(4.5), reason: '$name onSurface');
        expect(contrast(s.onSurfaceVariant, s.surface), greaterThan(4.5), reason: '$name onSurfaceVariant');
        expect(contrast(t.textMuted, s.surface), greaterThan(4.5), reason: '$name textMuted');
        expect(contrast(t.onSuccessContainer, t.successContainer), greaterThan(4.5), reason: '$name success');
        expect(contrast(t.onWarningContainer, t.warningContainer), greaterThan(4.5), reason: '$name warning');
        expect(contrast(t.onInfoContainer, t.infoContainer), greaterThan(4.5), reason: '$name info');
        expect(contrast(t.onEmergencyContainer, t.emergencyContainer), greaterThan(4.5), reason: '$name emergency');
        expect(contrast(s.onErrorContainer, s.errorContainer), greaterThan(4.5), reason: '$name error');
        expect(contrast(t.onSuccess, t.success), greaterThan(4.5), reason: '$name solid success');
        expect(contrast(t.onInfo, t.info), greaterThan(4.5), reason: '$name solid info');
        expect(contrast(t.onEmergency, t.emergency), greaterThan(4.5), reason: '$name solid emergency (SOS)');
        expect(contrast(s.onPrimaryContainer, s.primaryContainer), greaterThan(4.5), reason: '$name tonal button');
      }
    });
  });

  group('Components', () {
    testWidgets('tokens fall back safely with no app theme', (tester) async {
      late AppTokens tokens;
      await tester.pumpWidget(MaterialApp(
        home: Builder(builder: (context) {
          tokens = context.tokens;
          return const SizedBox();
        }),
      ));
      expect(tokens, AppTokens.light);
    });

    for (final entry in {
      'light': AppTheme.lightTheme,
      'dark': AppTheme.darkTheme,
      'no theme': null,
    }.entries) {
      testWidgets('every component renders without overflow (${entry.key})',
          (tester) async {
        await tester.pumpWidget(_host(_kitchenSink(), theme: entry.value));
        expect(tester.takeException(), isNull);
        expect(find.text('Medication reminders'), findsOneWidget);
      });
    }

    testWidgets('components survive 200% text size at phone width',
        (tester) async {
      await tester.pumpWidget(
          _host(_kitchenSink(), theme: AppTheme.lightTheme, textScale: 2.0));
      expect(tester.takeException(), isNull);
    });

    testWidgets('AppListRow and QuickActionTile are tappable buttons',
        (tester) async {
      var rowTaps = 0, tileTaps = 0;
      await tester.pumpWidget(_host(
        Column(children: [
          AppListRow(title: 'Family', icon: Icons.group, onTap: () => rowTaps++),
          QuickActionTile(icon: Icons.qr_code, label: 'My QR', onTap: () => tileTaps++),
        ]),
        theme: AppTheme.lightTheme,
      ));
      await tester.tap(find.text('Family'));
      await tester.tap(find.text('My QR'));
      expect(rowTaps, 1);
      expect(tileTaps, 1);
      expect(find.byIcon(Icons.chevron_right_rounded), findsOneWidget);
      expect(tester.getSemantics(find.bySemanticsLabel('My QR')),
          matchesSemantics(isButton: true, label: 'My QR', hasTapAction: true));
    });

    testWidgets('InfoBanner fires action and dismiss callbacks', (tester) async {
      var acted = false, dismissed = false;
      await tester.pumpWidget(_host(
        InfoBanner(
          message: 'You are offline',
          actionLabel: 'Retry',
          onAction: () => acted = true,
          onDismiss: () => dismissed = true,
        ),
        theme: AppTheme.lightTheme,
      ));
      await tester.tap(find.text('Retry'));
      await tester.tap(find.byIcon(Icons.close_rounded));
      expect(acted, isTrue);
      expect(dismissed, isTrue);
    });

    testWidgets('KeyValueRow shows a muted placeholder for missing values',
        (tester) async {
      await tester.pumpWidget(_host(
        const KeyValueRow(label: 'Allergies', value: '  ', emptyText: 'None recorded'),
        theme: AppTheme.lightTheme,
      ));
      expect(find.text('None recorded'), findsOneWidget);
    });

    testWidgets('AppAvatar shows initials without a photo', (tester) async {
      await tester.pumpWidget(_host(
        const Row(children: [
          AppAvatar(name: 'Ganesh Thota'),
          AppAvatar(name: 'madhu'),
          AppAvatar(name: ''),
        ]),
        theme: AppTheme.lightTheme,
      ));
      expect(find.text('GT'), findsOneWidget);
      expect(find.text('M'), findsOneWidget);
      expect(find.text('?'), findsOneWidget);
    });

    testWidgets('skeletons stop animating when the OS reduces motion',
        (tester) async {
      await tester.pumpWidget(_host(const SkeletonListRow(), theme: AppTheme.lightTheme));
      // pumpAndSettle would time out if the pulse kept repeating.
      await tester.pumpAndSettle();
      expect(find.byType(SkeletonBox), findsNWidgets(3));
    });
  });
}
