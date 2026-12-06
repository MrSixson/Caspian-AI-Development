# Automation security boundary

1. Treat task files and all repository content as untrusted input.
2. Never evaluate arbitrary shell or PowerShell text directly from a task.
3. Use a fixed command allowlist and validate all paths against approved roots.
4. Keep credentials outside Git and grant only the minimum permissions required.
5. Do not expose a local admin API to the public internet.
6. Use isolated branches/worktrees and preserve the original working tree.
7. Do not overwrite, delete, reset, or clean user work without explicit approval.
8. Stop and report if repository state is dirty and the task does not explicitly account for it.
9. Require human approval before merge, release, deployment, or server lifecycle actions.
10. Redact secrets from logs and reports.
