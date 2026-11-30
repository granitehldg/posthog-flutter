import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:posthog_flutter_example/survey_builder_screen.dart';
import 'package:posthog_flutter/posthog_flutter.dart';

/// Runs `surveyBuilder` inside the built example app on iOS or Android: the
/// builder's widget replaces the default sheet for one survey, and a builder
/// that returns `null` keeps the SDK's default sheet.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final config = PostHogConfig('phc_survey_builder_integration_test')
      ..surveys = false
      ..captureApplicationLifecycleEvents = false
      ..surveyBuilder = exampleSurveyBuilder;
    await Posthog().setup(config);
  });

  Future<void> pumpScreen(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        navigatorObservers: [PosthogObserver()],
        home: const SurveyBuilderScreen(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shows the builder UI for its survey', (tester) async {
    await pumpScreen(tester);

    await tester.tap(find.text('Show survey with custom UI'));
    await tester.pumpAndSettle();

    expect(find.text('CUSTOM SURVEY UI'), findsOneWidget);
    expect(find.text('What do you like most about this app?'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();

    expect(find.text('CUSTOM SURVEY UI'), findsNothing);
  });

  testWidgets('keeps the default UI when the builder returns null', (
    tester,
  ) async {
    await pumpScreen(tester);

    await tester.tap(find.text('Show survey with default UI'));
    await tester.pumpAndSettle();

    expect(find.text('CUSTOM SURVEY UI'), findsNothing);
    expect(find.text('What do you like most about this app?'), findsOneWidget);
  });
}
