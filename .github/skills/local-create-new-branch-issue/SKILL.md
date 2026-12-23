---
name: local-create-new-branch-issue
description: Use when a user needs a new GitLab issue, its branch checked out locally, and a merge request for that branch.
---

# Create a GitLab issue, branch, and merge request

## Purpose

Set up work from a short description. Start the issue branch from the
selected base and open a merge request linked to the issue. Setup alone
does not commit, push, or merge. When the same request also asks for
implementation on the new branch, finish and build that work, then invoke
`shared_git_push_flow` in the issue checkout only, with the new branch as
the destination. That request authorizes its commits and push. Never merge,
and never commit a parent repository's submodule pointer as part of it.

Trigger phrase: "local-create-new-branch-issue"

## Assistant workflow

1. Invoke `gitlab-mcp`. Use `health()` and `resolve_project(project=...)`.
   Verify that the selected checkout's remote matches the GitLab host and
   project path. Record the project path, numeric ID, and remote. Use
   `master` as both the branch creation ref and the MR target unless the
   user specifies another base. Stop if that base does not exist on the
   remote or if the worktree is dirty. Do not fall back to the project's
   default branch.
2. Before any write, require `health().write_enabled` and confirm access to
   the MR API. There is no create-MR tool in `gitlab-review`. Use the confirmed
   HTTPS `health().base_url` and the existing `GITLAB_TOKEN` as a
   `PRIVATE-TOKEN` header; a read-only `GET /user` must match `health().user.id`.
   Use `Invoke-RestMethod -MaximumRedirection 0` on Windows or the Bash helper
   below. Keep the token out of output and arguments, and verify TLS. Stop if
   access is missing; do not bypass the MCP write gate.
3. Derive a short issue title and description. Resolve missing inputs and
   confirm the scope before writing:
   - **Interactive:** Use `ask_user` for a short description if needed. Show
     the issue title and body, project, checkout, base, and the plan to use
     the issue-derived branch name as the MR title. Obtain explicit approval
     before creating the issue, branch, or MR or switching the checkout.
   - **Autopilot:** Infer missing inputs from the current session only.
     Use the current conversation and project/checkout facts verified in
     this session, not prior session history. State your assumptions and
     proceed without prompting. An explicit request to run the full workflow
     authorizes its stated actions; honor requests for a narrower scope.
     If an essential input or authorization cannot be established, stop
     before the affected action and report the blocker.
4. Reuse Workflow C in `gitlab-mcp`: call
   `create_issue(project=..., title=..., description=...)`, then
   `create_branch(project=..., from_issue_iid=<returned iid>, ref=<base>)`.
   Leave `branch` empty and use the exact branch name returned by GitLab.
5. Recheck that the checkout is clean. Fetch the new branch and base from
   the verified remote, then use `git switch --create` with `--track` as
   shown below. This is a fetch and switch, not a pull into the old branch.
   Verify the current branch and upstream. Stop on a local branch collision
   or switch failure; do not overwrite, stash, or reset anything.
6. Look for an existing MR with `list_merge_requests(project=...,
   state="opened", source_branch=<branch>, target_branch=<base>)`. Verify
   and report an existing MR instead of opening another. Show the full
   source-versus-base diff before opening an MR. An empty diff is expected
   for a fresh branch. A nonempty diff requires explicit approval for those
   changes; in Autopilot, stop if that approval is not already in this
   session. When no open MR exists,
   `POST /projects/<numeric-id>/merge_requests` using the approved payload:
   `source_branch=<returned branch>`, `target_branch=<base>`,
   `title=<returned branch>`, `description="Closes #<issue iid>"`.
   Use the branch name verbatim: for `1396-add-i3c-api`, the title is
   `1396-add-i3c-api`. This is a regular MR: GitLab uses a title prefix to
   mark drafts, and that would change the title.
   Read the result back with `get_merge_request(project=...,
   iid=<returned MR iid>)` and verify the exact title, source, target, and
   issue link. Report the issue, branch/upstream, and MR links.

## Manual Bash workflow

