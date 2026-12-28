# BEAS — Blood Emergency Alert System

**Academic Group Software Engineering Project — Online Group 02**  
C-Clarke International Institute of Digital Sciences · Advanced AI & Software Engineering  
**Supervisor:** Mr. Dinal Sanjula

> **Medical & Safety Disclaimer:** BEAS is an academic software engineering prototype, not a clinically validated blood-supply or emergency-dispatch system. Blood group and donation eligibility dates are self-reported estimates only; qualified donation-site medical staff always make the final eligibility decision. All test accounts below use fictional data for academic demonstration.

---

## Overview

The **Blood Emergency Alert System (BEAS)** connects verified hospitals with nearby voluntary blood donors during urgent blood shortages. It consists of three integrated applications backed by a shared PostgreSQL + PostGIS database:

- **Donor Mobile App (Flutter):** Onboarding with prior-donation eligibility check, configurable 4-month eligibility countdown, donation history CRUD, nearby blood banks/hospitals/camps on an interactive OpenStreetMap, emergency alert responses (`Accept`, `On the way`, `Decline`), alert pause/resume, and English / Sinhala localization.
- **Hospital Portal (Angular):** Hospital registration (pending admin approval), emergency blood request creation (blood group, units, urgency, search radius), live aggregate donor response tracking, and request status management (`Open`, `Fulfilled`, `Closed`).
- **Admin Dashboard (Angular):** Hospital verification (`Approve` / `Reject`), blood bank & camp location management, and system-wide analytics (donor distribution by blood group, request volume, and response rate).

---

## Technology Stack

| Layer | Technology | Purpose |
|---|---|---|
| **Backend API** | Python 3, FastAPI, Pydantic, `psycopg2-binary` | REST API (`/api/v1`), JWT verification, business rules, scheduled reminders |
| **Database** | Neon PostgreSQL + PostGIS | Relational storage & geospatial radius matching (`ST_DWithin`) |
| **Authentication** | Appwrite Authentication | User identity management and short-lived JWT issuance |
| **Web Dashboard** | Angular, TypeScript, SCSS | Hospital & Administrator web portals |
| **Mobile App** | Flutter / Dart, `flutter_map` (OpenStreetMap), `geolocator` | Voluntary donor application (Android & Web) |
| **Push Alerts** | Firebase Cloud Messaging (FCM) | Mobile push notification integration |

---

## Repository Structure

```text
beas-full-project/
├── backend/                  # FastAPI REST API, business rules, tests
│   ├── app/                  # Routes, schemas, auth, DB, notifications, jobs
│   ├── tests/                # Pytest unit and API tests
│   └── requirements.txt
├── frontend/
│   ├── dashboard/            # Angular Hospital & Admin Web Dashboard
│   └── mobile/               # Flutter Donor Mobile App (Android & Web)
├── database/
│   └── migrations/           # PostgreSQL + PostGIS SQL migrations
├── docs/                     # Project documentation
│   ├── SETUP_GUIDE.md        # Environment setup & local run instructions
│   ├── ARCHITECTURE.md       # System architecture, rules & API reference
│   └── TESTING_AND_DEMO.md   # End-to-end demo script & test verification
├── scripts/                  # Seed SQL & Appwrite reference notes
├── .gitignore
└── README.md
```

---

## Quick Start (Local Development)

Open **3 separate terminals** from the repository root (`beas-full-project`):

### 1. Backend API (`http://localhost:8000`)
```powershell
cd backend
.\venv\Scripts\python.exe -m uvicorn app.main:app --reload --port 8000
```
API docs (Swagger UI): `http://localhost:8000/docs`

### 2. Hospital & Admin Dashboard (`http://localhost:4200`)
```powershell
cd frontend\dashboard
npm start
```

### 3. Donor Mobile App (`http://localhost:5000`)
```powershell
cd frontend\mobile
flutter run -d chrome --web-port 5000
```

For full first-time environment setup (Neon DB, Appwrite, `.env`, dependencies), see **[docs/SETUP_GUIDE.md](docs/SETUP_GUIDE.md)**.

---

## Demo & Test Login Accounts

Use these fictional test accounts to evaluate all three roles in the development environment:

| Role | Portal URL | Username (Email) | Password | Notes |
|---|---|---|---|---|
| **Administrator** | `http://localhost:4200` | `admin@beas.test` | `Admin@1234` | Approve/reject hospitals, manage places, view analytics |
| **Hospital** | `http://localhost:4200` | `wch123@gmail.com` | `Hospital@1234` | Or register a new hospital and approve it using the Admin login |
| **Donor** | `http://localhost:5000` | `donor_test8@beas.test` | `Donor@1234` | Or create a new donor profile directly in the app |

---

## Documentation

- **[Setup Guide](docs/SETUP_GUIDE.md)** — Prerequisites, database migrations, `.env` configuration, and Windows run notes.
- **[System Architecture & API](docs/ARCHITECTURE.md)** — Architecture overview, PostGIS matching, eligibility rules, and REST endpoints.
- **[Testing & Demo Guide](docs/TESTING_AND_DEMO.md)** — End-to-end demo walkthrough, pytest instructions, and known limitations.