import 'package:flutter/material.dart';
import 'package:posthog_flutter/posthog_flutter.dart';
// This screen invokes the bridge directly to show deterministic local surveys.
// ignore: implementation_imports
import 'package:posthog_flutter/src/posthog_flutter_platform_interface.dart';

const _customSurveyId = 'survey-builder-custom';

Map<String, dynamic> _survey(String id, String name) => {
  'id': id,
  'name': name,
  'questions': [
    {
      'id': 'q1',
      'type': 'open',
      'question': 'What do you like most about this app?',
      'isOptional': false,
      'buttonText': 'Next',
    },
    {
      'id': 'q2',
      'type': 'open',
      'question': 'Anything we should improve?',
      'isOptional': true,
      'buttonText': 'Submit',
    },
  ],
};

/// For `PostHogConfig.surveyBuilder`: renders [_customSurveyId] with
/// [CustomSurveySheet] and returns `null` for every other survey, so those
/// keep the default UI.
Widget? exampleSurveyBuilder(
  BuildContext context,
  PostHogSurveyController controller,
) {
  if (controller.survey.id != _customSurveyId) return null;
  return CustomSurveySheet(controller: controller);
}

class SurveyBuilderScreen extends StatelessWidget {
  const SurveyBuilderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('surveyBuilder')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ElevatedButton(
              onPressed: () => PosthogFlutterPlatformInterface.instance
                  .showSurvey(_survey(_customSurveyId, 'Custom UI')),
              child: const Text('Show survey with custom UI'),
            ),
            const SizedBox(height: 8),
            ElevatedButton(
              // The builder returns null for this id, so the SDK's default
              // sheet is used.
              onPressed: () => PosthogFlutterPlatformInterface.instance
                  .showSurvey(_survey('survey-builder-default', 'Default UI')),
              child: const Text('Show survey with default UI'),
            ),
          ],
        ),
      ),
    );
  }
}

/// A minimal custom survey UI for open-text questions.
class CustomSurveySheet extends StatefulWidget {
  const CustomSurveySheet({super.key, required this.controller});

  final PostHogSurveyController controller;

  @override
  State<CustomSurveySheet> createState() => _CustomSurveySheetState();
}

class _CustomSurveySheetState extends State<CustomSurveySheet> {
  late int _index = widget.controller.survey.initialQuestionIndex;
  final _text = TextEditingController();
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    widget.controller.markShown();
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _busy = true);
    final next = await widget.controller.submit(_index, _text.text);
    if (!mounted) return;
    if (next == null || next.isSurveyCompleted) {
      Navigator.of(context).maybePop();
      return;
    }
    setState(() {
      _index = next.questionIndex;
      _busy = false;
      _text.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final question = widget.controller.survey.questions[_index];
    return PopScope(
      onPopInvokedWithResult: (_, _) => widget.controller.close(),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          24,
          24,
          24,
          24 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'CUSTOM SURVEY UI',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              ],
            ),
            Text(
              question.question,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            TextField(controller: _text),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _busy ? null : _submit,
              child: Text(question.buttonText ?? 'Submit'),
            ),
          ],
        ),
      ),
    );
  }
}
