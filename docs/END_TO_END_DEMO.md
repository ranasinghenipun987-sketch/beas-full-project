# BEAS end-to-end demonstration script

**Expected duration:** 8–12 minutes. Use fictional seed accounts and data only.

## Before starting

- API is running and `/health` returns `ok`.
- Neon PostgreSQL migrations have been applied.
- Seed Auth users and matching database rows exist.
- One verified hospital, one pending hospital and at least one eligible donor with an FCM token are available.
- The donor has the exact blood group, a location inside the hospital's requested radius, alerts enabled and `next_eligible_date <= CURRENT_DATE`.

## Demonstration

### 1. Administrator approves a hospital

1. Open the Angular portal.
2. Sign in using the administrator test account.
3. Select **Hospitals**.
4. Find the pending hospital and click **Approve**.
5. Confirm that its status becomes `approved`.

**Evidence:** screenshot of the hospital row showing approved status; API response from `PATCH /admin/hospitals/{hospital_id}/verification`.

### 2. Hospital creates an emergency request

1. Sign out and sign in as the approved hospital user.
2. Open **Emergency requests**.
3. Select a blood group represented by a matching seeded donor.
4. Enter units, urgency and radius.
5. Click **Send request**.
6. Confirm that the request appears and a matched donor count is returned.

**Evidence:** request card; API response from `POST /hospital/requests`.

### 3. Donor receives and responds

1. Open the Android donor app.
2. Sign in as the matching donor.
3. Open **Alerts**.
4. Select the new request and choose **Accept**.
5. Confirm that the response is recorded.

**Evidence:** donor alert screen; API response from `PUT /requests/{request_id}/response`.

### 4. Hospital sees counts and fulfils the request

1. Return to the hospital portal.
2. Refresh the request list.
3. Confirm that accepted count is now one (or the number of test responses).
4. Click **Mark fulfilled**.
5. Confirm status becomes `fulfilled`.

**Evidence:** request card with response count and fulfilled status.

### 5. Administrator reviews statistics

1. Sign in as admin.
2. Open Overview.
3. Confirm that total requests, open requests, responses and pending hospital totals reflect the workflow.

**Evidence:** admin overview and response from `GET /admin/statistics`.

## If no donors match

Do not change the matching code to make the demo pass. Inspect the donor's `blood_group`, `alerts_paused`, `next_eligible_date`, `location`, user `status`, the hospital place coordinates and the request radius. Matching is exact group and geospatial radius by design.

## Presenter disclaimer

“This is an academic prototype. Donor profile data and estimated eligibility dates are self-reported and not clinically verified. The platform does not connect to NBTS or hospital blood-stock systems. Qualified staff make all final eligibility and clinical decisions.”
