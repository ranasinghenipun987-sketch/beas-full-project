# BEAS — Local Setup Guide

This guide explains how to configure and run the BEAS backend, web dashboard, and mobile app on a local machine (tested on Windows 11).

---

## 1. Prerequisites

- **Python 3.11+** (on Windows, invoked via `py`)
- **Node.js 20+** and **npm**
- **Flutter SDK 3.24+** (with Chrome enabled for quick web testing, or Android Studio for APK builds)
- **Neon PostgreSQL** database with the **PostGIS** extension enabled
- **Appwrite** project with Email/Password authentication enabled

---

## 2. Database Setup (Neon PostgreSQL + PostGIS)

1. Create a database in [Neon Console](https://console.neon.tech) and enable PostGIS:
   ```sql
   CREATE EXTENSION IF NOT EXISTS postgis;
   ```
2. Run the SQL migration files inside `database/migrations/` in order:
   - `001_init.sql`
   - `002_enable_rls.sql`
   - `003_donor_matching_bootstrap.sql`
3. *(Optional)* Run `scripts/seed.sql` to populate sample hospitals and blood bank locations.

---

## 3. Backend Setup (`backend/`)

1. Create a virtual environment and install dependencies:
   ```powershell
   cd backend
   py -m venv venv
   .\venv\Scripts\python.exe -m pip install -r requirements.txt
   ```
   > **Windows Smart App Control Note:** Always run Python tools via `.\venv\Scripts\python.exe -m <module>` (for example `-m pip`, `-m uvicorn`, `-m pytest`) and use `psycopg2-binary` to avoid unsigned executable or DLL blocks.

2. Copy `backend/.env.example` to `backend/.env` and fill in your values:
   ```env
   DATABASE_URL=postgresql://<user>:<password>@<neon-host>/<db>?sslmode=require
   APPWRITE_ENDPOINT=[https://cloud.appwrite.io/v1](https://cloud.appwrite.io/v1)
   APPWRITE_PROJECT_ID=<your-appwrite-project-id>
   CORS_ORIGINS=http://localhost:4200,http://localhost:5000
   ELIGIBILITY_MONTHS=4
   ```
   > Never commit `.env`, API keys, or service-account JSON files to Git.

3. Start the FastAPI server:
   ```powershell
   .\venv\Scripts\python.exe -m uvicorn app.main:app --reload --port 8000
   ```
   Verify health at `http://localhost:8000/health` and Swagger docs at `http://localhost:8000/docs`.

---

## 4. Web Dashboard Setup (`frontend/dashboard/`)

1. Update `frontend/dashboard/src/environments/environment.ts` with your `apiUrl` (`http://localhost:8000/api/v1`) and `appwriteProjectId`.
2. Install packages and start Angular:
   ```powershell
   cd frontend\dashboard
   npm install
   npm start
   ```
3. Open `http://localhost:4200` in your browser.

---

## 5. Mobile App Setup (`frontend/mobile/`)

1. Update `frontend/mobile/lib/core/config.dart` with your `appwriteProjectId` (API URL auto-switches between `http://localhost:8000/api/v1` on Web and `http://10.0.2.2:8000/api/v1` on Android Emulator).
2. Install Flutter packages:
   ```powershell
   cd frontend\mobile
   flutter pub get
   ```
3. Run on Chrome Web (recommended for fast local testing):
   ```powershell
   flutter run -d chrome --web-port 5000
   ```
   *(Or run `flutter run` with an Android emulator/device connected.)*