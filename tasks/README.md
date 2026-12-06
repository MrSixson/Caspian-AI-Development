# Task queue

Each task should be a Markdown file with a unique, descriptive name, for example `NEXUS-0001-server-build-recovery.md`.

Use `TEMPLATE.md` for every new task.

## Status convention

- `proposed`: drafted, not approved for execution.
- `approved`: human approved execution.
- `in-progress`: a runner has claimed it.
- `blocked`: execution cannot continue safely.
- `review`: implementation/report is ready for human review.
- `done`: accepted and completed.

A task is **not authorized to run** merely because it exists in this folder. It must explicitly say `approved` and be claimed by an authorized runner.

## Required fields

- Task ID and status
- Target repository and branch
- Goal and scope
- Allowed and forbidden paths
- Exact validation commands
- Acceptance criteria
- Rollback/safety notes
