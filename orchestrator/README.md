# Caspian Local Orchestrator (Stage 1)

A lightweight Windows PowerShell 5.1 task fetcher for the Caspian AI Development control-plane repository.

## What this version does

- Connects to GitHub using a token supplied through the `CASPIAN_GITHUB_TOKEN` environment variable.
- Reads task Markdown files from the configured repository and branch.
- Selects only tasks explicitly marked `Status: approved` and `Approval: approved`.
- Downloads approved task files into a local inbox.
- Writes a local JSON poll log.

## What this version deliberately does NOT do

- It does not execute commands from task files.
- It does not edit project source code.
- It does not invoke Claude Code, Qoder, or another coding agent.
- It does not push commits, create pull requests, merge, deploy, or restart servers.
- It does not change task status on GitHub.

This is a read-only integration milestone. The next stage can add an explicitly allowlisted coding-agent adapter and report publishing after the fetch workflow has been tested.

## Requirements

- Windows PowerShell 5.1 or later.
- Internet access to `api.github.com`.
- A GitHub fine-grained personal access token with **Contents: Read-only** permission for this repository.
- Do not put the token in this repository, a config file, or a command-line argument.

## Setup

1. Create a fine-grained token restricted to `MrSixson/Caspian-AI-Development` with Contents: Read-only.
2. Open PowerShell and set the token for the current session:

   ```powershell
   $env:CASPIAN_GITHUB_TOKEN = Read-Host "GitHub token"
   ```

   Paste the token when prompted. It will not be written into the project files. For longer-term use, prefer Windows Credential Manager or a secure secret store.

3. Edit `config.json` if you want to change the repository, branch, or local inbox path.
4. Run `Run-Orchestrator.bat` or:

   ```powershell
   powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\src\Caspian.Orchestrator.ps1 -Once
   ```

## Output

By default, fetched tasks are stored under `inbox\` and poll metadata under `state\`. Existing files are not overwritten unless their contents are identical; a changed task is saved with a timestamped suffix.

## Approval contract

A task is fetched only if its front matter contains both:

```yaml
Status: approved
Approval: approved
```

The task file remains untrusted data. Approval means it may be fetched for human/agent review, not that its instructions may be executed.

## Troubleshooting

- `401`: token missing, expired, or invalid.
- `403`: token lacks repository Contents read permission, or API rate limit is reached.
- `404`: repository, branch, or path is incorrect, or token cannot see the private resource.
- Network error: check access to `https://api.github.com`.

Never disable TLS validation to work around connectivity problems.
