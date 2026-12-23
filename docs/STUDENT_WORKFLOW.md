# BEAS Student Workflow — Part-by-Part Guide

## C-Clarke requirement

Every student must contribute to frontend, backend, QA/testing and project management. The technical areas below are mentoring strengths, not exclusive ownership. Use `CROSS_FUNCTIONAL_ROTATION.md` for role rotation.

## Start each task
1. Read `README.md`, `ARCHITECTURE.md`, `SETUP_WINDOWS.md` and `C_CLARKE_DELIVERY_GUIDELINES.md`.
2. Join the Jira board and understand the workflow.
3. Attend stand-up and report progress, next task and blockers.
4. Select a ready Jira ticket with testable acceptance criteria.
5. Sync latest `main`, create a ticket-linked branch and implement a small change.
6. Test success and failure cases.
7. Open a PR and review another member's work.
8. Update Jira, documentation and evidence.
9. Practise explaining the change for viva.

## Mentoring focus areas

| Member | Starting strength | Must also gain experience in |
|---|---|---|
| M1 Komul Harana | Database and infrastructure | Frontend, API, QA and Scrum |
| M2 P.D.D. Nethsara | Backend core and authentication | Frontend, QA and planning |
| M3 K. Chathura | Matching and notifications | UI, database tests and reviews |
| M4 J.P.D. Madhusankha | Admin, places and jobs | Forms, integration tests and Jira |
| M5 Mithila Punyajith | Flutter app core | API, web UI and QA |
| M6 D.D.A. Nipun | Maps and FCM | Backend, web UI and sprint planning |
| M7 Sanjula Nawodya | Angular hospital portal | API, mobile testing and QA |
| M8 J.L. Tharusha | Angular admin and QA | Backend, app implementation and Scrum |

Confirm names and membership with the supervisor; the original build plan labels its mapping provisional.

## Technical work packages

### A — Database and infrastructure
Review schema/relationships; apply migrations to Neon PostgreSQL; verify constraints, indexes and RLS; use fictional seed data; test location queries; maintain env templates and CI.

### B — Authentication and donor data
Understand Appwrite Auth/JWT validation; resolve roles from database; implement donor profile and donation history; calculate estimated eligibility dates; test ownership and date edge cases.

### C — Hospital and admin workflows
Register hospital as pending; implement admin verification; restrict requests to approved hospitals; create, track and close requests; manage places and aggregate statistics.

### D — Matching and alerts
Confirm matching rules; match exact blood group and approved eligibility/location conditions; prevent duplicate requests/responses; store in-app alerts; configure FCM only with approved credentials; expose aggregate counts without donor private data.

### E — Mobile donor experience
Configure Flutter Android; implement sign-in/profile, donation history, alert preferences, nearby places, alert inbox and responses; test permissions/offline/notification states.

### F — Web portal
Implement hospital registration/login/pending state, request creation/tracking, admin verification/statistics, responsive UI and loading/empty/error states.

## Every sprint

- Planning: agree goal, select ready Jira tickets and rotate roles.
- Daily: short stand-up; update Jira and blockers.
- Review: demonstrate working increments, record meeting and save link.
- Retrospective: choose improvement actions and owners.

## Pull-request checklist

- [ ] Latest main integrated.
- [ ] Code formatted and understandable.
- [ ] Relevant tests run; success and failure cases covered.
- [ ] No secrets or private data.
- [ ] Docs updated.
- [ ] Jira ticket has evidence.
- [ ] Peer review complete.
- [ ] You can explain the change.

## Final preparation

Use `VIVA_PREPARATION.md`, `TEST_PLAN.md`, `END_TO_END_DEMO.md` and `SUBMISSION_CHECKLIST.md`. Every member must explain and demonstrate the whole BEAS system.
