---
name: local_tavor_veloce_check-cm-availability
description: Use when checking whether a selected Veloce cm<N> has capacity before make cli_run, or interpreting velec -avbstat output.
---

# Check CM availability

## Purpose

Check AVB and ComodChannel capacity for any selected `cm<N>` before
`make cli_run`. The same checks apply to `JK33M0` and `JA83T0`. The result
is a snapshot, not a reservation or permission to launch.

Trigger phrase: "check CM availability"

## Assistant workflow

1. Read `..\AGENTS.md` and restore this session's shared `progress.json`.
   Confirm the chosen CM, its exact hostname in the `ComodChannel` format,
   the canonical `emu_no*` directory, and the target `Emulator` ID from the
   selected setup or the operator. Do not restrict the check to `cm5` and
   `cm6`, or infer an emulator from active rows: an idle CM may have none.
2. Obtain fresh `velec -avbstat` output from that directory in the same
   `csh`/`tcsh` shell that successfully sourced `../scripts/local_env`.
   Before sending input, apply the group's terminal ownership and
   retained-attempt checks. Use only a verified idle sourced shell;
   never send shell commands to an active or uncertain simulator pane.
   Show the command and check its exit status. If no such shell is available,
   provide the manual steps below and use the operator's fresh report
   rather than preparing or re-sourcing a pane.
3. Use only the complete block for the confirmed `Emulator` ID. Evaluate
   both checks; the overall `Status :- Emulator is in use.` does not mean
   all capacity is occupied.

| Check | Requirement for another run |
| --- | --- |
| Emulator `AVBIds` | At least **2 distinct usable free IDs** out of `0..15`. Count IDs in unassigned rows (`SessionId`, `UserName`, and `ComodChannel` are `-`). Exclude known unusable IDs, `SBMEMIds`, and IDs from other emulators. |
| Selected CM `ComodChannel` | **Fewer than 4 active user assignments** on the exact hostname in `ComodChannel(HostName:PCISlotId)`. Count occupied assignments, not distinct usernames, and ignore other hosts. No active rows means zero only in a complete report for the confirmed emulator and CM. |

Report the emulator, CM, free AVB IDs, active CM assignment count, and
verdict. **Available** means both checks pass. **Blocked** means either
check fails. **Unknown** means the target is unconfirmed or the command
failed or yielded incomplete or ambiguous evidence, including uncertainty
about whether an unassigned AVB is usable. **Do not launch on the selected CM
if blocked or unknown.**

Example: with `JK33M0` AVBs `6,7,12,13` free, `cm5` at 3 assignments and
`cm6` at 2, both CMs pass the capacity check for that snapshot.

### Save and resume

Use `skills["local_tavor_veloce_check-cm-availability"]` in the single
`.copilot\state\tavor_veloce\<session-id>\progress.json`. Save the selected CM
and known hostname, emulator, and emulation path under `selection` as they
are established. Save the check time, command status, free IDs, CM count,
and verdict under `verification`, not the transcript or usernames.
Use `completed` for a verified availability or blocker and `failed` with
`last_error` for unknown. Save each change atomically per `..\AGENTS.md`.
A host, emulator, build, directory, or source change invalidates the result.
On resume or before another launch, check again even if nothing changed.

## Manual workflow

On the selected CM, use an idle `csh` or `tcsh` shell. Substitute the
confirmed directory and stop if `cd` fails:

```csh
cd /path/to/selected/emu_nopci
```

In that directory, prepare the Veloce environment if not already sourced.
Stop on a nonzero status, a setup error, or an unexpected directory change:

```csh
source ../scripts/local_env
echo $status
```

In the same shell, print the availability report and read the command status
immediately. Apply the two checks above to the confirmed target:

```csh
velec -avbstat
echo $status
```

## Notes / approval

This skill only checks and reports status. Do not run `make cli_run`,
switch machines, remove locks, or interrupt another session as part of
this check. Any later launch still needs its separate confirmation.
