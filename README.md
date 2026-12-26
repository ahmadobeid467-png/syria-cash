# SYRIA CASH

Syrian e-wallet: Android app + FastAPI backend + admin panel.

## Components

- `mobile/` — Flutter app (Android 8+)
- `backend/` — FastAPI + PostgreSQL
- `admin/` — web admin panel (static HTML)
- `brand/` — logo
- `.github/workflows/build-apk.yml` — auto APK build

## Run backend

    cp backend/.env.example backend/.env
    # set JWT_SECRET: python3 -c "import secrets; print(secrets.token_hex(32))"
    docker compose up -d --build

API at http://localhost:8000. Docs at http://localhost:8000/docs.

### Promote user to admin

    docker compose exec db psql -U syriacash -d syriacash \
      -c "UPDATE users SET role='admin', status='active' WHERE phone='+9639XXXXXXXX';"

## Run admin panel

    python3 -m http.server 5500 --directory admin
    # open http://localhost:5500

Enter API URL (http://localhost:8000) + admin credentials.

## Build APK

Push to main triggers `.github/workflows/build-apk.yml`.
Open repo Actions tab -> latest run -> Artifacts -> syria-cash-apk.

Set API URL via repo Settings -> Secrets and variables -> Actions -> Variables:
- API_BASE_URL = http://<LAN-IP>:8000 (or HTTPS domain)

Default without variable: http://10.0.2.2:8000 (Android emulator).

## Flow

1. Register (phone + name + password)
2. OTP (shown in response for dev until SMS provider hooked)
3. Set PIN
4. Login
5. Home -> Transfer -> Notifications -> Profile -> Support

## Security notes

- Passwords and PIN bcrypt-hashed, never stored plain.
- Transfers are atomic (SELECT FOR UPDATE + double ledger).
- idempotency_key prevents duplicate transfers.
- audit_logs records every admin/money action.
- JWT with refresh token + rotation.

## Demo mode

OTP and PIN demo codes are returned in API response (dev only).
Remove otp_demo / pin_demo from routers/auth.py once SMS provider is wired.
