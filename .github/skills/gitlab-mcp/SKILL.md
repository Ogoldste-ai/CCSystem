---
name: gitlab-mcp
description: Query GitLab merge requests and issues through a local MCP server. Use when you need to list, inspect, and review GitLab project work items with API-backed evidence.
---

# GitLab MCP Skill

This repository ships a local GitLab MCP server under
`.github\skills\gitlab-mcp\server`. Two clients are configured to launch it over
stdio:

- **VS Code** - `.vscode\mcp.json` (server id `gitlab-review`, tracked, uses
  `${userHome}` so it contains no hard-coded user name)
- **Copilot CLI** - `~\.copilot\mcp-config.json` (server id `gitlab-review`,
  per-user, not committed)

Both launch the installed `gitlab-review-mcp.exe` console script, so
`pip install -e .` in the `server` directory is a prerequisite. Each client
spawns its own server process; no port is opened and no server has to be started
by hand. See `server\README.md` for setup and troubleshooting.

For an interactive Windows setup menu that collects user settings, installs the
package, tests access, and shows client-registration steps, run
`server\tools\Setup-GitLabReviewMcp.ps1`. The GitLab token is prompted securely
and stored only in the user's environment; the menu does not write tokens to
client configuration files.

Use this skill when you need to:

- check the status of a merge request you opened: comments, pipeline, reviewers
- review a merge request assigned to you: changes, inline comments, pipeline
- list merge requests for a GitLab project
- inspect a merge request, including threaded discussions and raw diffs
- list issues for a GitLab project
- list repository branches, optionally filtered by name or tip-commit author
- inspect an issue, including notes
- resolve a GitLab project from `group/project` or numeric project id
- find out why a pipeline failed - quick answer only, see **Effort limit**

## Effort limit - answer quickly or STOP

"Why did pipeline X fail?" and "why is MR !N blocked?" must get a quick answer:
at most 6 GitLab calls in total (MCP tools and the REST calls below together),
then reply. Deep research is never the default.

For a blocked MR, `get_merge_request_review_status(iid)` is the answer. If it
shows a failed pipeline, continue with step 2 below.

Pipeline failure recipe - these are the only steps:

1. Take the pipeline id the user gave, or `head_pipeline` from
   `get_merge_request(iid)`.
2. `get_pipeline_jobs(pipeline_id, scope="failed")` gives the failed job, its
   `failure_reason`, and `web_url`.
3. If the pipeline failed but no job is listed, the failure is in a child
   pipeline (trigger jobs are not returned). Get the child id with the bridges
   call below, then repeat step 2 on the child pipeline.
4. Read the last 100 lines of that one failed job's log.
5. Reply with the job name, its `failure_reason` and meaning (table below), and
   the first real error line from the log tail.

```powershell
$api = 'https://gitlab2.nuvoton.co.il/api/v4'
$p = 'validation%2Fec_accurev_git'   # URL-encoded project path, or numeric id
$h = @{ 'PRIVATE-TOKEN' = [Environment]::GetEnvironmentVariable('GITLAB_TOKEN', 'User') }

# Step 3 - child pipeline of a failed trigger job. The parentheses make
# Windows PowerShell pass each array item down the pipeline.
(Invoke-RestMethod -Headers $h "$api/projects/$p/pipelines/<pipeline_id>/bridges") |
  Select-Object name, status, @{ n = 'child'; e = { $_.downstream_pipeline.id } }

# Step 4 - last 100 lines of one job log, without color codes
$log = Invoke-RestMethod -Headers $h "$api/projects/$p/jobs/<job_id>/trace"
($log -replace '\e\[[0-9;]*[A-Za-z]', '') -split "`n" | Select-Object -Last 100
```

| `failure_reason` | Meaning to report |
|---|---|
| `script_failure` | A command in the job failed. Quote the first real error. |
| `stuck_or_timeout_failure`, `no_updates_running` | GitLab dropped the job: the runner stopped responding or never picked it up. Infrastructure problem; suggest a retry. |
| `job_execution_timeout` | The job ran past its time limit. Quote where the log stops. |
| `runner_system_failure` | Runner or host problem. Suggest a retry. |
| anything else | Report the value as-is. |

**If the cause is still unclear after these steps, STOP.** Reply "This is too
complicated to answer quickly", list what you found (job, `failure_reason`,
job URL, last error line), and wait.

**Exception:** go beyond this limit only when the user explicitly asks for a
deeper investigation, either in the request or after your STOP reply.

Red flags - each one means STOP and say it is too complicated:

- comparing with other pipelines, jobs, merge requests, or runners
- scanning job history or runner history
- reading GitLab, runner, or CI-script source code or documentation
- analyzing the MR diff or the local checkout to explain a CI failure
- downloading or searching a whole log, or reading more than one log
- "I already have the answer, but let me confirm it once more"

## Required environment

The server reads its connection settings from environment variables:

- `GITLAB_BASE_URL` - full GitLab API v4 base URL, for example `https://gitlab.example.com/api/v4`
- `GITLAB_TOKEN` - personal, project, or group access token with `api` scope
- `GITLAB_DEFAULT_PROJECT` - optional default project path such as `group/project`
- `GITLAB_ALLOW_WRITE` - optional, `1`/`true`/`yes` enables the comment-posting tools

