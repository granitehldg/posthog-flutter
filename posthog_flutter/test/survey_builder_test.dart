import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:posthog_flutter/src/posthog_observer.dart';
import 'package:posthog_flutter/src/surveys/models/posthog_display_survey.dart';
import 'package:posthog_flutter/src/surveys/survey_builder.dart';
import 'package:posthog_flutter/src/surveys/survey_service.dart';
import 'package:posthog_flutter/src/surveys/widgets/survey_bottom_sheet.dart';

void main() {
  final survey = PostHogDisplaySurvey.fromDict({
    'id': 'custom',
    'name': 'Test survey',
    'questions': [
      {'type': 'open', 'question': 'Why?', 'isOptional': false},
    ],
  });

  Future<void> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        navigatorObservers: [PosthogObserver()],
        home: const Scaffold(body: Text('Home')),
      ),
    );
    await tester.pumpAndSettle();
  }

  tearDown(() {
    SurveyService().hideSurvey();
    SurveyService().surveyBuilder = null;
    PosthogObserver.clearCurrentContext();
  });

  testWidgets('calls the builder once even when the sheet rebuilds', (
    tester,
  ) async {
    final controllers = <PostHogSurveyController>[];
    var useCustom = true;
    SurveyService().surveyBuilder = (context, controller) {
      controllers.add(controller);
      return useCustom ? const _CustomSurvey() : null;
    };
    await pumpApp(tester);

    final showing = SurveyService().showSurvey(
      survey,
      (_) {},
      (_, __, ___) async => null,
      (_) {},
    );
    await tester.pumpAndSettle();
    expect(find.byType(_CustomSurvey), findsOneWidget);

    // Changing the flag answer and opening the keyboard must not swap the UI.
    useCustom = false;
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();

    expect(controllers, hasLength(1));
    expect(find.byType(_CustomSurvey), findsOneWidget);
    expect(find.byType(SurveyBottomSheet), findsNothing);

    SurveyService().hideSurvey();
    await tester.pumpAndSettle();
    await showing;
  });

  testWidgets('close removes only the survey when a route is above it', (
    tester,
  ) async {
    late PostHogSurveyController controller;
    SurveyService().surveyBuilder = (context, c) {
      controller = c;
      return const _CustomSurvey();
    };
    final closed = <String>[];
    await pumpApp(tester);

    final showing = SurveyService().showSurvey(
      survey,
      (_) {},
      (_, __, ___) async => null,
      (s) => closed.add(s.id),
    );
    await tester.pumpAndSettle();

    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    navigator.push(
      MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('Above')),
      ),
    );
    await tester.pumpAndSettle();

    controller.close();
    await tester.pumpAndSettle();
    await showing;

    expect(closed, ['custom']);
    expect(find.text('Above'), findsOneWidget);
    expect(find.byType(_CustomSurvey), findsNothing);
  });

  testWidgets('close pops the survey sheet when it is on top', (tester) async {
    late PostHogSurveyController controller;
    SurveyService().surveyBuilder = (context, c) {
      controller = c;
      return const _CustomSurvey();
    };
    final closed = <String>[];
    await pumpApp(tester);

    final showing = SurveyService().showSurvey(
      survey,
      (_) {},
      (_, __, ___) async => null,
      (s) => closed.add(s.id),
    );
    await tester.pumpAndSettle();

    controller.close();
    await tester.pumpAndSettle();
    await showing;

    expect(closed, ['custom']);
    expect(find.byType(_CustomSurvey), findsNothing);
    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets('shows the default sheet when the builder returns null', (
    tester,
  ) async {
    SurveyService().surveyBuilder = (context, controller) => null;
    await pumpApp(tester);

    final showing = SurveyService().showSurvey(
      survey,
      (_) {},
      (_, __, ___) async => null,
      (_) {},
    );
    await tester.pumpAndSettle();

    expect(find.byType(SurveyBottomSheet), findsOneWidget);

    SurveyService().hideSurvey();
    await tester.pumpAndSettle();
    await showing;
  });

  testWidgets('shows the default sheet when the builder throws', (
    tester,
  ) async {
    SurveyService().surveyBuilder =
        (context, controller) => throw StateError('builder failed');
    await pumpApp(tester);

    final showing = SurveyService().showSurvey(
      survey,
      (_) {},
      (_, __, ___) async => null,
      (_) {},
    );
    await tester.pumpAndSettle();

    expect(find.byType(SurveyBottomSheet), findsOneWidget);

    SurveyService().hideSurvey();
    await tester.pumpAndSettle();
    await showing;
  });

  testWidgets('reports a dismissal when the sheet is popped without close', (
    tester,
  ) async {
    SurveyService().surveyBuilder =
        (context, controller) => const _CustomSurvey();
    final closed = <String>[];
    await pumpApp(tester);

    final showing = SurveyService().showSurvey(
      survey,
      (_) {},
      (_, __, ___) async => null,
      (s) => closed.add(s.id),
    );
    await tester.pumpAndSettle();

    // What a swipe or the back button does.
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pumpAndSettle();
    await showing;

    expect(closed, ['custom']);
    expect(find.byType(_CustomSurvey), findsNothing);
  });

  testWidgets('reports the close once when close is called', (tester) async {
    late PostHogSurveyController controller;
    SurveyService().surveyBuilder = (context, c) {
      controller = c;
      return const _CustomSurvey();
    };
    final closed = <String>[];
    await pumpApp(tester);

    final showing = SurveyService().showSurvey(
      survey,
      (_) {},
      (_, __, ___) async => null,
      (s) => closed.add(s.id),
    );
    await tester.pumpAndSettle();

    controller.close();
    controller.close();
    await tester.pumpAndSettle();
    await showing;

    expect(closed, ['custom']);
  });

  testWidgets('submit does nothing after close', (tester) async {
    late PostHogSurveyController controller;
    SurveyService().surveyBuilder = (context, c) {
      controller = c;
      return const _CustomSurvey();
    };
    var responses = 0;
    await pumpApp(tester);

    final showing = SurveyService().showSurvey(
      survey,
      (_) {},
      (_, __, ___) async {
        responses++;
        return null;
      },
      (_) {},
    );
    await tester.pumpAndSettle();

    controller.close();
    await tester.pumpAndSettle();
    await showing;

    expect(await controller.submit(0, 'late answer'), isNull);
    expect(responses, 0);
  });
}

class _CustomSurvey extends StatelessWidget {
  const _CustomSurvey();

  @override
  Widget build(BuildContext context) =>
      const SizedBox(height: 200, child: TextField());
}
