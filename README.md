# BEAS — Blood Emergency Alert System

**Academic two-month group development project — Online Group 02**

> **Keep assignments separate:** This repository is for the approved two-month BEAS development project. The separate Project Management group assignment must have its own deliverables and submission, unless the lecturer explicitly directs otherwise. Do not treat this README as the Project Management assignment.

> **Safety:** BEAS is an academic prototype, not a clinically validated blood-supply or emergency-dispatch service. Donor-entered blood group and eligibility information is unverified. Qualified professionals make final donation eligibility decisions. Use fictional test data unless the supervisor approves a controlled test.

## Overview and objectives

BEAS connects approved hospitals with potential donors through emergency blood requests, donor alerts and response tracking. Its objectives are to support hospital registration/verification, request creation, donor matching, donor responses, hospital status tracking and administrator statistics.

## Main workflow

1. Hospital registers and receives `pending` status.
2. Administrator reviews and approves the hospital.
3. Approved hospital creates an emergency request.
4. API matches potential donors using the agreed rules.
5. Donors receive in-app alerts; push alerts require Firebase configuration.
6. Donors respond and the hospital sees aggregate response counts.
7. Hospital closes the request as fulfilled or cancelled.
8. Administrator reviews aggregate statistics.

## Technology

| Layer | Technology | Purpose |
|---|---|---|
| Web | Angular, TypeScript, SCSS | Hospital and administrator portal |
| API | Python, FastAPI, Pydantic | Authentication, validation and business rules |
| Database | Neon PostgreSQL, PostGIS | Records and location queries |
| Authentication | Appwrite Authentication | Identity and access tokens |
| Mobile | Flutter / Dart | Donor application |
| Push | Firebase Cloud Messaging | Android push alerts |
| Maps | Google Maps Flutter | Nearby places |

## Repository structure

```text
beas/
├── api/                 # FastAPI backend and tests
├── database/            # PostgreSQL/PostGIS migrations
├── docs/                # Architecture, setup, testing, workflow and viva
├── infra/               # Infrastructure notes
├── mobile/              # Flutter donor application
├── scripts/             # Fictional seed data and helper scripts
├── web/                 # Angular hospital/admin portal
└── .github/             # CI and pull-request templates
```

Generated folders (`node_modules`, `.venv`, `.dart_tool`, `build`, `dist`) are excluded. Install dependencies locally using the setup guide.

## Getting started

1. Read [Neon setup](docs/NEON_SETUP.md) first. This project uses Neon PostgreSQL + PostGIS for data and Appwrite Authentication for sign-in.
2. Create the Neon project on its Free plan and review its usage limits before deployment.
3. Read [Setup on Windows](docs/SETUP_WINDOWS.md), [Architecture](docs/ARCHITECTURE.md) and [Open decisions](docs/OPEN_DECISIONS.md).
4. Start API, web and mobile in separate terminals.
5. Follow [End-to-end demo](docs/END_TO_END_DEMO.md).

Never commit real `.env` files, Appwrite API keys, database passwords, Firebase service-account files or private user data.

## C-Clarke development and viva requirements

Every member must gain practical experience in **frontend, backend, QA/testing and project management**. Technical ownership is a mentoring focus, not a restriction. Rotate Scrum Master and supporting roles every sprint. Maintain Jira tickets, daily stand-up notes and recorded sprint-review evidence. Every member must understand the complete application and practise making a code change.

Read:
- [Updated student workflow PDF](docs/BEAS_Complete_Student_Workflow_Guide.pdf)
- [C-Clarke delivery guidelines](docs/C_CLARKE_DELIVERY_GUIDELINES.md)
- [Cross-functional rotation](docs/CROSS_FUNCTIONAL_ROTATION.md)
- [Jira workflow and templates](docs/JIRA_WORKFLOW.md)
- [Stand-ups and sprint reviews](docs/SPRINT_CEREMONIES.md)
- [Viva preparation](docs/VIVA_PREPARATION.md)
- [Submission checklist](docs/SUBMISSION_CHECKLIST.md)

## Documentation index

- [Neon setup](docs/NEON_SETUP.md) · [Windows setup](docs/SETUP_WINDOWS.md) · [Architecture](docs/ARCHITECTURE.md) · [Student workflow](docs/STUDENT_WORKFLOW.md)
- [Testing](docs/TEST_PLAN.md) · [Demo](docs/END_TO_END_DEMO.md) · [Implementation status](docs/IMPLEMENTATION_STATUS.md)
- [Git rules](docs/branch-rules.md) · [AI/reference log](docs/ailog.md)

## Status

This is a source package configured for Neon PostgreSQL + PostGIS and Appwrite Authentication. The team must still complete local builds, Appwrite Authentication and Neon PostgreSQL integration, Android device testing and end-to-end verification before claiming the system is fully working. See `docs/IMPLEMENTATION_STATUS.md`.
