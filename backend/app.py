import hashlib
import os
import secrets
import sqlite3
import smtplib
from datetime import datetime, timedelta, timezone
from email.message import EmailMessage
from pathlib import Path

from fastapi import FastAPI, HTTPException
from pydantic import BaseModel, Field
from passlib.context import CryptContext

APP_DIR = Path(__file__).resolve().parent
DB_PATH = APP_DIR / 'auth.db'
ADMIN_EMAIL = 'bluhanfi@gmail.com'
RESET_CODE_MINUTES = 10
RESET_MAX_ATTEMPTS = 5
RESET_TOKEN_MINUTES = 10

pwd_context = CryptContext(schemes=['bcrypt'], deprecated='auto')
app = FastAPI(title='Brilliant Archery Auth Backend')


class Credentials(BaseModel):
    username: str = Field(min_length=3, max_length=64)
    password: str = Field(min_length=6, max_length=128)


class ForgotPasswordRequest(BaseModel):
    username: str = Field(min_length=3, max_length=64)


class VerifyResetCodeRequest(BaseModel):
    username: str = Field(min_length=3, max_length=64)
    code: str = Field(min_length=6, max_length=6)


class ResetPasswordRequest(BaseModel):
    reset_token: str = Field(min_length=20, max_length=256)
    new_password: str = Field(min_length=6, max_length=128)


def db():
    conn = sqlite3.connect(DB_PATH)
    conn.execute(
        'CREATE TABLE IF NOT EXISTS captain ('
        'id INTEGER PRIMARY KEY CHECK (id = 1), '
        'username TEXT NOT NULL UNIQUE, '
        'password_hash TEXT NOT NULL, '
        'created_at TEXT NOT NULL)'
    )
    conn.execute(
        'CREATE TABLE IF NOT EXISTS password_reset ('
        'id INTEGER PRIMARY KEY CHECK (id = 1), '
        'username TEXT NOT NULL, '
        'code_hash TEXT NOT NULL, '
        'expires_at TEXT NOT NULL, '
        'attempts INTEGER NOT NULL DEFAULT 0, '
        'reset_token_hash TEXT, '
        'reset_token_expires_at TEXT)'
    )
    conn.commit()
    return conn


def get_captain():
    conn = db()
    try:
        return conn.execute(
            'SELECT username, password_hash, created_at FROM captain WHERE id=1'
        ).fetchone()
    finally:
        conn.close()


def _smtp_settings():
    host = os.getenv('SMTP_HOST')
    user = os.getenv('SMTP_USER')
    password = os.getenv('SMTP_PASSWORD')
    sender = os.getenv('SMTP_FROM', user or '')
    port = int(os.getenv('SMTP_PORT', '587'))
    return host, user, password, sender, port


def _send_email(subject: str, body: str):
    host, user, password, sender, port = _smtp_settings()
    if not host or not user or not password or not sender:
        raise RuntimeError('SMTP is not configured on the backend')

    msg = EmailMessage()
    msg['Subject'] = subject
    msg['From'] = sender
    msg['To'] = ADMIN_EMAIL
    msg.set_content(body)

    with smtplib.SMTP(host, port, timeout=15) as smtp:
        smtp.starttls()
        smtp.login(user, password)
        smtp.send_message(msg)


def send_setup_notification(username: str):
    """Send an admin notification. Passwords are never emailed or logged."""
    try:
        _send_email(
            'Brilliant Archery captain account created',
            f'A Brilliant Archery captain account was created.\n\n'
            f'Username: {username}\n'
            f'Time (UTC): {datetime.now(timezone.utc).isoformat()}\n\n'
            'For security, the password is never sent by email.',
        )
    except RuntimeError:
        # Email is optional during initial local development.
        print('SMTP is not configured; setup email was skipped.')


def send_reset_code(username: str, code: str):
    _send_email(
        'Brilliant Archery password reset code',
        f'A password reset was requested for the Brilliant Archery captain account.\n\n'
        f'Username: {username}\n'
        f'Reset code: {code}\n'
        f'Valid for: {RESET_CODE_MINUTES} minutes\n\n'
        'If you did not request this reset, ignore this email.',
    )


def _sha256(value: str) -> str:
    return hashlib.sha256(value.encode('utf-8')).hexdigest()


@app.get('/health')
def health():
    return {'ok': True}


@app.get('/status')
def status():
    return {'configured': get_captain() is not None}


@app.post('/setup')
def setup(creds: Credentials):
    if get_captain() is not None:
        raise HTTPException(status_code=409, detail='Captain account is already configured')

    username = creds.username.strip()
    if not username:
        raise HTTPException(status_code=400, detail='Username cannot be empty')

    password_hash = pwd_context.hash(creds.password)
    conn = db()
    try:
        conn.execute(
            'INSERT INTO captain (id, username, password_hash, created_at) VALUES (1, ?, ?, ?)',
            (username, password_hash, datetime.now(timezone.utc).isoformat()),
        )
        conn.commit()
    finally:
        conn.close()

    try:
        send_setup_notification(username)
    except Exception as exc:
        # Account creation should not fail only because SMTP is unavailable.
        print(f'Setup email failed: {exc}')

    return {'ok': True}


