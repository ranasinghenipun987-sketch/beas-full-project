# C-Clarke Group Project — Development and Viva Requirements

This document converts the C-Clarke notice shared by the team into actions for BEAS.

## 1. Keep the two assignments separate

| Work | Purpose | Submission |
|---|---|---|
| Approved two-month group development project | Build, test and demonstrate BEAS against its approved proposal | Submit the BEAS project separately by the deadline confirmed by the lecturer |
| Project Management group assignment | Complete the separate assignment against its own brief | Keep its artefacts and submission separate |

Do not merge the Project Management assignment into BEAS or assume this README fulfils it. If the lecturer requires a connection, document it explicitly while retaining separate deliverables.

## 2. Every member works across all areas

Every student must actively contribute to frontend development, backend development, QA/testing, project management, documentation, integration and demonstration. A member's strongest skill can be used to mentor others, but must not prevent other members from attempting that work. Use pair programming, code reviews and small cross-layer Jira tickets.

## 3. Rotate roles each sprint

Rotate Scrum Master, facilitator, QA coordinator, integration/release coordinator and documentation/evidence coordinator. Do not keep the same Scrum Master for every sprint. See `CROSS_FUNCTIONAL_ROTATION.md` for a suggested eight-person rota; confirm the actual sprint count and membership with the supervisor.

## 4. Industry practices

- Use Git branches and pull requests; do not commit directly to `main`.
- Write clear, professional commit messages.
- Keep Jira ticket status, assignee, acceptance criteria, comments and evidence current.
- Review another member's code and respond constructively to review comments.
- Keep changes small, runnable and testable.
- Never commit passwords, API secrets, private keys or real donor information.

## 5. Meetings and evidence

### Daily stand-up
Each member reports: (1) what they completed, (2) what they plan next, and (3) blockers or help needed. Record decisions and blockers. Keep detailed debugging for a follow-up meeting.

### Sprint review
At sprint end, demonstrate working increments, show Jira tickets and acceptance criteria, run or show test evidence, record the meeting, save its link, and capture feedback/action items as Jira tickets. Record date, attendees, demo items, feedback and actions. Do not include secrets or private donor information in recordings.

### Retrospective
Discuss what went well, what did not and what to improve. Choose one or two measurable actions, assign an owner and due date, then review them next sprint.

## 6. README and documentation

Maintain a README with project overview, objectives, features, technologies, setup/installation, environment configuration without secrets, run instructions, test instructions and known limitations. Keep architecture, test plan, meeting records, viva notes and implementation status under `docs/`.

## 7. Group viva

Every member must explain the whole system, trace a user action from frontend through API to database, explain technologies and concepts, describe authentication/authorization and privacy, demonstrate tests, interpret failures and make a small requested code change. Use `VIVA_PREPARATION.md`.

## 8. Evidence and academic integrity

Each member must identify their Jira tickets, commits, pull requests, reviews, tests and meeting contributions. Record AI tools and external references in `ailog.md`, including what was generated and what the team verified. Never claim tests or features that were not performed.
