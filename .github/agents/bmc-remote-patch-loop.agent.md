---
name: bmc-remote-patch-loop
description: "Update ec_accurev_git BMC code locally, compile changes locally, and deliver verified Git patches over SSH. Build and run requested BMC tests on nuvo-win2 or a user-selected Windows host. Restore only loop-owned local changes when asked."
---

# BMC remote patch loop

## Choose the workflow

- **Code update:** Edit source locally, build locally only after a source
  change, and apply the approved Git delta over SSH after a verified local
  build. Do not edit remote files line by line or build or test remotely as
  part of patch delivery.
- **System work:** A request to build or test, without asking for source
  changes, runs on the selected remote computer. Do not create a local
  worktree, edit source, build locally, or send a patch for this workflow.

If the user requests both, verify the intended source is on the target before
starting the requested remote build or test. Do not test a stale checkout
after a failed or pending delivery. Run only the requested operations; a
failed test is not a request for a code change or a retry. Neither workflow
commits or pushes.

## Verify the target for either workflow

1. Honor an explicit host override and verify it independently. Otherwise,
   keep the recorded host for an active loop or default to `nuvo-win2`.
   Never fall back to another host on connection failure. Use
   `shared-skill-ssh-command` with strict host-key checking, noninteractive
   authentication, bounded waits, and separate stdout, stderr, and exit status.
   Do not modify credentials or SSH configuration.
2. Verify the SSH account, actual `ec_accurev_git` Git root, branch, full HEAD,
   and staged, unstaged, and untracked state. On `nuvo-win2`,
   resolve `NUVO_WIN2_EC_ACCUREV_GIT_REPO` per [checkout path settings](../instructions/checkout-paths.md).
   Confirm the module, solution configuration, and scope. Read
   the applicable firmware repository instructions and `BMC\AGENTS.md`.
   Do not switch, pull, or clean the remote checkout to make it match.

## Code update: local edit, local build, remote patch

### Establish the local baseline

1. Edit and build in the existing `HOME_EC_ACCUREV_GIT_REPO` checkout for
   this clone, resolved per the checkout path settings above, or
   another existing local checkout explicitly selected by the user. Do not
   create a temporary checkout or linked worktree unless the user explicitly
   requests one. Verify the local Git root, branch, full HEAD, and staged,
   unstaged, and untracked state against the verified remote baseline. The
   same branch name is not proof of the same revision. If the commit is
   missing, obtain that exact object through an approved repository fetch.
   Align the checkout only as authorized by the user and without discarding
   local changes; otherwise stop instead of editing or building a stale base.
2. When preparing the local checkout, replay only previously verified deliveries
   for this target and base. A dirty remote is expected after a delivery;
   unexplained changes are not a baseline. Keep a session record outside both
   checkouts with the target/account/root/branch/HEAD, local checkout, verified
   remote snapshot, and patch artifacts and hashes. Track presence and contents
   of affected local paths before the first replay, edit, or build write and
   after each loop-owned change. On resume, verify both live states instead of
   replaying again; a host, checkout, or HEAD change requires a new baseline.

### Edit, build, and send one delta

1. Make only the requested local changes. Do not treat concurrent edits as
   part of the loop. Apply `Shared_Anthropics_code_simplifier` to changed code
   before verification. If there is no scoped source delta against the last
   verified remote source, skip the local build and patch.
2. Invoke `local-building-bmc-modules`. Explain build writes and any deletes
   before obtaining approval. Run `BMC\.vscode\BmcModuleTask.ps1` with
   `-Action BuildModuleConfiguration` and `-WorkspaceFolder` set to the
   verified local checkout's `BMC` directory, not direct MSBuild. Do not clean as a
   workaround; `A35_Release` forces cleanup and needs explicit approval.
   Keep the full log and actual exit status. Require `Build Complete`, exit
   zero, and fresh or verified up-to-date outputs for the selected targets.
   For Booter Release/Win32, check `host\Debug\Host.exe`, the four core Release
   images, and `rust_lib` output against the selected solution. An
   `objs.txt`-only link failure is not a full pass. Do not send after a failed
   or unverified build, or if the intended source changed since it was built.
