# Jira Workflow and Ticket Templates

## Workflow

`Backlog → Selected for Sprint → In Progress → Code Review → Testing → Done`

Use `Blocked` when work cannot continue. Comment with the blocker, who can help and the next action. Do not mark a ticket Done until acceptance criteria and evidence are complete.

## Ticket types

- **Epic:** large capability, e.g. Hospital Request Management.
- **Story:** user-visible value.
- **Task:** technical work.
- **Bug:** reproducible defect.
- **Sub-task:** small piece of a story/task.
- **Spike:** time-boxed research ending in a decision or technical note.

## Required ticket information

Title/type, reason or user story, assignee, reviewer, priority, sprint, testable acceptance criteria, dependencies/risks, test approach and evidence link.

## User story template

```text
Title: [Area] Short outcome
As a [role], I want [capability], so that [benefit].

Acceptance criteria:
- Given [state], when [action], then [observable result].
- Invalid or unauthorized actions return a safe error.
- Loading/empty/error states are handled where relevant.
- Automated or manual test evidence is attached.

Implementation notes:
Files/API/schema affected; dependencies; design notes.

Testing:
Commands, test data and expected result.
```

## Bug template

```text
Environment/app version:
Preconditions:
Steps to reproduce:
Expected result:
Actual result:
Screenshot/log (remove secrets and personal data):
Severity:
Regression test to add:
```

## Definition of Ready

Outcome is clear; acceptance criteria are testable; dependencies are identified; the team can estimate it; it is small enough for a sprint or split into smaller tickets.

## Definition of Done

Code is committed on a feature branch; peer review is complete; relevant tests pass; feature is demonstrated locally; documentation is updated; no secrets/private data are committed; Jira contains test/evidence link and completion note.

## Suggested BEAS epics

1. Authentication and role management.
2. Donor profile and donation history.
3. Hospital registration and verification.
4. Emergency request creation and lifecycle.
5. Donor matching and location filtering.
6. Alerts, FCM and donor responses.
7. Nearby places and maps.
8. Admin dashboard and statistics.
9. QA, security, integration and documentation.

## Sample story: hospital creates an emergency request

**As an approved hospital**, I want to create an emergency blood request so that potential donors can be alerted.

Acceptance criteria: only an approved hospital can create it; required fields are validated; successful requests are saved and returned with an ID; unapproved hospitals receive 403; API tests cover valid and invalid inputs.

## Board hygiene

Update status as work changes. Keep one accountable assignee. Link bugs to affected stories/releases. Move unfinished work back to backlog with a note. Scrum Master checks stale tickets and blockers during stand-up.
