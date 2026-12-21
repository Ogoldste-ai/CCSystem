---
name: shared_git_merge_request
description: Use when a branch already pushed to GitLab needs a merge request into master, typically right after shared_git_push_flow, or when the user requests shared_git_merge_request.
---

# Shared Git Merge Request

## Purpose

Open the GitLab merge request that takes a pushed branch into `master`, or
find and verify the one that already exists. This continues
`shared_git_push_flow`. It does not commit, push, approve, or merge.

Trigger phrase: "shared_git_merge_request"

## Assistant workflow

1. **Confirm what was pushed.** In the selected checkout, verify the Git root,
   current branch, full HEAD, and a clean worktree. Fetch the branch and the
   target from the verified remote. HEAD must equal the live remote branch tip.
   If there are uncommitted changes or unpushed commits and the user asked to
   publish them, run `shared_git_push_flow` first; otherwise stop and report.
   Stop on detached HEAD or when the branch is the target. The target is
   `master` unless the user names another branch; never substitute the
   project's default branch. Stop if the target is missing on the remote.
2. **Resolve the project.** Invoke `gitlab-mcp`. Call `health()` and
   `resolve_project(project=...)`, check that the checkout's remote matches the
   GitLab host and project path, and record the numeric project ID.
3. **Reuse an open MR.** Call `list_merge_requests(project=..., state="opened",
   source_branch=<branch>, target_branch=<target>)`. If one exists, do not
   create another. Read it with `get_merge_request(...)`, confirm its head SHA
   equals the pushed tip, and go to step 6.
4. **Review the scope.** List the commits in `origin/<target>..origin/<branch>`
   and the `origin/<target>...origin/<branch>` diff stat; they give the commit
   and file counts for the report. Stop if the range is empty; GitLab rejects
   an MR without changes. List merge commits in the range: their subjects name
   the merged branches (`Merge branch '<other>'`). For each one, call
   `list_merge_requests(project=..., state="opened", source_branch=<other>)`.
   Its commits appear in this MR until that MR merges first. Name each merged
   branch, with its open MR if any, in the description and report.
5. **Create the MR.** Check write access and the REST token exactly as in
   `local-create-new-branch-issue` step 2. That covers `health().write_enabled`,
   `GITLAB_TOKEN` as a `PRIVATE-TOKEN` header, and `GET /user` matching
   `health().user.id`, with the token never in output or arguments.
   `POST /projects/<numeric-id>/merge_requests` with:
   - `source_branch=<branch>`, `target_branch=<target>`
   - `title=<branch>` verbatim, so the MR is not a draft
   - `description`: `Closes #<iid>` when the branch name starts with the
     `<iid>-` of an issue that `get_issue` finds in this project, then the
     commit subjects, then any merged-branch note from step 4.

   Set reviewers, assignees, labels, squash, or source-branch deletion only when
   the user asks. A user request to open or create a merge request for the
   pushed branch authorizes one MR for the reviewed scope.
6. **Verify and report.** Read the MR back with `get_merge_request(...)`.
   Confirm it is open, not a draft, with the expected title, source, and
   target, and that its head SHA equals the pushed tip. Report the link,
   whether it was created or already existed, the commit and file counts from
   step 4, any merged-branch commits, and its `head_pipeline` status. That
   field can stay empty for a few seconds after creation; read it once more
   before reporting no pipeline.

## Manual Bash workflow

Run one block at a time in Git Bash from the pushed checkout. Stop on any error.

```bash
branch=$(git symbolic-ref --short HEAD)
target=master
git --no-pager status --porcelain
git fetch --no-tags origin "$branch" "$target"
git rev-parse HEAD "origin/$branch"
```

Records the branch, confirms the worktree is clean, and fetches both branches.
The two SHAs must match; otherwise push first with `shared_git_push_flow`.

```bash
git --no-pager log --oneline "origin/$target..origin/$branch"
git --no-pager log --merges --oneline "origin/$target..origin/$branch"
git --no-pager diff --stat "origin/$target...origin/$branch"
```

Shows the commits the MR will carry, which merges brought in other branches,
and the files it changes.

Define `gitlab_api` and set `GITLAB_BASE_URL` and `project_id` as in the
`local-create-new-branch-issue` manual workflow. Then check for an open MR:

```bash
gitlab_api "/projects/$project_id/merge_requests" --get \
  --data-urlencode 'state=opened' --data-urlencode "source_branch=$branch" \
  --data-urlencode "target_branch=$target"
```

If it lists an MR, skip creation and read that MR with the last block below.
If it returns `[]`, build the description from the commit subjects, with
`Closes #<n>` first when the branch starts with an issue number `<n>-`. Review
the printed text, and append any merged branches and their MRs before creating
the MR.

```bash
description=$(git --no-pager log --format='- %s' "origin/$target..origin/$branch")
case ${branch%%-*} in ''|*[!0-9]*) ;; *) description="Closes #${branch%%-*}"$'\n\n'"$description" ;; esac
printf '%s\n' "$description"
```

```bash
gitlab_api "/projects/$project_id/merge_requests" \
  --data-urlencode "source_branch=$branch" --data-urlencode "target_branch=$target" \
  --data-urlencode "title=$branch" --data-urlencode "description=$description"
```

Read the returned `iid`, then confirm the title, branches, state, and head SHA:

```bash
read -r -p 'MR iid: ' mr_iid
gitlab_api "/projects/$project_id/merge_requests/$mr_iid"
```

## Common mistakes

| Mistake | Correct action |
|---------|----------------|
| Creating a second MR when one is open | Reuse it; the push already updated it |
| Opening an MR for unpushed local commits | Push with `shared_git_push_flow` first |
| Targeting the default branch instead of `master` | Use `master` or the user's named target |
| Leaving merged-branch commits unexplained | Name them and their MRs in the description |

## Notes / approval

- After a failed or uncertain create, list open MRs for the branch again
  before any retry. Never create a duplicate, and never close or delete an MR
  to undo.
- Later pushes to the branch update the same MR; do not open a new one.
- Authoring or testing this skill does not authorize creating a live MR.
- Status: skill draft awaiting user approval.