`GITLAB_BASE_URL` and `GITLAB_DEFAULT_PROJECT` are set in the client
configuration. `GITLAB_TOKEN` is deliberately kept out of configuration files and
must be inherited from the environment, so set it as a persistent user variable
and restart the client:

```powershell
[Environment]::SetEnvironmentVariable("GITLAB_TOKEN", "<token>", "User")
```

`GITLAB_ALLOW_WRITE` is **off by default** so that no tool call can post to
GitLab by accident. Every write tool fails with an explicit message until it is
enabled. Set it the same way, at user scope, and restart the client:

```powershell
[Environment]::SetEnvironmentVariable("GITLAB_ALLOW_WRITE", "1", "User")
```

Writing also requires the token to carry the `api` scope - `read_api` can read
everything here but cannot post a comment. `health()` reports `write_enabled` so
the current state is always visible.

## Available MCP tools

Read:

- `health()` - also reports `write_enabled`
- `resolve_project(project="")`
- `list_branches(...)`
- `list_merge_requests(...)` - includes reviewers, assignees, and merge status
- `get_merge_request(project, iid, include_notes=False, include_approvals=False)`
- `get_merge_request_approvals(project, iid)`
- `get_merge_request_review_status(project, iid)` - concise blocking state,
  unresolved discussions, head-pipeline failures, approvals, and next actions
- `get_merge_request_pipelines(project, iid)`
- `get_pipeline_jobs(project, pipeline_id, scope="")`
- `list_merge_request_discussions(project, iid, include_system=False, resolved=None)` -
  returns `{"discussions": [...], "warnings": [...]}`; check `warnings` for
  notes recovered via the Notes-API fallback (see below)
- `list_merge_request_changes(project, iid, path_filter="", include_diff=True)`
- `get_merge_request_raw_diff(project, iid)`
- `list_issues(...)`
- `get_issue(project, iid, include_notes=False)`

Write - all require `GITLAB_ALLOW_WRITE`:

- `create_merge_request_note(project, iid, body)`
- `update_merge_request_note(project, iid, note_id, body)`
- `delete_merge_request_note(project, iid, note_id)`
- `create_merge_request_diff_comment(project, iid, body, new_path, new_line, ...)`
- `reply_to_merge_request_discussion(project, iid, discussion_id, body)`
- `resolve_merge_request_discussion(project, iid, discussion_id, resolved=True)`
- `create_issue(project="", title, description="", labels=None, assignee="", milestone_id=None, confidential=False)`
- `update_issue(project="", iid, title="", description=None, labels=None, assignee="", state_event="")`
- `update_issue_note(project, iid, note_id, body)`
- `delete_issue_note(project, iid, note_id)`
- `create_branch(project="", branch="", ref="", from_issue_iid=None)`
- `upload_attachment(project="", file_path)` - returns a markdown snippet to embed
- `create_commit(project="", branch, message, actions, start_branch="")`

## Workflow A - status of a merge request I opened

1. `list_merge_requests(author_username="<me>", state="opened")` to find the MR
   iid. `health()` returns the current username.
2. `get_merge_request(iid)` for the overview: `reviewers` and `assignees` show
   who has to review it, `head_pipeline` shows the pipeline result, and
   `detailed_merge_status` / `has_conflicts` show whether it can merge.
3. `list_merge_request_discussions(iid)` to read the comments. This is threaded,
   covers every page, and hides system notes; use `resolved=False` to see only
   the threads still waiting on a response. GitLab's Discussions API can
   silently drop recent comments (especially right after a bulk resolve), so
   always check the returned `warnings` list - a non-empty list means some
   notes were recovered from the Notes API and are marked
   `"source": "notes_fallback"` because they can't be replied to or resolved
   directly.
4. `get_merge_request_approvals(iid)` for who approved, when the instance
   supports approvals.
5. If the pipeline failed, follow the pipeline failure recipe in **Effort
   limit** above - nothing more.

## Workflow B - reviewing a merge request assigned to me

1. `list_merge_requests(reviewer_username="<me>", state="opened")` to find work
   awaiting your review.
2. `list_merge_request_changes(iid)` to read the change file by file. Start with
   `include_diff=False` for an overview on a large MR, then narrow with
   `path_filter`. Use `get_merge_request_raw_diff(iid)` when one continuous diff
   is easier.
3. `get_merge_request_pipelines(iid)` to confirm CI passed before reviewing.
4. `list_merge_request_discussions(iid)` to avoid repeating a point someone
   already raised.
