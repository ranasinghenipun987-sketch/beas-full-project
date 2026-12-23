# BEAS Group Viva and Live-Code Preparation

## Viva expectation

Every member must understand the complete system, not only their own tickets. Practise explaining the whole flow and then go deeper into your own contributions.

## Project understanding

Be ready to explain the problem, users (donor, hospital, administrator), objectives, scope boundaries, main features, end-to-end request workflow and known limitations.

## Architecture

Be able to draw and explain:

`Angular / Flutter → Appwrite Auth JWT → FastAPI → Neon PostgreSQL + PostGIS`

Explain Appwrite Authentication, JWT validation, database roles, input validation, push notifications and aggregate hospital response counts.

## Frontend questions

- What is a component?
- How does form validation work?
- How does the frontend call the API?
- How are loading, empty and error states handled?
- How does route protection work?
- Why is a frontend role check not sufficient security?
- How does Flutter navigation/state work?

## Backend questions

- What is FastAPI and a REST endpoint?
- What are request/response schemas?
- How is a Appwrite JWT verified?
- Difference between authentication and authorization?
- How do role/ownership checks stop one hospital reading another hospital's requests?
- How are duplicate requests/responses prevented?

## Database and location questions

- Why PostgreSQL? What are primary/foreign keys and indexes?
- What does PostGIS add? What does `ST_DWithin` do?
- Why protect donor coordinates?
- What is Row Level Security and why is it defence in depth?

## QA questions

- Difference between unit, integration and regression testing?
- How test wrong blood group, ineligible donor and unapproved hospital?
- How test duplicate response and closed request?
- What evidence proves a feature works?

## Project management questions

- What is Scrum and a sprint goal?
- What happens in a daily stand-up?
- What does Scrum Master do and why rotate the role?
- Difference between sprint review and retrospective?
- How does Jira track work?
- What are Definition of Ready and Definition of Done?

## Live modification drills

Practise in a safe feature branch:
1. Add a required field and show validation.
2. Add an API validation rule and a test.
3. Change a dashboard label or empty state.
4. Add a database constraint in a new migration and explain rollback considerations.
5. Write a test proving a donor cannot access another donor's data.
6. Fix a deliberately introduced bug and explain its root cause.

## Individual contribution evidence

Prepare Jira links, commits/PRs, a code review, frontend contribution, backend contribution, QA evidence, sprint role/meeting evidence, one challenge solved and one thing learned from a teammate.

## Final practice

Each student should give a 60–90 second overview, trace a user action through frontend/API/database, explain one success and one failure case, run a relevant test, make a small code change and state a known limitation honestly. Understand the code; do not merely memorise answers.
