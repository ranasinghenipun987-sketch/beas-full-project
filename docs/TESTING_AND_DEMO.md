# BEAS — Testing & End-to-End Demo Guide

## 1. Demo Test Accounts

| Role | URL | Username (Email) | Password |
|---|---|---|---|
| **Admin** | `http://localhost:4200` | `admin@beas.test` | `Admin@1234` |
| **Hospital** | `http://localhost:4200` | `wch123@gmail.com` | `Hospital@1234` |
| **Donor** | `http://localhost:5000` | `donor_test8@beas.test` | `Donor@1234` |

*(You can also register a brand-new hospital and approve it via Admin, or register a new donor directly in the mobile app.)*

---

## 2. End-to-End Demonstration Flow

### Step A — Donor App (`http://localhost:5000`)
1. Sign in with `donor_test8@beas.test` / `Donor@1234` (or click **Create an account** to test the **"Have you donated blood before?"** onboarding flow).
2. On the **Home** tab, verify the Eligibility Hero Card, Quick Actions, and Donation Statistics.
3. Open **Nearby** to view the interactive OpenStreetMap (`flutter_map`) with your location pin and nearby hospitals/blood banks/camps sorted by PostGIS distance.
4. Log a test donation and confirm the eligibility countdown recalculates (+4 months).

### Step B — Hospital Portal (`http://localhost:4200`)
1. Sign in with `wch123@gmail.com` / `Hospital@1234` (or register a new hospital and approve it in Step C first).
2. Go to **Emergency requests** and create a new request matching an active eligible donor's blood group and search radius (e.g., `25 km`).
3. Refresh the Donor App **Alerts** tab — confirm the urgent request appears.
4. Click **Accept** (and optionally update to **On the way**) in the Donor App, then refresh the Hospital Dashboard to verify the live aggregate response count updates.
5. Mark the request as **Fulfilled** in the Hospital Dashboard and verify it moves to **Resolved requests** in the Donor App.

### Step C — Admin Dashboard (`http://localhost:4200`)
1. Sign out and sign in as `admin@beas.test` / `Admin@1234`.
2. Review **Overview** KPI cards and the **Donors by blood group** distribution bars.
3. Open **Hospitals** to approve or reject pending hospital registrations.
4. Open **Places** to add or view active hospitals, blood banks, and donation camps.

---

## 3. Running Automated Backend Tests

```powershell
cd backend
.\venv\Scripts\python.exe -m pytest -v
```

---

## 4. Known Limitations & Out of Scope

- **Academic Prototype Only:** Not integrated with the official National Blood Transfusion Service (NBTS) or real hospital EMR systems.
- **No Clinical Screening:** Eligibility dates are 4-month estimates; medical fitness is always verified on-site.
- **Push Notifications (FCM):** In-app alerts work immediately across Web and Android; live background push notifications require configuring a Firebase project (`google-services.json` + Firebase Admin service account).
- **Out of Scope:** Blood stock/inventory tracking, donor payments/rewards, ambulance dispatch, and iOS/Play Store publishing.