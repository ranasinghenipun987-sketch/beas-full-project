# BEAS test plan and traceability

## Test layers

1. **Unit tests:** date calculations, request schema validation, matching query rules and status transitions.
2. **API tests:** JWT required, role restrictions, ownership, validation errors, duplicate responses and idempotency.
3. **Database tests:** migration from an empty Neon PostgreSQL database, foreign keys, unique constraints, PostGIS distance and RLS enabled.
4. **Web tests:** hospital registration/pending state, role guards, request create/fulfil, admin verification and places management.
5. **Mobile tests:** sign-in, donor bootstrap, donation history, alert response, pause/resume alerts, map places and localization.
6. **Integration test:** the full sequence in `END_TO_END_DEMO.md`.

## Minimum acceptance cases

| ID | Scenario | Expected result |
|---|---|---|
| AUTH-01 | No bearer token calls a protected endpoint | 401 |
| AUTH-02 | Donor calls admin endpoint | 403 |
| AUTH-03 | Hospital with pending verification creates a request | 403 |
| AUTH-04 | Disabled account calls API | 403 |
| DON-01 | Donor reads own profile | Own profile only |
| DON-02 | Donor updates another donor's donation ID | 404; no other donor data changed |
| DON-03 | Future donation date submitted | 422 |
| DON-04 | Pause alerts | Donor excluded from new matches |
| MATCH-01 | Exact group, eligible, active, in-radius donor | Target created |
| MATCH-02 | Wrong blood group | No target |
| MATCH-03 | Donor outside radius | No target |
| MATCH-04 | Donor paused | No target |
| MATCH-05 | Donor eligibility date is null/future | No target |
| MATCH-06 | Duplicate idempotency key for same hospital | Existing request returned; no duplicate request |
| ALERT-01 | Donor not in request targets responds | 404 |
| ALERT-02 | Donor responds twice | Second response 409 |
| ALERT-03 | Donor responds after request closed | 409 |
| HOSP-01 | Hospital lists requests | Own hospital requests only |
| HOSP-02 | Hospital attempts to fulfil another hospital request | 404 |
| ADMIN-01 | Admin approves pending hospital | Status becomes approved and user active |
| ADMIN-02 | Non-admin verifies hospital | 403 |
| PRIV-01 | Hospital request/summary response | No donor phone or exact donor coordinates |
| PUSH-01 | Donor has active FCM token and Firebase configured | Push attempt recorded |
| PUSH-02 | Donor has no token | Target marked `skipped_no_token`; in-app alert remains available |
| REM-01 | Eligibility reminder job runs twice for same date | Unique donor/date row prevents duplicate reminder |

## Evidence to attach to each PR

- Screenshot or short screen recording of the feature.
- API endpoint and sample response (remove tokens and personal data).
- Test command and pass/fail output.
- Short note on assumptions, edge cases and known limitations.

## Privacy test policy

Do not use real donor details in screenshots or seed files. The hospital dashboard receives aggregate counts only. A hospital must never receive donor phone numbers or precise donor coordinates through the API. Test with fictional accounts until supervisor approval and informed consent are in place.


## Donor matching bootstrap

1. Register a new donor using fictional test data.
2. Confirm the donor profile has an estimated `next_eligible_date` of today when there is no donation history.
3. Grant location permission in the Android app and confirm the donor location is stored.
4. Create an emergency request from an approved test hospital using the same blood group and a radius containing the donor.
5. Confirm the donor is targeted. Verify the app clearly states that this estimate is not medical clearance.
6. Repeat with a paused donor, mismatched blood group, missing location and out-of-radius donor; each should not be targeted.

## Admin request overview

1. Sign in as an admin test account.
2. Confirm the overview shows recent requests from all hospitals.
3. Confirm targeted, accepted, declined and on-the-way counts match the database records.
