[CmdletBinding()]
param(
    [switch]$Once,
    [string]$ConfigPath = (Join-Path $PSScriptRoot "..\config.json")
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

function Write-Log {
    param([string]$Message, [string]$Level = "INFO")
    $stamp = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")
    Write-Host "[$stamp] [$Level] $Message"
}

function Read-Config {
    param([string]$Path)
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        throw "Config file not found: $Path"
    }
    $raw = Get-Content -LiteralPath $Path -Raw
    $cfg = $raw | ConvertFrom-Json
    foreach ($name in @("Repository", "Branch", "TasksPath", "InboxPath", "StatePath", "PollIntervalSeconds", "ApiVersion")) {
        if ($null -eq $cfg.$name -or [string]::IsNullOrWhiteSpace([string]$cfg.$name)) {
            throw "Missing configuration value: $name"
        }
    }
    if ($cfg.Repository -notmatch '^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$') {
        throw "Invalid GitHub repository format."
    }
    if ([int]$cfg.PollIntervalSeconds -lt 15 -or [int]$cfg.PollIntervalSeconds -gt 3600) {
        throw "PollIntervalSeconds must be between 15 and 3600."
    }
    return $cfg
}

function Invoke-GitHubGet {
    param(
        [string]$Uri,
        [string]$Token,
        [string]$ApiVersion
    )
    $headers = @{
        Authorization = "Bearer $Token"
        Accept = "application/vnd.github+json"
        "X-GitHub-Api-Version" = $ApiVersion
        "User-Agent" = "Caspian-Local-Orchestrator"
    }
    return Invoke-RestMethod -Method Get -Uri $Uri -Headers $headers -TimeoutSec 30
}

function Get-TaskStatus {
    param([string]$Content)
    $statusMatch = [regex]::Match($Content, '(?im)^\s*[-#]*\s*\*{0,2}\s*Status\s*:\s*\*{0,2}\s*["'']?([a-z-]+)')
    $approvalMatch = [regex]::Match($Content, '(?im)^\s*[-#]*\s*\*{0,2}\s*Approval\s*:\s*\*{0,2}\s*["'']?([a-z-]+)')
    return @{
        Status = if ($statusMatch.Success) { $statusMatch.Groups[1].Value.ToLowerInvariant() } else { "" }
        Approval = if ($approvalMatch.Success) { $approvalMatch.Groups[1].Value.ToLowerInvariant() } else { "" }
    }
}

function Save-TaskSafely {
    param(
        [string]$InboxDirectory,
        [string]$FileName,
        [string]$Content,
        [string]$Sha
    )
    $safeName = [IO.Path]::GetFileName($FileName)
    if ([string]::IsNullOrWhiteSpace($safeName) -or $safeName -ne $FileName) {
        throw "Unsafe task filename returned by GitHub."
    }
    if ($safeName -notmatch '^[A-Za-z0-9][A-Za-z0-9._-]*\.md$') {
        throw "Task filename contains unsupported characters: $safeName"
    }

    $target = Join-Path $InboxDirectory $safeName
    $hash = [BitConverter]::ToString(
        [Security.Cryptography.SHA256]::Create().ComputeHash([Text.Encoding]::UTF8.GetBytes($Content))
    ).Replace("-", "").ToLowerInvariant()

    if (Test-Path -LiteralPath $target -PathType Leaf) {
        $existing = Get-Content -LiteralPath $target -Raw
        $existingHash = [BitConverter]::ToString(
            [Security.Cryptography.SHA256]::Create().ComputeHash([Text.Encoding]::UTF8.GetBytes($existing))
        ).Replace("-", "").ToLowerInvariant()
        if ($existingHash -eq $hash) {
            return @{ Saved = $false; Path = $target; Hash = $hash; Reason = "unchanged" }
        }
        $stamp = (Get-Date).ToString("yyyyMMdd-HHmmss")
        $target = Join-Path $InboxDirectory ([IO.Path]::GetFileNameWithoutExtension($safeName) + "." + $stamp + ".md")
    }

    $temp = $target + ".tmp"
    [IO.File]::WriteAllText($temp, $Content, (New-Object System.Text.UTF8Encoding($false)))
    Move-Item -LiteralPath $temp -Destination $target
    return @{ Saved = $true; Path = $target; Hash = $hash; Reason = "new-or-updated"; GitBlobSha = $Sha }
}

