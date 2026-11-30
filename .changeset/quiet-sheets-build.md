---
'posthog_flutter': minor
---

Add `PostHogConfig.surveyBuilder` to replace the built-in survey sheet with your own UI on iOS and Android. The SDK keeps handling targeting, event triggers, branching, partial responses, seen state and the `survey shown`, `survey sent` and `survey dismissed` events. The builder gets a `PostHogSurveyController` (`survey`, `markShown`, `submit`, `close`) and can return `null` to keep the default UI for a survey. Also exports the survey models a custom UI needs.