Run one block at a time in Git Bash from the intended checkout. Stop on any
error. The examples use `origin`; use the same verified remote throughout.

Check the checkout path, worktree status, and remote URL (with HTTPS user
information redacted). Continue only from the intended, clean checkout.

```bash
git rev-parse --show-toplevel
git --no-pager status --porcelain
git remote get-url origin | sed -E 's#(https?://)[^/]*@#\1#'
```

Use the existing token in your environment and set `GITLAB_BASE_URL` to
the confirmed HTTPS API v4 URL. The helper sends the auth header on stdin,
not in the command line. Look up the account and project, then confirm the
base exists on `origin`. Press Enter to use `master` or enter the requested
alternative.

```bash
gitlab_api() {
  local path=$1
  shift
  : "${GITLAB_BASE_URL:?Set the confirmed GitLab API v4 URL}" "${GITLAB_TOKEN:?GitLab token missing}"
  printf 'PRIVATE-TOKEN: %s\n' "$GITLAB_TOKEN" |
    curl --disable --proto '=https' --fail-with-body --silent --show-error --header @- \
      "$@" "${GITLAB_BASE_URL%/}$path"
}

gitlab_api /user
read -r -p 'Numeric GitLab project ID: ' project_id
gitlab_api "/projects/$project_id"
read -r -p 'Base branch [master]: ' base
base=${base:-master}
git ls-remote --exit-code origin "refs/heads/$base"
```

Enter the title and description and create the issue in the verified project.
Read its `iid` (not its global `id`). Enter the issue-derived branch name,
such as `42-add-a-uart-startup-timeout` for issue `#42`, and create it from
the chosen base.

```bash
read -r -p 'Issue title: ' title
read -r -p 'Short issue description: ' description
gitlab_api "/projects/$project_id/issues" \
  --data-urlencode "title=$title" --data-urlencode "description=$description"
```

```bash
read -r -p 'Returned issue iid: ' issue_iid
read -r -p 'Issue-derived branch name: ' branch
git check-ref-format --branch "$branch" &&
  gitlab_api "/projects/$project_id/repository/branches" \
    --data-urlencode "branch=$branch" --data-urlencode "ref=$base"
```

After confirming the returned branch name and that the checkout is still
clean, fetch only the new and base branches, switch to a new tracking
branch, verify its upstream, and review the full MR diff.

```bash
git fetch --no-tags --no-recurse-submodules origin \
  "refs/heads/$branch:refs/remotes/origin/$branch" \
  "refs/heads/$base:refs/remotes/origin/$base" &&
  git switch --create "$branch" --track "origin/$branch" &&
  git rev-parse --abbrev-ref HEAD '@{upstream}' &&
  git --no-pager diff "origin/$base...origin/$branch" --
```

Check for an existing open MR. If there is none and the diff is as expected,
create the linked MR. Use the exact returned branch name for `branch`.
Inspect the MR's `iid` and `web_url` and verify its title equals the source
branch and its target equals the selected base.

```bash
gitlab_api "/projects/$project_id/merge_requests" --get \
  --data-urlencode 'state=opened' --data-urlencode "source_branch=$branch" \
  --data-urlencode "target_branch=$base"
```

```bash
gitlab_api "/projects/$project_id/merge_requests" \
  --data-urlencode "source_branch=$branch" --data-urlencode "target_branch=$base" \
  --data-urlencode "title=$branch" --data-urlencode "description=Closes #$issue_iid"
```

## Notes and approval

- If GitLab rejects the MR because the branches have no commits between
  them, report the issue and branch as created and the MR as blocked. Resume
  from those same objects after real changes reach the branch. Never make an
  empty commit or push to force an MR.
- On a failure or uncertain response, verify which objects exist and report
  exactly what completed. On retry, continue at the first incomplete step
  with the verified issue and branch. Skip switching only if the expected
  branch and upstream are already active. Check for an existing MR again.
  Do not blindly repeat creation or delete anything to roll back.
- Authoring or testing this skill does not authorize creating live GitLab
  objects.
