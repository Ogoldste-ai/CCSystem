<#
.SYNOPSIS
    Run the weekly-mail skill headlessly and leave a draft in Outlook.

.DESCRIPTION
    Intended for Task Scheduler on Wednesday mornings. Invokes Copilot CLI in
    non-interactive mode against the weekly-mail skill, which gathers the
    week's work and saves a reply-all draft.

    Nothing is ever sent: the skill is draft-only, and this wrapper adds no
    send capability. The user still reviews and clicks Send in Outlook.

    Output is logged, because a scheduled task that fails silently is worse
    than no scheduled task at all.

.PARAMETER WhatIfPrompt
    Print the prompt and exit without calling Copilot. Useful for checking the
    wiring before trusting it to a schedule.

.EXAMPLE
    .\Invoke-WeeklyMailDraft.ps1 -WhatIfPrompt

.EXAMPLE
    # Register it for 09:00 every Wednesday (see Register-WeeklyMailTask.ps1)
    .\Invoke-WeeklyMailDraft.ps1
#>
[CmdletBinding()]
param(
    [string]$WorkingDirectory,
    [string]$LogDirectory = "$env:LOCALAPPDATA\weekly-mail\logs",
    [int]$KeepLogs = 12,
    [switch]$WhatIfPrompt
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$prompt = @'
Use the weekly-mail skill to prepare this week's status mail.

Set the subject to weekly WW<n>Y<yy> Report using the current local ISO week
and ISO week-year (for example weekly WW49Y26 Report). Do not include
System & Validation or carry over a legacy suffix such as - Booter.
Search both this subject format and legacy Weekly - WW subjects for history.

Use the current local ISO calendar week and gather the last 7 days from all
existing sources. Use Merav Mazor's previous-week System & Validation report,
Detailed Activities -> BMC -> SWQA, as the reference hierarchy. If missing,
try two weeks ago and flag its age; if both are missing, still draft from the
other evidence and flag the missing reference.

Update evidenced SWQA progress, omit untouched topics and work completed
before this period, and retain completions from this week and pending
follow-up. Reconcile all active child items in my latest sent weekly against
Merav's hierarchy before pruning. Keep pending child work under a topic worked
on this week; label older percentages as last reported, not newly verified.
Use explicit user-confirmed Jira mappings and inspect related issues before
discarding a topic match. Use Jira read-only to find verified matches;
add every matching ticket as a hyperlink in the matching topic's body. Match
specific work, not generic keywords, and do not limit matches to open tickets
assigned to me. Disclose missing access; never invent matches or progress.

Split GIT into GitLab and GitHub. Each workflow entry must be:
<linked MR/PR label> <exact source branch> <workflow status> <colored suffix>.
CI entries also need the request link and branch. Verify canonical URLs and
source branches; omit entries with unverifiable URLs and report the gap.
If only the branch is unavailable, state branch unavailable and flag it.
Keep statuses brief and retain the established colored suffixes. Use actual
HTML anchors in the saved mail, not bare request numbers or Markdown.
Do not modify Jira, GitLab, or GitHub while gathering report evidence.

Preserve the quoted thread's original HTML formatting, not a reconstruction
from plain text. Reuse an existing weekly thread when available, even if it
is older than last week; otherwise create a new HTML draft. A previous sent
weekly is optional.
Address only Ben Issacharov and Ronen Boazi in To, with CC and BCC empty.
Infer progress conservatively without routine questions; never invent it.
Print the complete preview to output, then save the DRAFT for later user
review without waiting for interactive approval. Verify the saved draft.
Never send anything. Report any operational failure instead of claiming a
draft was created.
'@

if ($WhatIfPrompt) {
    Write-Host $prompt
    return
}

if (-not $WorkingDirectory) {
    $WorkingDirectory = & (Join-Path $PSScriptRoot '..\..\..\scripts\Resolve-CCSystemPath.ps1')
}

if (-not (Test-Path $LogDirectory)) {
    New-Item -ItemType Directory -Force -Path $LogDirectory | Out-Null
}
$log = Join-Path $LogDirectory ("weekly-mail-{0:yyyy-MM-dd-HHmm}.log" -f (Get-Date))

function Write-Log {
    param([string]$Message)
    $line = "[{0:yyyy-MM-dd HH:mm:ss}] {1}" -f (Get-Date), $Message
    $line | Tee-Object -FilePath $log -Append | Write-Host
}

Write-Log "Starting weekly mail draft run."
Write-Log "Working directory: $WorkingDirectory"

$copilot = Get-Command copilot -ErrorAction SilentlyContinue
if (-not $copilot) {
    Write-Log "FAILED: 'copilot' is not on PATH for this account."
    exit 1
}

# Outlook COM is only reachable from the user's interactive session, and the
# skill silently loses its mail/calendar sources without it. Say so loudly
# rather than producing a draft with three empty sections.
$outlook = Get-Process -Name 'OUTLOOK' -ErrorAction SilentlyContinue
if (-not $outlook) {
    Write-Log "WARNING: Outlook is not running. COM will try to start it; if this task is running without an interactive desktop session it will fail."
}

$previousPreference = $ErrorActionPreference
Push-Location $WorkingDirectory
try {
    Write-Log "Invoking Copilot CLI..."
    # Once native stderr is redirected with 2>&1 it arrives as ErrorRecord
    # objects, which $ErrorActionPreference = 'Stop' turns into terminating
    # errors - failing the run even when the CLI finished fine. Relax the
    # preference for the call and judge success by the exit code instead.
    $ErrorActionPreference = 'Continue'
    & $copilot.Source `
        --prompt $prompt `
        --allow-all-tools `
        --add-dir $WorkingDirectory 2>&1 |
        ForEach-Object { $_.ToString() } |
        Tee-Object -FilePath $log -Append

    $code = $LASTEXITCODE
    $ErrorActionPreference = $previousPreference
    if ($code -eq 0) {
        Write-Log "Done. Check the Outlook Drafts folder and review before sending."
    }
    else {
        Write-Log "FAILED: copilot exited with code $code."
    }
}
catch {
    Write-Log "FAILED: $($_.Exception.Message)"
    $code = 1
}
finally {
    $ErrorActionPreference = $previousPreference
    Pop-Location
}

# Keep the log directory from growing without bound.
Get-ChildItem $LogDirectory -Filter 'weekly-mail-*.log' |
    Sort-Object LastWriteTime -Descending |
    Select-Object -Skip $KeepLogs |
    Remove-Item -Force -ErrorAction SilentlyContinue

exit $code
