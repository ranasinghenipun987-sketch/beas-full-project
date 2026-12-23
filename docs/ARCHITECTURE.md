# BEAS architecture (Neon PostgreSQL + Appwrite Auth)

```mermaid
flowchart TD
  Donor[Flutter donor app] -->|Appwrite session + JWT| API[FastAPI REST API]
  Hospital[Angular hospital portal] -->|Appwrite session + JWT| API
  Admin[Angular admin portal] -->|Appwrite session + JWT| API
  API -->|verify client JWT| Auth[Appwrite Authentication]
  API -->|TLS PostgreSQL driver| DB[(Neon PostgreSQL + PostGIS)]
  API --> FCM[Firebase Cloud Messaging]
```

- Appwrite Authentication owns email/password identities and sessions.
- Client apps create short-lived Appwrite JWTs and send them to FastAPI. FastAPI verifies each JWT through Appwrite's Account API.
- The BEAS `users` table remains the source of application roles and account status. Client-supplied roles are never trusted.
- Neon PostgreSQL is selected to preserve the existing SQL schema, relational constraints, transactions and PostGIS distance queries. This is **not** Appwrite TablesDB.
- FastAPI enforces role, ownership and data-minimisation checks before every sensitive query.
- Firebase Cloud Messaging remains the push notification provider; Appwrite Auth does not replace FCM.

## Important cost / product distinction

Neon provides standard PostgreSQL connections and supports PostGIS. Appwrite remains the identity provider only; Appwrite TablesDB is not used by this application.

## Core entities

`users`, `donor_profiles`, `donations`, `hospitals`, `places`, `emergency_requests`, `request_targets`, `alert_responses`, `device_tokens`, `eligibility_reminders`, `notification_attempts`, `audit_events`.
