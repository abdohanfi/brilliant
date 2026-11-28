# Brilliant Archery — Review notes

Version 1.3.0+4

- Sessions tab changed to a true monthly calendar view.
- Previous/next month navigation added.
- Training days are marked in blue; tap a training day to show that day’s session(s).
- The full month session list remains available when no day is selected.
- Branch schedule generation was hardened for mismatched/duplicate day-time schedule entries.
- Local-only captain login retained; no backend/API is used.
- Unneeded Android INTERNET permission removed.
- Android notification permission remains for payment reminders.
- Dart source delimiter/static structure checks passed in the review environment.

A full Flutter/Gradle compile must still be run by Codemagic because the review container does not include the Flutter SDK.
