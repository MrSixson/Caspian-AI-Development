# Caspian AI Development

A lightweight GitHub-based coordination hub for the Caspian development workflow.

## Purpose

This repository is the **control plane** for development tasks and reports. It is intentionally separate from the actual game/server source repositories.

- `tasks/`: task specifications prepared for a coding agent or local orchestrator.
- `reports/`: build, test, and implementation reports.
- `workflows/`: documented automation design and operating rules.

## Current status

**Bootstrap only. No autonomous runner is installed yet.**

A GitHub repository by itself cannot access Amin's local files or run a coding agent on his PC. A local orchestrator or an online/self-hosted runner must be configured and explicitly authorized before tasks can execute automatically.

## Safe operating model

1. Create a task using the template in `tasks/TEMPLATE.md`.
2. Review and approve the task before execution.
3. A future runner claims the task and works in a dedicated branch/worktree.
4. The runner builds and tests the affected project.
5. The runner publishes a report and proposed changes, preferably as a pull request.
6. A human reviews and approves changes before merge or deployment.

## Safety rules

- Never commit API keys, passwords, access tokens, private certificates, or personal data.
- Keep the Nexus game/server source separate from this control-plane repository.
- Do not let automation push directly to protected production branches.
- Do not merge, deploy, delete, or run destructive operations without explicit human approval.
- A task must name its target repository and allowed paths.
- If tests fail or the environment is unavailable, report the blocker instead of claiming success.

## First integration milestone

Connect a local orchestrator to this repository using a narrowly scoped GitHub credential stored outside the repository. The orchestrator should initially support **read tasks + publish reports only**. Code editing and pull-request creation can be enabled after that path is tested.
