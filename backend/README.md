# Brilliant Archery backend

This backend provides the single captain account, login, and password recovery for the app.

## Security design
- The captain password is hashed with bcrypt and is never stored in plaintext.
- The password is never emailed.
- Password recovery uses a random 6-digit OTP sent to the configured recovery email (`bluhanfi@gmail.com`).
- The OTP expires after 10 minutes and is invalidated after too many incorrect attempts.
- After OTP verification, the backend issues a short-lived random reset token; the new password is accepted only with that token.
- Reset codes and reset tokens are stored only as SHA-256 hashes in the backend database.

## Recovery flow
1. Tap **Forgot password?** on the login screen.
2. Enter the captain username.
3. The backend emails a 6-digit reset code to the recovery email.
4. Enter the code in the app.
5. Choose a new password.
6. Log in with the new password from then on.

## Run locally

```bash
python -m venv .venv
# activate the environment
pip install -r requirements.txt
uvicorn app:app --host 0.0.0.0 --port 8000
```

## SMTP environment variables

Password recovery needs SMTP configured on the backend machine/server:

```text
SMTP_HOST=smtp.example.com
SMTP_PORT=587
SMTP_USER=...
SMTP_PASSWORD=...
SMTP_FROM=...
```

For Gmail SMTP, use an app-specific password where supported; do not put your Gmail password in the Flutter code. SMTP secrets stay only on the server.

## Flutter backend URL

Android emulator default: `http://10.0.2.2:8000`

For a physical phone or deployed server, build with:

```bash
flutter run --dart-define=BACKEND_URL=https://your-domain.example
```

Use HTTPS in production.