function Invoke-Poll {
    param($Config, [string]$Token, [string]$Root)

    $repo = [string]$Config.Repository
    $branch = [Uri]::EscapeDataString([string]$Config.Branch)
    $path = ([string]$Config.TasksPath).Trim("/")
    if ($path -match '(^/|\.\.|\\)') { throw "Unsafe TasksPath in configuration." }

    $inbox = Join-Path $Root ([string]$Config.InboxPath)
    $state = Join-Path $Root ([string]$Config.StatePath)
    New-Item -ItemType Directory -Force -Path $inbox, $state | Out-Null

    $listUri = "https://api.github.com/repos/$repo/contents/$path?ref=$branch"
    $items = Invoke-GitHubGet -Uri $listUri -Token $Token -ApiVersion $Config.ApiVersion
    $summary = New-Object System.Collections.Generic.List[object]

    foreach ($item in @($items)) {
        if ($item.type -ne "file" -or $item.name -notmatch '^[A-Za-z0-9][A-Za-z0-9._-]*\.md$') {
            continue
        }
        if ($item.name -in @("README.md", "TEMPLATE.md")) { continue }

        $filePath = [Uri]::EscapeDataString([string]$item.path)
        $fileUri = "https://api.github.com/repos/$repo/contents/$filePath`?ref=$branch"
        $file = Invoke-GitHubGet -Uri $fileUri -Token $Token -ApiVersion $Config.ApiVersion
        if ($file.encoding -ne "base64") {
            Write-Log "Skipping $($item.name): unexpected GitHub content encoding." "WARN"
            continue
        }
        $bytes = [Convert]::FromBase64String(($file.content -replace '\s', ''))
        $content = (New-Object System.Text.UTF8Encoding($false, $true)).GetString($bytes)
        $approval = Get-TaskStatus -Content $content

        if ($approval.Status -ne "approved" -or $approval.Approval -ne "approved") {
            continue
        }

        $saved = Save-TaskSafely -InboxDirectory $inbox -FileName $item.name -Content $content -Sha $file.sha
        $summary.Add([pscustomobject]@{
            Name = $item.name
            Status = $approval.Status
            Approval = $approval.Approval
            Saved = $saved.Saved
            LocalPath = $saved.Path
            Sha256 = $saved.Hash
            GitBlobSha = $file.sha
        })
        if ($saved.Saved) { Write-Log "Fetched approved task: $($item.name)" }
        else { Write-Log "Task unchanged: $($item.name)" }
    }

    $record = [pscustomobject]@{
        PolledAtUtc = [DateTime]::UtcNow.ToString("o")
        Repository = $Config.Repository
        Branch = $Config.Branch
        ApprovedTasksFound = $summary.Count
        Tasks = @($summary)
    }
    $recordPath = Join-Path $state ("poll-" + (Get-Date).ToString("yyyyMMdd-HHmmss") + ".json")
    $record | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $recordPath -Encoding UTF8
    Write-Log "Poll complete. Approved tasks found: $($summary.Count)"
}

try {
    $root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
    $config = Read-Config -Path $ConfigPath
    $token = [Environment]::GetEnvironmentVariable("CASPIAN_GITHUB_TOKEN", "Process")
    if ([string]::IsNullOrWhiteSpace($token)) {
        throw "CASPIAN_GITHUB_TOKEN is not set. Set it in this PowerShell session before running."
    }

    Write-Log "Caspian Local Orchestrator starting (Stage 1, read-only)."
    do {
        try {
            Invoke-Poll -Config $config -Token $token -Root $root
        }
        catch {
            Write-Log $_.Exception.Message "ERROR"
        }
        if ($Once) { break }
        Start-Sleep -Seconds ([int]$config.PollIntervalSeconds)
    } while ($true)
}
catch {
    Write-Log $_.Exception.Message "FATAL"
    exit 1
}
