# Automation workflow

## Stage 0: GitHub control plane (current)

This repository stores task definitions and execution reports. It does not execute code.

## Stage 1: Read-only local runner

A process on the development PC polls approved tasks, validates their schema and target repository, and publishes a claim/status update. It must not edit source files in this stage.

## Stage 2: Isolated implementation

After Stage 1 is verified, enable a coding agent in a dedicated branch or worktree. Restrict writable paths to the approved task scope. Run builds/tests and publish a report plus a pull request.

## Stage 3: Human-approved integration

Require human review before merge, deployment, service restart, or destructive operation.

## Required safeguards

- GitHub credential stored in the OS credential store or environment, never in this repository.
- Minimum required token permissions.
- Task status and claim handling to prevent duplicate execution.
- Timeouts and bounded retries.
- No arbitrary shell commands from untrusted task text.
- Explicit allowlist of repositories and filesystem roots.
- Logs with secrets redacted.
- Human approval for merge/deploy and all destructive actions.

## Important limitation

GitHub Actions hosted runners cannot directly operate on a PC's local workspace. A self-hosted runner would need to be deliberately installed, secured, and online. A local orchestrator is another option. Neither is configured by this bootstrap.
