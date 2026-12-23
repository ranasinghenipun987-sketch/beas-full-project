# Neon + Appwrite Authentication setup for BEAS

## Architecture decision

BEAS uses **Neon Free PostgreSQL + PostGIS** for relational data and location matching, and **Appwrite Authentication** for user sign-in/JWT identity. Neon is a standard PostgreSQL service: the existing psycopg driver, SQL migrations, foreign keys, transactions and PostGIS queries are retained. This project does not use Appwrite Managed PostgreSQL or Appwrite TablesDB.

Neon's current Free plan includes 1 GB PostgreSQL storage per project, 100 CU-hours per project per month and 5 GB monthly public network transfer. Compute scales to zero after five minutes of inactivity; the first request after idle may take longer. Check the current limits before deployment. See [Neon plans](https://neon.com/docs/introduction/plans).

Neon supports PostGIS as a PostgreSQL extension. Enable it in the Neon SQL Editor before running migrations. See [Neon extension support](https://neon.com/docs/extensions/postgis) and the official [Neon documentation](https://neon.com/docs).

## 1. Create / check the Appwrite project

1. Open https://cloud.appwrite.io/console and open the team's existing project.
2. In Project Settings, copy the API endpoint and Project ID.
3. Add a Web platform with hostname `localhost` for Angular development. Add the production hostname later.
4. Enable email/password authentication in Auth settings.
5. Do not create a server API key for the browser or mobile app.

## 2. Create the Neon PostgreSQL project

1. Open [Neon Console](https://console.neon.tech/) and create a project named `beas`.
2. Choose a region reasonably close to your API hosting region. Region cannot be changed after creation.
3. Select the Free plan.
4. Open the SQL Editor and run `CREATE EXTENSION IF NOT EXISTS postgis;` and `CREATE EXTENSION IF NOT EXISTS pgcrypto;`.
5. Run `SELECT PostGIS_Version();` to confirm PostGIS is enabled.
6. Open **Connect** and copy the connection strings. Keep the direct (unpooled) URL for migrations and the pooled URL for application runtime if using the Neon pooler.

## 3. Configure FastAPI

Copy `api/.env.example` to `api/.env` and set:

- `APPWRITE_ENDPOINT` — Appwrite API endpoint ending in `/v1`.
- `APPWRITE_PROJECT_ID` — Appwrite project ID.
- `DATABASE_URL` — Neon pooled PostgreSQL TLS connection string for the API runtime.
- `MIGRATIONS_DATABASE_URL` — Neon direct (unpooled) PostgreSQL TLS connection string for schema migrations.

Keep `api/.env` private. Do not commit it. No Appwrite API key is needed by this BEAS API authentication flow: the backend verifies client JWTs through Appwrite's Account API. Both Neon connection strings and the PostgreSQL password are server-side only.

## 4. Run the database migrations

From the repository root, connect to the Neon PostgreSQL database using the direct (unpooled) connection string in the SQL Editor or `psql`, then run in order:

1. `database/migrations/001_init.sql`
2. `database/migrations/002_enable_rls.sql`
3. `database/migrations/003_donor_matching_bootstrap.sql`
4. `scripts/seed.sql` only if the supervisor approves the fictional demo data.

You can paste each file into the Neon SQL Editor in the listed order, or run from PowerShell after setting `MIGRATIONS_DATABASE_URL`:

```powershell
psql "$env:MIGRATIONS_DATABASE_URL" -v ON_ERROR_STOP=1 -f database/migrations/001_init.sql
psql "$env:MIGRATIONS_DATABASE_URL" -v ON_ERROR_STOP=1 -f database/migrations/002_enable_rls.sql
psql "$env:MIGRATIONS_DATABASE_URL" -v ON_ERROR_STOP=1 -f database/migrations/003_donor_matching_bootstrap.sql
```

The migrations use PostGIS geography and spatial indexes for donor matching. Migration 003 fills the estimated matching date for donors with no recorded donation history; this is not medical clearance. Verify `SELECT PostGIS_Version();` works before starting the API.

## 5. Create Appwrite users with matching UUIDs

The BEAS SQL schema stores Appwrite user IDs in UUID columns. Therefore, each Appwrite Authentication user must be created with a UUID as its custom user ID, and that exact UUID must be stored in `public.users.id`. The Angular hospital registration and Flutter donor registration code generate UUID IDs. For admin and pre-seeded demo accounts, create the Appwrite user with the same UUID used in the SQL seed data, then use the same email. Never invent a different ID for the matching profile.

Roles are not trusted from client input or Appwrite user labels. FastAPI reads `role` and `status` from the BEAS PostgreSQL `users` table. Admin accounts must be provisioned by the project administrator.

## 6. Configure Angular

Edit `web/src/environments/environment.ts` with the public Appwrite endpoint, project ID and FastAPI URL. These are public client settings; never add an API key. Then run `npm install` and `npm start` in `web/`.

## 7. Configure Flutter

Run Flutter with build-time public settings:

```powershell
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1 --dart-define=APPWRITE_ENDPOINT=https://YOUR_REGION.cloud.appwrite.io/v1 --dart-define=APPWRITE_PROJECT_ID=YOUR_PROJECT_ID
```

For a physical Android phone, replace `10.0.2.2` with your development computer's LAN IP address. Add the correct Android package ID as an Appwrite platform.

## 8. Authentication flow

Angular/Flutter → Appwrite email/password session → client creates Appwrite JWT → client sends `Authorization: Bearer <JWT>` to FastAPI → FastAPI verifies JWT with Appwrite Account API → FastAPI loads the BEAS role/profile from PostgreSQL. Appwrite JWTs last 15 minutes; clients generate a fresh JWT for API calls.

## 9. Security checks

- Keep the PostgreSQL DSN and password only in `api/.env` / deployment secrets.
- Do not place Appwrite API keys in Angular or Flutter.
- Keep donor coordinates and personal details out of public permissions and logs.
- Backend role and ownership checks remain mandatory. Database RLS alone is not the authorization layer for this API because the server uses a privileged PostgreSQL connection.
- Use fictional data for the academic demonstration.

