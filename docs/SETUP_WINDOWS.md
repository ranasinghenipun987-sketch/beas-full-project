# Windows setup

This guide assumes Windows 10/11, VS Code and PowerShell. Configure Neon PostgreSQL and Appwrite Authentication using [NEON_SETUP.md](NEON_SETUP.md).

## Prerequisites

- Python 3.12
- Node.js 22 LTS
- Flutter SDK and Android Studio
- Git
- Appwrite project with Authentication enabled
- Neon PostgreSQL database in `ready` state with PostGIS installed

## 1. Backend

```powershell
cd api
py -3.12 -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
Copy-Item .env.example .env
# Edit .env with Appwrite endpoint/project ID and Neon PostgreSQL TLS DSN
uvicorn app.main:app --reload
```

Check `http://127.0.0.1:8000/health` and `http://127.0.0.1:8000/docs`.

## 2. Angular web

In `web/src/environments/environment.ts`, set Appwrite endpoint, project ID and API URL.

```powershell
cd web
npm install
npm start
```

Open `http://localhost:4200`.

## 3. Flutter Android

```powershell
cd mobile
flutter doctor
flutter pub get
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1 --dart-define=APPWRITE_ENDPOINT=https://YOUR_REGION.cloud.appwrite.io/v1 --dart-define=APPWRITE_PROJECT_ID=YOUR_PROJECT_ID
```

For a physical phone, use the PC's LAN IP instead of `10.0.2.2`.

## Troubleshooting

| Symptom | Check |
|---|---|
| API refuses to start | `APPWRITE_PROJECT_ID`, HTTPS endpoint and `DATABASE_URL` are configured in `api/.env`. |
| `extension postgis is not available` | Run `CREATE EXTENSION IF NOT EXISTS postgis;` in the Neon SQL Editor before migrations. |
| 401 from API | Client created a fresh Appwrite JWT and it is sent as `Authorization: Bearer ...`. |
| 403 profile not registered | Matching UUID exists in PostgreSQL `users` with role/status. |
| UUID invalid | Appwrite account custom ID must be a UUID because BEAS SQL uses UUID foreign keys. |
| Browser CORS error | Add `localhost` as a Web platform in Appwrite and set `CORS_ORIGINS` in API `.env`. |
| Android cannot reach API | Use PC LAN IP on a physical device; use `10.0.2.2` in emulator. |

See [NEON_SETUP.md](NEON_SETUP.md) for database, user-ID and security requirements.
