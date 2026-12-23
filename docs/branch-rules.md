# Git Branching, Commit and Pull Request Rules

1. Sync: `git checkout main` then `git pull origin main`.
2. Create a ticket-linked branch such as `feature/BEAS-123-short-description`, `fix/BEAS-124-short-description` or `docs/BEAS-125-short-description`.
3. Do not commit directly to `main`.
4. Use meaningful conventional commits, e.g. `feat(web): add hospital request form`, `fix(mobile): handle empty alert`, `test(api): cover donor ownership`, `docs: add sprint review notes`.
5. Open a PR linked to Jira. Describe purpose, changes, tests, evidence and known limitations.
6. At least one teammate reviews the code; prefer a reviewer who did not write it.
7. The repository maintainer merges after review and checks. The original plan names M1 as merge coordinator; confirm this with the supervisor and ensure it does not restrict shared learning.
8. Update Jira status and attach PR/test evidence.
9. Never commit `.env`, database passwords, Appwrite API keys, Firebase service-account JSON, signing keys or real donor data.
10. Every student must review code and practise outside their primary technical area.
