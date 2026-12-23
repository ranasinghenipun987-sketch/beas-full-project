# Deployment notes

BEAS uses Appwrite Authentication and Neon PostgreSQL (native PostgreSQL with PostGIS). It does not use Appwrite TablesDB. The managed PostgreSQL product is paid; confirm the team's plan and cost before provisioning.

## Deployment order

1. Create/confirm the Appwrite project, enable email/password Auth and add Web/Android platforms.
2. Provision Neon PostgreSQL, install PostGIS and apply the SQL migrations.
3. Configure API secrets in the hosting provider's secret manager: Appwrite endpoint/project ID, PostgreSQL TLS DSN, Firebase service-account secret/path and CORS origins.
4. Deploy the FastAPI container from `api/Dockerfile`.
5. Verify `/health`, `/docs` (restrict or disable public docs in production) and database connectivity.
6. Deploy the Angular portal from `web/Dockerfile`; set public Appwrite endpoint/project ID and API URL in the build environment.
7. Build the Flutter Android release with production `--dart-define` values and the correct Maps/Firebase Android configuration.
8. Run the end-to-end demo and privacy test plan before the release tag.

## Operational notes

- Use HTTPS for web and API.
- Store the PostgreSQL DSN/password only in the API secret manager, never in Docker images or Git.
- Never put Appwrite API keys in Angular or Flutter.
- FastAPI verifies Appwrite JWTs with Appwrite Account API and loads roles from the BEAS PostgreSQL `users` table.
- The API uses a privileged SQL connection, so backend role/ownership checks are mandatory; do not rely on RLS alone.
- The daily reminder scheduler runs inside the API process. With multiple replicas, move it to a single worker or otherwise prevent duplicate jobs.
- Configure database backups and test restore before migrations.
- Restrict CORS to the deployed portal origin and disable/protect public Swagger docs in production.
- This academic prototype is not approved for clinical use or live hospital systems.
