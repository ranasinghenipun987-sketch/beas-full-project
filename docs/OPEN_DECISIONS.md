# Decisions to confirm with the supervisor

The original project build-plan PDF explicitly lists unresolved decisions. Do not silently invent a policy for these items; get agreement and update the implementation/documentation.

1. **Meaning of `on_the_way`:** should a donor first accept and then separately mark `on_the_way`, or should the UI call the response `Accepted / planning to attend`? Current academic implementation allows one response value of `accepted`, `declined` or `on_the_way`.
2. **Hospital staff accounts:** the current schema supports one staff login per hospital (`hospitals.user_id`). Confirm this is sufficient for the first release.
3. **Blood group compatibility:** current matching uses exact blood group only. Confirm this rule; no compatible-group substitution is implemented.
4. **Sprint and submission dates:** the original four-day build plan says 19–22 December 2026, while it notes that the Gantt chart and proposal dates conflict. Confirm the official sprint and final report/slides deadlines.
5. **First-time donor eligibility:** the current matching query requires a non-null `next_eligible_date` on or before today. A donor with no donation history has no established date and is therefore not targeted. Decide whether the proposal expects a separate staff approval/eligibility confirmation workflow or a different onboarding rule. Do not set an eligibility date automatically without supervisor/clinical approval.
6. **Hospital registration evidence:** confirm which documents/fields an admin must review before approving a hospital. The academic schema currently stores name, address, contact person and phone only.
7. **Push-notification fallback:** confirm how the demo should behave when Firebase is unavailable. Current design keeps an in-app alert target and records a failed/skipped push attempt.

## Current implementation assumptions

- One Appwrite Auth identity (UUID custom user ID) maps to one application role in PostgreSQL `users`.
- Hospitals remain pending until admin approval.
- A hospital can see only its own requests and aggregate counts.
- Donor phone numbers and exact donor coordinates are never returned to hospital endpoints.
- Places are public to authenticated BEAS users; donor locations remain private.
- Donor location is requested by the Android app and saved only after Android permission is granted.
- Eligibility is an estimate; medical eligibility is confirmed by qualified donation-site staff.
