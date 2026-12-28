# BEAS — System Architecture & API Reference

## 1. High-Level Architecture

```text
[Flutter Donor App]        [Angular Hospital/Admin Portal]
        │                                │
        │  Appwrite Auth (JWT)           │  Appwrite Auth (JWT)
        ▼                                ▼
   ┌──────────────────────────────────────────┐
   │        FastAPI Backend (/api/v1)         │
   │  • JWT Verification & Role Guards        │
   │  • Eligibility & Donation Rules          │
   │  • PostGIS Geospatial Donor Matching     │
   │  • FCM Push & Daily Reminder Scheduler   │
   └────────────────────┬─────────────────────┘
                        │ psycopg2-binary (SSL)
                        ▼
   ┌──────────────────────────────────────────┐
   │       Neon PostgreSQL + PostGIS          │
   │  users · donor_profiles · donations      │
   │  hospitals · places · emergency_requests │
   │  request_targets · alert_responses       │
   └──────────────────────────────────────────┘
```

---

## 2. Authentication & Role-Based Access Control (RBAC)

- **Identity Provider:** Appwrite Authentication issues short-lived JWTs (cached client-side for 10 minutes to stay within rate limits).
- **Backend Verification:** FastAPI validates every `Authorization: Bearer <jwt>` token against Appwrite and resolves the user's role (`donor`, `hospital`, or `admin`) from the PostgreSQL `users` table.
- **Role Isolation:**
  - `donor` — Can only read/update their own profile, donation records, and matched alerts.
  - `hospital` — Must be verified (`verification_status = 'approved'`) by an admin before creating emergency requests. Can only see aggregate donor response counts (individual donor identities remain private).
  - `admin` — Can approve/reject hospitals, manage blood banks/camps, and view aggregate system statistics.

---

## 3. Core Business Rules

### 3.1 Onboarding & Eligibility Calculation
- Default minimum donation interval: **4 calendar months** (`ELIGIBILITY_MONTHS=4`).
- During donor registration (`POST /api/v1/donor/bootstrap`):
  - **First-time donor (`has_donated_before = false`):** `next_eligible_date` is set to today (`CURRENT_DATE`), with a clear disclaimer that donation-site medical staff confirm final medical eligibility.
  - **Returning donor (`has_donated_before = true`):** `last_donation_date` is required (cannot be in the future). The API records the prior donation in `donations` and computes `next_eligible_date = last_donation_date + 4 months`.
- Logging, editing, or deleting a donation recalculates `next_eligible_date` from the donor's latest `donation_date`.

### 3.2 Geospatial Emergency Alert Matching
When an approved hospital creates an emergency request (`POST /api/v1/hospital/requests`), the backend matches donors using PostGIS `ST_DWithin` where:
1. `users.status = 'active'` and `users.role = 'donor'`
2. `donor_profiles.blood_group = request.blood_group`
3. `donor_profiles.alerts_paused = FALSE`
4. `donor_profiles.next_eligible_date <= CURRENT_DATE`
5. `ST_DWithin(donor_profiles.location, hospital_place.location, radius_km * 1000)`

Matched donors are inserted into `request_targets` and can respond with `accepted`, `on_the_way`, or `declined` (updating their response is supported via `ON CONFLICT DO UPDATE`).

---

## 4. Key REST API Endpoints (`/api/v1`)

| Group | Method & Path | Description |
|---|---|---|
| **Identity** | `GET /me`, `PATCH /me` | Get or update current user profile |
| **Donor** | `POST /donor/bootstrap` | Create donor profile + onboarding eligibility |
| **Donor** | `GET /donor/profile`, `PATCH /donor/profile` | View/update blood group, GPS location, alert pause state |
| **Donor** | `GET /donor/eligibility` | Get estimated next eligible date & status |
| **Donations** | `GET / POST /donations`, `PATCH / DELETE /donations/{id}` | Full donation history CRUD |
| **Places** | `GET /places?lat=&lng=&radius_km=` | PostGIS nearby hospitals, blood banks, and camps |
| **Alerts** | `GET /donor/alerts`, `PUT /requests/{id}/response` | View matched emergency alerts and respond |
| **Hospital** | `POST /hospital/bootstrap` | Register a new hospital (`pending` approval) |
| **Hospital** | `GET / POST /hospital/requests`, `PATCH /hospital/requests/{id}` | Create, list, and fulfill/close emergency requests |
| **Admin** | `GET /admin/hospitals`, `PATCH /admin/hospitals/{id}/verification` | Review and approve/reject hospital accounts |
| **Admin** | `GET / POST /admin/places` | Manage blood banks, hospitals, and donation camps |
| **Admin** | `GET /admin/statistics` | Aggregate metrics & donor distribution by blood group |