5. Comment:
   - line-specific feedback: `create_merge_request_diff_comment(iid, body,
     new_path=..., new_line=...)` using the paths and line numbers from step 2
   - overall feedback: `create_merge_request_note(iid, body)`
   - follow-up in a thread: `reply_to_merge_request_discussion(...)`
   - closing a thread: `resolve_merge_request_discussion(...)`

## Workflow C - turn a review into a tracked issue and a branch

Useful when a review (on the MR, or held somewhere unrecordable like a chat)
needs to become actionable work.

1. `list_merge_request_discussions(iid)` to gather the review content. Each
   inline note carries the file and line it is anchored to, so the resulting
   issue can cite exact locations.
2. `create_issue(title=..., description=..., labels=[...], assignee="...")`.
   Write the description grouped by file or theme and link back to the MR.
3. `create_branch(from_issue_iid=<the new iid>)` - leave `branch` empty so the
   name matches what GitLab's own "create branch" button would produce, and
   leave `ref` empty to branch from the default branch.

Both steps 2 and 3 require `GITLAB_ALLOW_WRITE`. `create_issue` also returns
`suggested_branch`, so the intended branch name can be shown for confirmation
before anything is created.

To add a screenshot to the issue afterwards:

4. `upload_attachment(file_path=...)` and keep the returned `markdown`.
5. `get_issue(iid)` to read the current `description`, splice the snippet in,
   then `update_issue(iid, description=...)` - the description is **replaced**,
   not appended to, so the existing text must be re-sent intact.
6. To keep the images in the repository as well,
   `create_commit(branch=..., message=..., actions=[file_action(local, repo_path), ...])`.
   Going through the API means no local clone, checkout or push is involved.

Always transcribe the important text of a screenshot next to the image. GitLab
uploads can be pruned, and a reader with only a dead image link has nothing.

## Running the server manually

Manual startup is only needed for troubleshooting, for driving the server with
`curl`, or for sharing one instance between clients. It is not part of normal
use.

Stdio cannot be driven usefully by hand - there is no address to send requests
to - so run it over HTTP instead:

```powershell
Set-Location -LiteralPath (Join-Path (& .\.github\scripts\Resolve-CCSystemPath.ps1) '.github\skills\gitlab-mcp\server')

$env:PYTHONPATH = "$PWD\src"
$env:GITLAB_BASE_URL = "https://gitlab2.nuvoton.co.il/api/v4"
$env:GITLAB_TOKEN = "<token>"

python -m gitlab_mcp.server --transport streamable-http --host 127.0.0.1 --port 8766 --path /mcp
```

The endpoint is then `http://127.0.0.1:8766/mcp`. Drive it from a second shell.
Because PowerShell mangles inline JSON, write each request to a file first.

Initialize a session and read the `mcp-session-id` response header:

```powershell
'{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2024-11-05","capabilities":{},"clientInfo":{"name":"manual","version":"0.1"}}}' |
  Out-File -Encoding utf8 -NoNewline init.json

curl.exe -s -D - -X POST http://127.0.0.1:8766/mcp `
  -H "Content-Type: application/json" `
  -H "Accept: application/json, text/event-stream" `
  -d "@init.json"
```

Send the required `initialized` notification, then call a tool, reusing that
session id on every subsequent request:

```powershell
'{"jsonrpc":"2.0","method":"notifications/initialized","params":{}}' |
  Out-File -Encoding utf8 -NoNewline initialized.json

'{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"health","arguments":{}}}' |
  Out-File -Encoding utf8 -NoNewline health.json

curl.exe -s -N -X POST http://127.0.0.1:8766/mcp `
  -H "Content-Type: application/json" `
  -H "Accept: application/json, text/event-stream" `
  -H "Mcp-Session-Id: <session-id>" `
  -d "@health.json"
```

Use `tools/list` to inspect the registered tools and their argument schemas.

To point a client at a manually started server instead of letting it spawn one,
switch that client's entry to HTTP (`"type": "http"` with
`"url": "http://127.0.0.1:8766/mcp"`) and drop `command`, `args`, and `cwd`. The
client `type` and the server's `--transport` must always describe the same
transport.

## Notes

- Prefer explicit `project` arguments unless `GITLAB_DEFAULT_PROJECT` is set.
- The server uses GitLab REST API v4 and keeps auth in headers only.
- Do not log or hardcode tokens in files.
- TLS verification uses the Windows certificate store via `truststore`, which is
  what allows the internal GitLab certificate to validate without a PEM bundle.
- `list_merge_request_discussions()` paginates fully and is the right tool for
  reading review comments, and it now self-checks against `user_notes_count`
  and falls back to the fully-paginated Notes API when the Discussions API
  under-reports - check its `warnings` list. `get_merge_request(include_notes=True)`
  and `get_issue(include_notes=True)` still return only the first page of raw
  notes.
- Inline comments are anchored to the merge request `diff_refs`. Those are
  fetched automatically, but a new push invalidates them, so re-read
  `list_merge_request_changes()` before commenting on a busy merge request.
- `get_merge_request_approvals()` returns `{"supported": false}` instead of
  failing when the instance does not offer the approvals API.
