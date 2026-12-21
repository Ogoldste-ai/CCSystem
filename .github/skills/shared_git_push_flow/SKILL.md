---
name: shared_git_push_flow
description: Use when pending Git changes in one repository need to be split into logical commits before pushing, or when the user requests shared_git_push_flow.
---

# Shared Git Push Flow

## Purpose

Sync with the selected upstream branch, create one commit per logical group,
then push once without intermediate approval prompts when the user requests
this flow. Use ordinary Git commands, not the `git-flow` extension or its
branching model.

Trigger phrase: "shared_git_push_flow"

## Assistant workflow

1. **Select one repository.** Confirm the exact checkout, current branch, HEAD,
   and intended destination branch. Read applicable repository instructions.
   Check the live `origin` destination branch; do not assume `master` when the
   repository uses `main`, or silently replace a branch explicitly requested
   by the user. Stop on detached HEAD or an
   in-progress merge, rebase, cherry-pick, or revert. Treat parent repositories
   and submodules as separate runs; do not include submodule pointer changes
   incidentally.
2. **Sync safely.** Before staging, if the index and worktree are clean, run
   `git pull --no-rebase --no-commit origin <destination-branch>`. Pull already
   merges; do not run a second merge. If local changes make a pull unsafe,
   leave them intact and defer the pull until after the logical commits.
   Never stash, reset, rebase, auto-resolve, or force-push. If a
   merge conflicts (`git status` shows unmerged paths), stop immediately and
   leave the merge state for the user; never abort it or continue the workflow.
   A clean non-fast-forward merge created by this pull is not a pre-existing
   merge: inspect its full staged diff before committing it automatically.
   Stop if it introduces secrets, unintended files, or submodule pointers.
   Stop and report other sync failures without guessing.
3. **Propose the groups.** Inspect status, both diff layers, and the full
   contents of candidate untracked files. Group changes by intent, not by file
   count. Keep dependent implementation and tests together where practical.
   Show the proposed order, paths or hunks, commit messages, and exclusions;
   showing them does not pause the run.
   Keep unrelated work out and stop rather than stage credentials or secrets.
4. **Stage and commit one group.** Show its complete proposed diff and status,
   including new-file contents, then recheck HEAD and the relevant changes
   before staging. Use exact paths for whole-file changes and only selected
   hunks for mixed files. If the index already contains changes outside the
   group, or the selected hunks cannot be staged safely, stop. Do not unstage,
   stash, or overwrite the user's work. Show the complete staged diff and
   verify it matches the proposed group before running `git commit` with the
   required trailers. Verify the resulting commit and record its SHA. Repeat
   for each group.
5. **Finish synchronization and verify the final push.** If the pull was
   deferred, run it now only when the index and worktree are clean. Stop on
   conflicts as above; show and review any clean pending merge before
   committing. Once synchronized and all intended groups are committed,
   verify the local branch and tip and resolve the single push URL and exact
   destination ref without exposing credentials. Check the live destination
   tip and confirm the update is a fast-forward. Show all outgoing commits,
   including any that predate this run, and identify anything left uncommitted.
   Stop if outgoing commits contain work unrelated to the requested run.
   Stop if the destination is absent or ambiguous, the history needed for
   review is unavailable, or either tip changes after review.
6. **Push and verify.** Push the verified commit SHA to the confirmed branch
   with one explicit refspec and no force, tag, or recursive submodule push.
   Confirm the destination ref points to the verified SHA. Report the commits
   created and whether the push succeeded, was skipped, or failed. If there
   are no outgoing commits, do not push.

## Manual Bash workflow

Run these commands from the selected repository, one step at a time.

```bash
git rev-parse --show-toplevel
git symbolic-ref --short HEAD
git rev-parse HEAD
git status --short --branch --untracked-files=all
git --no-pager diff
git --no-pager diff --staged
```

Identify the checkout, branch, and current commit, then inspect unstaged and
staged changes separately. Open the candidate untracked files as well; neither
diff lists their contents.

When the index and worktree are clean, pull the confirmed destination branch
before staging. Otherwise, make the logical commits first, then pull when
clean. A non-fast-forward pull may leave a pending merge; show its staged diff
before committing it.

```bash
git ls-remote --exit-code --heads origin "$destination_branch"
git pull --no-rebase --no-commit origin "$destination_branch"
git status --short --branch
```

Stop on conflicts without resolving or aborting; report the local state and
leave any commits unpushed for the user to handle the conflict. If the pull
produced a clean pending merge, show its entire staged diff and check for
secrets, unintended files, or submodule pointers before creating its merge
commit.
Never run a second merge after `git pull`.

```bash
git --literal-pathspecs add -- 'parser.cpp' 'parser_test.cpp'
git --no-pager diff --staged
git commit -m 'Handle incomplete parser records'
git --no-pager show HEAD
```

Substitute the exact paths for one group and stage them. If a file contains
changes for more than one group, stage only the selected hunks; stop if that
cannot be done safely. Read the entire staged diff before committing; do not
run the commit command if the index includes extra changes. Substitute the
reviewed message, add required trailers, and inspect the resulting commit.
Repeat for each group.

```bash
git remote get-url --push --all "$remote"
git ls-remote --exit-code --refs "$push_url" "$destination_ref"
git merge-base --is-ancestor "$remote_tip" "$verified_tip"
git --no-pager log --oneline "$remote_tip..$verified_tip"
```

Set `remote` to the intended remote and `destination_ref` to the full branch
ref (for example, `refs/heads/my-branch`). Use the single resolved push URL for
`push_url`, the live destination SHA for `remote_tip`, and the reviewed local
SHA for `verified_tip`. Check that the remote tip is an ancestor and inspect
the complete list of commits that would be published.

```bash
git push --no-follow-tags --recurse-submodules=no -- "$push_url" "$verified_tip:$destination_ref"
git ls-remote --exit-code --refs "$push_url" "$destination_ref"
```

After a final tip check, send only the verified SHA to the intended branch.
Compare the returned remote SHA with `verified_tip`.

## Notes

- An explicit request to run this publishing flow authorizes one bounded run
  in the selected repository, including its logical commits and single push.
  Showing a diff or commit list is a review step, not a pause for approval;
  do not ask for intermediate commit or push approvals.
  Do not treat an unrelated implementation request as permission to publish.
- On failure, cancellation, or uncertain verification, stop and report what
  was committed and what remains staged or unstaged. Do not push a partial
  batch or automatically retry, reset, amend, rebase, or force-push.
- To open or verify a GitLab merge request for the pushed branch, continue
  with `shared_git_merge_request`.
