import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_hour/features/ai_guidance/data/guidance_models.dart';
import 'package:golden_hour/features/ai_guidance/data/guidance_repository.dart';
import 'package:golden_hour/features/ai_guidance/presentation/ai_guidance_screen.dart';

class _FakeGuidanceRepository extends GuidanceRepository {
  _FakeGuidanceRepository({this.completer}) : super(dio: Dio());

  final Completer<AiGuidanceResponse>? completer;
  String? lastSituation;

  @override
  Future<AiGuidanceResponse> fetchGuidance(String situation) async {
    lastSituation = situation;
    if (completer != null) {
      return completer!.future;
    }
    return AiGuidanceResponse(
      logId: 'log-1',
      situation: situation,
      summary: 'Apply firm direct pressure to control bleeding.',
      steps: const [
        'Press clean sterile cloth firmly onto wound.',
        'Maintain steady pressure for 10 minutes.',
        'Dial 112 or 108 if bleeding continues.',
      ],
      warningSigns: const ['Blood soaking through cloth', 'Dizziness'],
      callEmergencyImmediately: true,
      disclaimer: 'EMERGENCY SAFETY DISCLAIMER',
      source: 'gemini',
      isFallback: false,
      remainingRequestsThisHour: 9,
      createdAt: DateTime(2026, 12, 2),
    );
  }
}

void main() {
  group('AiGuidanceScreen Widget Tests', () {
    testWidgets('disclaimer is always visible across initial, loading, and result states',
        (tester) async {
      final completer = Completer<AiGuidanceResponse>();
      final fakeRepo = _FakeGuidanceRepository(completer: completer);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            guidanceRepositoryProvider.overrideWithValue(fakeRepo),
          ],
          child: const MaterialApp(
            home: AiGuidanceScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Initial input state + disclaimer
      expect(find.text('EMERGENCY SAFETY DISCLAIMER'), findsOneWidget);
      expect(find.text('Describe the emergency situation'), findsOneWidget);
      expect(find.text('Get Emergency Guidance'), findsOneWidget);

      // 2. Enter text and trigger loading state
      await tester.enterText(
        find.byType(TextField),
        'Deep arm cut with bleeding',
      );
      await tester.tap(find.text('Get Emergency Guidance'));
      await tester.pump();

      expect(find.text('EMERGENCY SAFETY DISCLAIMER'), findsOneWidget);
      expect(
        find.text('Analyzing emergency situation safely...'),
        findsOneWidget,
      );

      // 3. Complete API request and verify result cards + disclaimer remain visible
      completer.complete(
        AiGuidanceResponse(
          logId: 'log-2',
          situation: 'Deep arm cut with bleeding',
          summary: 'Apply firm direct pressure to control bleeding.',
          steps: const [
            'Press clean sterile cloth firmly onto wound.',
            'Maintain steady pressure for 10 minutes.',
          ],
          warningSigns: const ['Blood soaking through cloth'],
          callEmergencyImmediately: true,
          disclaimer: 'EMERGENCY SAFETY DISCLAIMER',
          source: 'gemini',
          isFallback: false,
          remainingRequestsThisHour: 9,
          createdAt: DateTime(2026, 12, 2),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('EMERGENCY SAFETY DISCLAIMER'), findsOneWidget);
      expect(find.text('Situational Summary'), findsOneWidget);
      expect(
        find.text('Apply firm direct pressure to control bleeding.'),
        findsOneWidget,
      );
      expect(
        find.text('Press clean sterile cloth firmly onto wound.'),
        findsOneWidget,
      );
      expect(find.text('Warning Signs to Watch'), findsOneWidget);
      expect(find.text('Gemini AI'), findsOneWidget);
    });

    testWidgets('validates short input without calling API and keeps disclaimer visible',
        (tester) async {
      final fakeRepo = _FakeGuidanceRepository();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            guidanceRepositoryProvider.overrideWithValue(fakeRepo),
          ],
          child: const MaterialApp(
            home: AiGuidanceScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Get Emergency Guidance'));
      await tester.pumpAndSettle();

      expect(fakeRepo.lastSituation, isNull);
      expect(
        find.text('Please describe the emergency situation in a few words.'),
        findsOneWidget,
      );
      expect(find.text('EMERGENCY SAFETY DISCLAIMER'), findsOneWidget);
    });
  });
}

