# Codemagic build

This is a complete Flutter project including the Android platform folder.

Recommended Codemagic settings:
- Project type: Flutter
- Platform: Android
- Flutter channel/version: Stable
- Build mode: Release
- Artifact: APK

The Android project already has core library desugaring enabled for `flutter_local_notifications`.

For the backend, set the build-time variable when you have a public HTTPS backend URL:

`--dart-define=BACKEND_URL=https://your-backend.example`

For an initial UI-only APK build, the app will still compile with the default backend URL, but login/recovery features need the backend running to work.
