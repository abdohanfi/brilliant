# Brilliant Archery — Secure build with password recovery

## Included
- Captain-only first-time account setup and recurring login.
- Backend authentication using bcrypt password hashing.
- **Forgot Password** flow with a 6-digit email OTP.
- OTP expires after 10 minutes and has a maximum-attempt limit.
- Short-lived reset token is required before a new password can be saved.
- Recovery email: `bluhanfi@gmail.com`.
- The real captain password is never emailed or logged.
- Payment/renewal local notification when a player reaches 8 credited sessions with no pending makeup.
- Score tracking: configurable rounds, 3 or 6 arrows per round, per-arrow scores, total/max and percentage, plus player score history.
- `Made by HANAFY` footer with the supplied logo.

## Password recovery
From the login screen:

```text
Forgot password?
  -> enter username
  -> receive 6-digit code by email
  -> verify code
  -> create a new password
  -> log in normally
```

The backend does not know the original plaintext password because only its bcrypt hash is stored. Recovery therefore creates a new password rather than revealing the old one.

## Backend
See `backend/README.md`. SMTP must be configured for password recovery email delivery.

## Android notes
For production, use an HTTPS backend URL:

```bash
flutter run --dart-define=BACKEND_URL=https://your-domain.example
```

If testing a local HTTP backend on Android, Android may block cleartext HTTP depending on target SDK. Prefer HTTPS; otherwise enable cleartext traffic in the Android manifest only for development.

For Android 13+, local notifications require the `POST_NOTIFICATIONS` permission.

## Security
Do not hardcode SMTP passwords in the Flutter app or commit them into source code. Configure SMTP credentials only as backend environment variables.
