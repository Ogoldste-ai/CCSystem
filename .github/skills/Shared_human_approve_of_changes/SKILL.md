---
name: Shared_human_approve_of_changes
description: Use after completing changes in ec_accurev_git when the user needs a module checked for build readiness and human approval before publication, or requests Shared_human_approve_of_changes.
---

# Shared_human_approve_of_changes

## Purpose

Give the user a checked build and a human review checkpoint after implementation.
Build success means **ready for testing**, not runtime test PASS.

Trigger phrase: "Shared_human_approve_of_changes" / "human approve changes"

## Assistant workflow

1. **Select the target.** Resolve `HOME_EC_ACCUREV_GIT_REPO` for the
   current clone using [checkout path settings](../../instructions/checkout-paths.md).
   Verify the actual firmware checkout and read its
   applicable instructions. Inspect branch, HEAD, status and task changes;
   preserve unrelated and staged work. Use `ask_user` to select the project
   first: **EC, BMC or TPM**. Then discover that project's modules/solutions
   and ask which module to check. Ask for a configuration supported by that
   solution; never default silently to Booter, Release or the previous target.

2. **Confirm the build.** Identify the existing project-specific build workflow.
   For BMC, invoke `local-building-bmc-modules` and follow its checks and
   repository task runner. When present, use the CCSystem checkout's
   `.github\skills\local-building-bmc-modules\SKILL.md` for the current guidance.
   Use its normal incremental build. Do not add `ClearArtifacts` up front
   or for `objs.txt` diagnostics, delete `.vs`, or invoke the artifact-clearing
   skill. Disclose and obtain approval for any configuration-specific cleanup,
   including `A35_Release`. For EC/TPM, use a verified existing
   project-specific skill/workflow; if unavailable, stop and explain the gap.
   Never substitute BMC commands. Show the resolved checkout, module,
   configuration, commands and write/delete effects; obtain build approval.

3. **Build.** Run only the approved workflow. Check its exit status,
   complete summary and expected fresh outputs according to the build skill.
   Inspect post-build Git status for generated changes. On a full pass, report:
   "Build passed; ready for testing. Runtime tests were not run." If the
   build skill confirms that missing legacy `objs.txt` is the only cause
   of a BMC failure, report the actual exit code and any missing or unverified
   outputs, then proceed to code review without claiming a full build pass
   or runtime readiness. Stop on other failures or insufficient evidence
   to classify the result. Do not silently retry, expand cleanup, fix unrelated
   failures, or launch Host.exe, remote jobs or hardware.

4. **Open human review.** Invoke `shared_review_changes`; follow its repository
   selection and side-by-side diff workflow. Confirm the reviewed repository
   matches the checked firmware checkout. Include staged and untracked task
   files in the review scope; ordinary `git diff` omits new files.
   If the review tool cannot display them, show their full contents explicitly.
   Ask for the user's review decision with `ask_user`. Rejection, cancellation
   or no response leaves the changes uncommitted. Do not equate opening an
   editor with approval or claim its tabs appeared without evidence.

5. **Request publishing permission.** After review approval, read the
   applicable Git safety instructions. Display the complete unstaged/staged
   diff and status, plus full new-file contents intended for this commit.
   Identify the exact task files, commit message, remote and destination branch.
   Disclose any earlier unpushed commits that the push would also publish.
   Ask explicitly: **"Commit & push these changes?"** Review approval or
   approval to create this skill does not authorize either operation.
   A commit-only request does not authorize a push.

6. **Publish only when explicitly authorized.** Stage only approved changes;
   never use blanket staging or include unrelated pre-staged changes. Check
   the complete staged diff matches approval before committing. Apply required
   commit trailers. Verify commit identity/content, then push only to the
   confirmed destination if push was authorized. Verify the remote branch
   points to the intended commit. Report commit and push outcomes separately;
   on failure, stop without force-push, reset, amend or automatic retry.

7. **Invalidate stale approval.** If sources, build inputs, configuration,
   checkout/HEAD or reviewed diff change, stop publication and repeat affected
   build/review/authorization steps. Report the scope actually built; a single
   module build does not validate all consumers of shared code.

## Manual Bash workflow

Run the examples from the current CCSystem clone root, using `pwsh.exe`
from Bash on the Windows build machine. Replace the module and configuration
with the confirmed target. Follow the build skill's preflight and output checks.

```bash
pwsh.exe -NoProfile -Command '$ErrorActionPreference = "Stop"; Set-Location -LiteralPath (& ".\.github\scripts\Resolve-CCSystemPath.ps1" -Firmware); & ".\BMC\.vscode\BmcModuleTask.ps1" -Action BuildModuleConfiguration -WorkspaceFolder (Resolve-Path ".\BMC").Path -Module BMC_template -Configuration Release; exit $LASTEXITCODE'
```

Runs BMC's existing incremental build task and propagates its exit status.
This is not an EC/TPM build command.

```bash
firmware=$(pwsh.exe -NoProfile -File '.\.github\scripts\Resolve-CCSystemPath.ps1' -Firmware) || exit 1
firmware=${firmware%$'\r'}
git -C "$firmware" status --short
git -C "$firmware" --no-pager diff
git -C "$firmware" --no-pager diff --staged
```

Lists pending files and displays both diff layers. Read new files separately.
Use `shared_review_changes`' manual workflow for side-by-side VS Code review.
Only after explicit publishing approval, run the reviewed, exact-file
`git add`, `git commit` and destination-specific `git push` commands individually.

## Notes / approval

- This skill coordinates existing skills; it does not create missing EC/TPM
  build tooling or authorize broader artifact deletion.
- A build cannot establish runtime behavior, emulator readiness or scenario PASS.
- Keep the working tree for review if any gate is declined or blocked.
- Never commit parent-repository submodule pointers or publish to the
  marketplace as an incidental part of this firmware workflow.
