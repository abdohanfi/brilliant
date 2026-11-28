# Brilliant Archery — Local Login Build

This version has no backend and no API dependency.

- The captain creates a username and password on first launch.
- Credentials are stored only on the device; the password is stored as a salted SHA-256 hash.
- The same username and password are required on future launches.
- There is no password-recovery flow. Keep the credentials somewhere safe.
- Uninstalling the app or clearing app data removes the local login and academy data; first-time setup will appear again after reinstall.
- Payment reminders remain local Android notifications.

For Codemagic: build Android Release APK as before.


## 2026-11-29 fix
- Fixed runtime map/list type error when adding/editing default branch data.
- Changed app accent/theme from gold to blue.
