# BEAS web portal

Angular 19 + TypeScript portal for hospital and administrator workflows.

## Local development

1. Edit `src/environments/environment.ts` with the public Appwrite endpoint and project ID and FastAPI URL.
2. Run `npm ci`.
3. Run `npm start` and open `http://localhost:4200`.

## Routes

- `/login` — hospital registration and shared sign-in.
- `/hospital` — approved hospital dashboard, emergency requests and response tracking.
- `/admin` — hospital verification, places management and statistics.

The route guard calls the API `/me` endpoint. The API database role is authoritative; browser storage and user-selected roles are not used for authorization. Admin accounts must be created through the project administrator's process; there is no public admin signup.
