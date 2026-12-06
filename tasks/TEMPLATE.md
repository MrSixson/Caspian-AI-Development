# TASK-ID: Short title

- **Status:** proposed
- **Target repository:** owner/repository
- **Base branch:** branch-name
- **Working branch:** automation/TASK-ID
- **Requested by:** project owner
- **Approval:** not approved

## Goal

Describe one measurable outcome.

## Context

Provide the relevant technical background and links to existing reports or commits.

## Allowed scope

- List exact directories/files the runner may inspect or modify.

## Forbidden scope

- List files, systems, secrets, or operations that must not be touched.
- Do not change unrelated projects or dependencies.

## Implementation requirements

1. Describe the required work.
2. Preserve existing behavior unless a change is explicitly requested.
3. Do not claim a build or test passed unless the command actually completed successfully.

## Validation

List exact commands and expected results.

## Acceptance criteria

- [ ] Required implementation is complete.
- [ ] Build succeeds.
- [ ] Relevant tests pass.
- [ ] Report lists changed files and any limitations.
- [ ] Human review completed.

## Safety and rollback

Describe backups, rollback steps, and any operation requiring separate approval.