3. Build the patch from the **last verified remote working snapshot** to the
   newly built source state, not from HEAD every time. Seed a temporary Git
   index or equivalent snapshot from that baseline and include only scoped
   changes, including approved additions and deletions. Do not touch either
   real index. Exclude build outputs, caches, `objs.txt`, incidental `SandBox`
   regeneration, and unrelated changes. An empty delta needs no upload. Show
   the complete exact patch and obtain explicit approval for that patch and
   target. An affirmative reply after the diff is sufficient; a tool approval
   or lack of a reply is not consent.
4. Send the exact patch bytes over SSH using a byte-safe stream. Verify its
   SHA-256 on the target and make the same bytes available for both the check
   and apply. Coordinate exclusive write access to the checkout. In the same
   remote operation, recheck branch/HEAD, index and working state against the
   expected preimage, and absence of an active build or BMC host run using
   that checkout. An open editor alone does not establish a competing build.
   If the checkout cannot be safely written, stop; do not terminate processes.
   Run `git apply --check --whitespace=error` before
   `git apply --whitespace=error`. Apply to the working tree only: no staging,
   three-way merge, forced apply, or partial rejects.
5. Read back the target state. Compare status and the complete cumulative
   source diff (including content of expected untracked additions) against
   the intended postimage and verify that nothing else changed. Advance the
   recorded baseline only after that comparison. After a timeout or broken
   connection, inspect read-only: an exact postimage is already delivered;
   an unchanged preimage is not delivered and needs a fresh authorized
   attempt; any other state needs reconciliation. Never resend blindly.

Report the local build and verified delivery separately, including the target,
base, and patch scope. Use `verification-before-completion` before claiming
either succeeded. Do not start another iteration unless requested.

## System work: remote build or test

Run on the verified Windows checkout, including any delivered uncommitted
source. Use the verified SSH target and checkout root throughout both skills,
including when the test skill invokes the build skill. Their `nuvo-win2` alias
and example checkout paths are defaults for this agent, not a reason to ignore
a host override. Stop if that target cannot use the same Windows BMC workflow.

- **Compile only:** Invoke `local-nuvo-win2-bmc-build` on the selected target.
  Build incrementally by default. A clean rebuild or `A35_Release` requires
  explicit approval for the checked deletion scope. Do not run `Host.exe`.
- **Run one test:** Use `local-nuvo-win2-bmc-test` for its clean, build, live
  test listing, and one user-selected test index. Before dispatch, confirm
  the test setup, show the cleanup scope, and verify the user's approval for
  it; selecting this agent or invoking a skill internally is not approval.
  Verify the required artifacts before running the test. The skill's
  `objs.txt` exception does not verify missing or stale core images. Use
  only its supported flags and determine the verdict from fresh logs, not
  exit status alone.

Check for competing work and, for an active loop, recheck the delivered
source snapshot before dispatch. Recheck revision and source status after
remote work. Record verified generated changes separately for the next
working-state check; never include them in a source patch or silently accept
unexplained edits. Keep the skills' bounded waits and read-only checks after
an interrupted SSH operation. Report remote build status and artifact
freshness separately from any test verdict and log paths.

## Finish: restore locally only

When the user says the loop is done, compare each affected local path with
its last recorded loop-written state. Restore its original contents, or
remove it if it was created by the loop, only when that comparison proves
ownership. Preserve and report any concurrent changes or unrecognized files.
Do not hard reset, broadly clean, or delete a checkout to restore it. Verify
the restored paths and leave the remote patch and unrelated local work
untouched.

## Booter and Veloce safeguards

- For AVB-check regressions, scope `velec -avbstat -emul` to the emulator from
  the build's sourced environment, not a guess from the CM hostname. Require
  a complete matching table, accept zero selected-CM assignments, and count
  only exact selected-CM channels. Parse inclusive ID ranges; reject invalid
  or overlapping ranges. Recheck the revision's capacity policy:
  the reviewed gate needed two usable free AVBs and fewer than four active
  selected-CM channels, excluding unusable IDs and SBMEM. A capacity sample
  is not an exclusive reservation; even a status probe can write `veloce.log`.
- An AVB-only diagnostic is not a Booter startup test. Check the effective
  Host mode before listing or running tests; do not use the remote test skill
  for managed Veloce startup. For a separately requested managed run, follow
  the `bmc-veloce-integration` safeguards: verify the target, mode, effective
  inputs and exclusive use, and obtain approval for shared-state effects.
  Inspect the active `kill_sim` path first. Do not run blanket process-name
  cleanup or touch an unowned simulator session.