@app.post('/login')
def login(creds: Credentials):
    row = get_captain()
    if row is None:
        raise HTTPException(status_code=409, detail='Captain account is not configured yet')

    username, password_hash, _ = row
    if creds.username.strip() != username or not pwd_context.verify(creds.password, password_hash):
        raise HTTPException(status_code=401, detail='Invalid username or password')

    return {'ok': True}


@app.post('/forgot-password')
def forgot_password(req: ForgotPasswordRequest):
    row = get_captain()
    username = req.username.strip()

    # Use a generic message so this endpoint does not reveal whether a username exists.
    generic = {
        'ok': True,
        'message': 'If the username is valid, a reset code has been sent to the recovery email.',
    }

    if row is None or username != row[0]:
        return generic

    code = f'{secrets.randbelow(1_000_000):06d}'
    expires_at = datetime.now(timezone.utc) + timedelta(minutes=RESET_CODE_MINUTES)

    conn = db()
    try:
        conn.execute(
            'INSERT INTO password_reset '
            '(id, username, code_hash, expires_at, attempts, reset_token_hash, reset_token_expires_at) '
            'VALUES (1, ?, ?, ?, 0, NULL, NULL) '
            'ON CONFLICT(id) DO UPDATE SET '
            'username=excluded.username, code_hash=excluded.code_hash, expires_at=excluded.expires_at, '
            'attempts=0, reset_token_hash=NULL, reset_token_expires_at=NULL',
            (username, _sha256(code), expires_at.isoformat()),
        )
        conn.commit()
    finally:
        conn.close()

    try:
        send_reset_code(username, code)
    except Exception as exc:
        # A reset cannot be completed if the code cannot be delivered.
        conn = db()
        try:
            conn.execute('DELETE FROM password_reset WHERE id=1')
            conn.commit()
        finally:
            conn.close()
        raise HTTPException(status_code=503, detail=f'Could not send reset email: {exc}')

    return generic


@app.post('/verify-reset-code')
def verify_reset_code(req: VerifyResetCodeRequest):
    username = req.username.strip()
    if not req.code.isdigit():
        raise HTTPException(status_code=400, detail='Reset code must contain 6 digits')

    conn = db()
    try:
        row = conn.execute(
            'SELECT username, code_hash, expires_at, attempts FROM password_reset WHERE id=1'
        ).fetchone()

        if row is None or row[0] != username:
            raise HTTPException(status_code=400, detail='Invalid or expired reset code')

        stored_username, code_hash, expires_at_text, attempts = row
        now = datetime.now(timezone.utc)
        expires_at = datetime.fromisoformat(expires_at_text)

        if now > expires_at:
            conn.execute('DELETE FROM password_reset WHERE id=1')
            conn.commit()
            raise HTTPException(status_code=400, detail='Reset code has expired')

        if attempts >= RESET_MAX_ATTEMPTS:
            conn.execute('DELETE FROM password_reset WHERE id=1')
            conn.commit()
            raise HTTPException(status_code=429, detail='Too many incorrect attempts. Request a new code.')

        if not secrets.compare_digest(_sha256(req.code), code_hash):
            conn.execute('UPDATE password_reset SET attempts = attempts + 1 WHERE id=1')
            conn.commit()
            raise HTTPException(status_code=400, detail='Invalid or expired reset code')

        reset_token = secrets.token_urlsafe(32)
        token_expires = now + timedelta(minutes=RESET_TOKEN_MINUTES)
        conn.execute(
            'UPDATE password_reset SET reset_token_hash=?, reset_token_expires_at=? WHERE id=1',
            (_sha256(reset_token), token_expires.isoformat()),
        )
        conn.commit()
        return {'ok': True, 'reset_token': reset_token}
    finally:
        conn.close()


@app.post('/reset-password')
def reset_password(req: ResetPasswordRequest):
    conn = db()
    try:
        row = conn.execute(
            'SELECT username, reset_token_hash, reset_token_expires_at FROM password_reset WHERE id=1'
        ).fetchone()
        if row is None or not row[1] or not row[2]:
            raise HTTPException(status_code=400, detail='Reset session is invalid or expired')

        username, token_hash, token_expires_text = row
        now = datetime.now(timezone.utc)
        token_expires = datetime.fromisoformat(token_expires_text)

        if now > token_expires:
            conn.execute('DELETE FROM password_reset WHERE id=1')
            conn.commit()
            raise HTTPException(status_code=400, detail='Reset session has expired')

        if not secrets.compare_digest(_sha256(req.reset_token), token_hash):
            raise HTTPException(status_code=400, detail='Invalid reset session')

        new_hash = pwd_context.hash(req.new_password)
        conn.execute('UPDATE captain SET password_hash=? WHERE id=1 AND username=?', (new_hash, username))
        conn.execute('DELETE FROM password_reset WHERE id=1')
        conn.commit()
    finally:
        conn.close()

    return {'ok': True, 'message': 'Password updated successfully'}
