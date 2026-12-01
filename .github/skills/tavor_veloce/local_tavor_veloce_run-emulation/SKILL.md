---
name: local_tavor_veloce_run-emulation
description: Use when the user requests "run emulation" or Tavor Veloce startup after local_tavor_veloce_source-environment preparation, or asks to inspect a previously attempted launch.
---

# Run emulation

## Purpose

Start Veloce once in the **exact persistent tmux/CSH pane** prepared by
`local_tavor_veloce_source-environment`. A fresh numbered VSIM input prompt
means **CLI ready**, not boot complete, firmware success, or debug access
granted. Leave that pane untouched. Start a separately confirmed OpenOCD
target in a second terminal on the same host and in the same emulation directory.

Trigger phrase: "run emulation"

## Assistant workflow

### 1. Restore first; existing simulator panes are inspection-only

Read `..\AGENTS.md` before acting, including after context loss. Load this
session's single `.copilot\state\tavor_veloce\<session-id>\progress.json`.
Use `skills["local_tavor_veloce_run-emulation"]` and the upstream entries in its `skills` map;
validate the shared document and nested envelopes before using any strings.

**Before invoking local_tavor_veloce_source-environment or sending any CSH probe**, inspect any
saved attempt, including `retired_attempts` retained after invalidation. Use
only read-only tmux identity/capture operations on its recorded alias/socket/
session/pane. Never redirect an old inspection to the newly selected host.
An intent, staged command, attempted send, SSH timeout, or missing acknowledgement
is a possibly live launch, not permission to resend. Preserve its identity,
nonce and dispatch state even when upstream readiness is invalidated.

| Saved/live condition | Action |
|---|---|
| Current fresh VSIM prompt and unchanged owned identity | Revalidate twice read-only; send nothing to that pane. Only an explicitly requested OpenOCD follow-on may use a separate terminal. |
| Busy, startup in progress, uncertain dispatch, stale prompt, missing boundary | Inspect/report only; no CSH probes or automatic retry |
| Pane gone/replaced, returned shell, launch failure, timeout | Save failure/unknown result; preserve diagnostics and remote process |
| No attempt, no retained attempt, new launch explicitly requested | Validate prerequisites below |

Saved success is historical. A retained invalidated attempt may be reported
as an observed old CLI, never as readiness for new host/build selections.
Resolving an old attempt or authorizing another launch is an explicit user
decision; it is not automatic cleanup, re-source, restart, or interrupt.
Check any saved OpenOCD attempt read-only too. An existing or uncertain
OpenOCD dispatch is not permission to create another terminal or start it again.

### 2. Verify prerequisites for a new attempt

Require freshly verified connection and `local_tavor_veloce_active-emulation`
context. Follow the run-lock check and approved removal procedure in
`..\AGENTS.md` before preparing a pane for a new launch.

Require a successful `local_tavor_veloce_source-environment` in that **same**
private tmux pane. If missing, invoke it only after the inspection and lock
checks above. Do not source implicitly in the launch command, create a
replacement pane, use `run-shell`, or run make in a new SSH shell.

Follow local_tavor_veloce_source-environment's live resume checks: compare alias/remote user,
canonical build/emulation paths, socket/session name, session ID/creation time,
pane ID/shell PID; require a live idle tcsh/csh foreground and the exact owner
prompt with an empty input line. Normalize leading login dash/path when
comparing shell executable names. Only then send a fresh nonce-tagged CSH
readiness probe in this pane for `tv_owner`, `tv_ready`, `$ROOT_DIR`, `$cwd`
and accessible allowlisted tools. Require its saved source readiness nonce
and expected paths; a JSON `completed` flag alone is insufficient. A busy or
ambiguous pane receives **no input**. Failure invalidates launch readiness.
Apply `AGENTS.md`'s read-only-client and foreground-interpreter gates: retain
tmux's pane PID, verify the actual original CSH PID/executable/start identity
separately, and allow only positively verified read-only observers. Recheck
clients around snapshots and immediately before literal input and Enter.

Source readiness may come from strict `marked_source` verification or
context-approved `approved_live_revalidation`. The latter retains unknown
historical source exit status and requires its saved approval/context; it
never weakens these fresh resume checks. Existing approved
`session_only_live_revalidation` provenance may be resumed on its original
context after the same live checks. Older envelopes without basis fields
follow the existing resume checks; do not fabricate status or migrate them.
Missing/unapproved readiness invokes source's recovery decision only after
the retained-attempt safety gate; never silently reduce source expectations.

Show remote commands before execution. Use the connection skill's verified
alias/options and separate stdout/stderr/exit status. Wrap controller scripts
explicitly in POSIX `sh -c`; the login shell may be CSH. Quote every argument
as data (POSIX single-quote, embedded apostrophe `'\''`); prevent PowerShell
from expanding remote `$` expressions.

### 3. Read the bundled strap list and ask for a choice

Read [straps-list.md](straps-list.md) for the JTAG and boot choices and example
complete values. It is the user's reference, not evidence that a specific
build implements every setting. Inspect that build's makefiles and launch
scripts **read-only** for the `STRAPS` mapping and revision. Record the
evidence or the user's explicit confirmation of the field layout before
composing a value. Alternatively, the user can supply a complete raw value
without claiming the mapping is verified.

Use `ask_user` to show the compatible values from the reference, with their
JS1/JS2 and boot labels. Let the user pick a complete value, choose supported
JTAG and boot fields separately, or enter a full hexadecimal value. Save each
choice before the next question or operation. Don't infer a default or treat
an unshifted JTAG or boot field as a complete strap value.

- Use the low byte approved for this build; the reference examples assume
  `0x00`. If composing from separate fields, use
  `(JTAG << 12) | (BOOT << 8) | low_byte`.
- Omit reserved values, "Other values", and unsupported or unverified
  routes from the presets. Verify build support for CLTAP/star routes;
  they're unavailable on Tavor-Z1. Don't label `0x06` with a definitive
  JS2 route without build evidence resolving the ambiguity in the reference.
- For custom values, show the decoded fields and stop on unsupported settings.
  Warn about reserved or undefined bits and require an explicitly
  build-approved value before using them. Don't use a strap to override
  lifecycle or debug-access controls. The reference does not establish
  a mapping from JS1/JS2 to tool port numbers or prove debug access.

Normalize the complete hexadecimal string to `0x` plus five lowercase hex
digits. Permit one optional prefix and no spaces, signs or shell syntax.
Range: `0..0x1ffff`. Use the following validation locally, not in the pane:

```python
import re

def normalize_straps(raw):
    if not isinstance(raw, str) or not re.fullmatch(r"(?:0[xX])?[0-9a-fA-F]+", raw):
        raise ValueError("one optional hex prefix and hexadecimal digits only")
    digits = raw[2:] if raw.startswith(("0x", "0X")) else raw
    digits = digits.lstrip("0") or "0"
    if len(digits) > 5 or int(digits, 16) > 0x1ffff:
        raise ValueError("STRAPS must fit 17 bits")
    return f"0x{int(digits, 16):05x}"
```

Show the selected JTAG, boot, and low-byte fields and the resolved command:
`make cli_run STRAPS=<normalized-value> BACKUP=0`. Require explicit confirmation
before staging or sending it. Run `make` from the prepared **CSH prompt**.
Never type it at `VSIM n>`; that prompt is the result to verify.

### 4. Stage once, dispatch once, observe with a deadline

Save intent and a generated attempt nonce before boundary preparation.
Recheck exact owned idle CSH/readiness immediately before staging the boundary
and again before the launch send. Only a standalone **fresh**
`__TV_RUN_BEGIN_<nonce>__` printed by the boundary recipe counts; never an
echoed command. Require its idle owner prompt again before sending make.

Save `staged` after boundary verification; save `attempted` **before the first
launch send-keys**, then send the one literal command and separate Enter.
No commands or keystrokes may be queued after make. On acknowledgement save
`sent`; on any partial/ambiguous dispatch save `uncertain`. Neither local
timeout nor SSH error proves the command was not delivered. **Never resend
an uncertain dispatch**, even if no prompt is visible.

Start a **600-second monotonic deadline immediately before the first launch
send**, not after SSH returns. Every SSH call (including preparation and
inspection) has a local process timeout, normally at most 15 seconds, capped
by the remaining observation time. SSH connection options alone do not bound
a remote call. Terminating a timed-out local SSH client does not authorize
remote cleanup; dispatch may have occurred. Use no unbounded retries.

Inspect unchanged identity and current cursor/screen, not just scrollback.
Require the fresh boundary still present exactly once and current standalone
`VSIM <decimal-number> >` (flexible horizontal whitespace, optional final
newline). Literal brackets are not assumed. Two separated read-only snapshots
must agree on identity/prompt/cursor, with a verified simulator foreground
(`vsim`/`vsimk`). If tmux instead reports make, use read-only process/foreground
group evidence to establish the actual simulator, or remain unverified.
Make foreground alone is neither success nor definitive launch failure.

Reject stale history, command echoes, quoted strings, mid-log text, later
output after a prompt, returned CSH, replaced/dead panes, missing boundary
and SSH failure. A prompt-like line is not enough. The sample below rejects
uncertain evidence conservatively; its `foreground` is a verified executable
basename, not a label inferred from the text. Do not normalize brackets or
strip quote characters to force a match.
If foreground evidence requires a separate process query, bracket that query
with identity-stable read-only snapshots and require unchanged prompt/cursor/
tail and foreground group. Reject a changed snapshot; do not combine old
screen text with a newer simulator process.

```python
def current_prompt(s, identity, nonce):
    if not s["live"] or s["identity"] != identity or s["foreground"] not in ("vsim", "vsimk"):
        return None
    boundary = "__TV_RUN_BEGIN_" + nonce + "__"
    raw_lines = s["history"].splitlines()
    lines = [line.rstrip(" \t") for line in raw_lines]
    if lines.count(boundary) != 1:
        return None
    fresh = raw_lines[lines.index(boundary) + 1:]
    while fresh and not fresh[-1].strip(" \t"):
        fresh.pop()
    rows = s["screen"].splitlines()
    y = s["cursor_y"]
    if not fresh or not 0 <= y < len(rows):
        return None
    row = rows[y].rstrip(" \t")
    if row != fresh[-1].rstrip(" \t") or any(r.strip(" \t") for r in rows[y + 1:]):
        return None
    match = re.fullmatch(r"[ \t]*VSIM[ \t]+([0-9]+)[ \t]*>[ \t]*", row)
    if not match or s["cursor_x"] < len(row) or s["cursor_x"] > len(fresh[-1]):
        return None
    return {"text": row, "number": match[1], "cursor": (y, s["cursor_x"])}

def observe_or_launch(attempt, straps, confirmed, save, call, clock, sleep):
    # Local controller pattern. call is bounded SSH; save atomically writes
    # progress.json, merging this attempt into this skill's verification.
    existing = attempt["dispatch_state"] != "not_started"
    if not existing:
        if not confirmed:
            return {"outcome": "blocked"}
        command = "make cli_run STRAPS=" + normalize_straps(straps) + " BACKUP=0"
        attempt["dispatch_state"] = "intent"
        save(attempt)
        try:
            prepared = call("prepare", 15, nonce=attempt["nonce"])
        except (OSError, TimeoutError):
            attempt["dispatch_state"] = "uncertain"
            save(attempt)
            return {"outcome": "uncertain"}
        if not prepared["idle_verified"] or not prepared["boundary_verified"]:
            return {"outcome": "blocked"}
        attempt["dispatch_state"] = "staged"
        save(attempt)
        attempt["dispatch_state"] = "attempted"
        save(attempt)
        deadline = clock() + 600
        try:
            call("dispatch", min(15, deadline - clock()), command=command)
        except (OSError, TimeoutError):
            attempt["dispatch_state"] = "uncertain"
            save(attempt)
            return {"outcome": "uncertain"}
        attempt["dispatch_state"] = "sent"
        save(attempt)
    else:
        # Reentry is one read-only observation pair, not a renewed startup wait.
        deadline = clock() + 30
    previous = None
    while clock() < deadline:
        remaining = deadline - clock()
        try:
            s = call("inspect", min(15, remaining))
        except (OSError, TimeoutError):
            return {"outcome": "failed"}
        if clock() >= deadline:
            break
        if not s["live"] or s["identity"] != attempt["identity"]:
            return {"outcome": "failed"}
        foreground = s["foreground"].lstrip("-").split("/")[-1]
        if foreground in ("tcsh", "csh"):
            return {"outcome": "failed"}
        observed = current_prompt(s, attempt["identity"], attempt["nonce"])
        if observed is not None and observed == previous:
            return {"outcome": "ready", "prompt": observed}
        if existing and previous is not None:
            return {"outcome": "inspection_only"}
        previous = observed
        if existing and observed is None:
            return {"outcome": "inspection_only"}
        sleep(min(1, max(0, deadline - clock())))
    return {"outcome": "inspection_only" if existing else "timeout"}
```

The callback contract is mandatory, not a shortcut around prerequisite checks:
`prepare` performs fresh upstream/source checks and the boundary recipe,
then verifies idle identity again; `dispatch` repeats the idle/identity
read-only check immediately before the send recipe. A failed dispatch gate
raises `OSError` without sending, leaving attempted delivery conservatively
uncertain. `inspect` runs only the read-only recipe and checks identity
before and after capture. If state changes during capture, reject it.
`identity` includes alias, remote user, socket name, session ID/creation time,
pane ID and shell PID; also compare selected cwd/owner context in the adapters.
The source readiness nonce and owner marker are validated in `prepare`, not
re-probed once a possible emulator owns the pane.

`save` reloads the latest shared `progress.json` under exclusive writer
ownership and merges the attempt into `skills["local_tavor_veloce_run-emulation"].verification`;
it preserves all other entries and fields, applies dependent updates in the
same atomic replacement, and updates both entry/shared timestamps.
`save` failures propagate and stop all further operations. Translate outcomes
to the envelope and save: ready → `completed` / `vsim_ready`, prompt number/
text and UTC `verified_at`; timeout/error → `failed` with concise error and
no readiness; inspection_only/uncertain → retain unresolved attempt, no new
readiness. Do not overwrite dispatch provenance with a timeout label.
Save UTC dispatch time as well as local monotonic budget information.
Across process/context restart monotonic origins cannot be trusted: reentry
uses only bounded read-only inspection, never a new 600-second launch budget.
Confirmed fresh fatal startup output is failure; ambiguous warnings remain
unverified. All non-success paths preserve the remote process untouched.

### 5. Start OpenOCD in a separate terminal

Proceed only after a fresh, verified `VSIM n>` in the current run's original
pane. A retired or unverified launch cannot be used. On an already-ready
resume, this follow-on needs an explicit request; never relaunch Veloce.
If the user declines OpenOCD, report CLI readiness alone.

1. Read the selected build's `../scripts/open_ocd.csh` and ask the user to
   choose a supported argument using `ask_user`: `mcu`, `cc`, `lcc`, `m7`,
   `mcu_tap`, or `cc_tap`. Validate against that list; no default or arbitrary
   shell input. Save the choice before checking its configuration **read-only**.
   Verify that the build and selected straps support the target, access is
   authorized, and no conflicting OpenOCD instance is active. If compatibility
   or startup side effects are unknown, stop before dispatch. Show
   `../scripts/open_ocd.csh <selected-target>` with the actual argument, host,
   and working directory, and obtain explicit confirmation before creating
   the second terminal.
2. On the same verified SSH alias/account, create a **new private tmux
   socket/session and CSH pane** in the exact canonical `emu_*` directory.
   Use the source skill's terminal-creation and marked-source recipes with
   a new name and nonce. Save the intended name before creation and the
   verified terminal identity before input. In the new pane run
   `source ../scripts/local_env`; verify status, tools, root, and directory
   with those same checks. Do not invoke the source skill as a new primary
   preparation or change its checkpoint. On failure, leave both terminals
   untouched and report that OpenOCD wasn't started.
3. Revalidate the original prompt **read-only** and recheck the new pane's
   idle CSH identity and client ownership immediately before dispatch.
   Record `attempted` before the single literal command and separate Enter.
   Record `sent` on acknowledgement or `uncertain` on partial delivery or
   timeout. This is the final command in that pane. Require fresh startup
   evidence for that target in the new terminal; acknowledgement alone is
   not startup. Use bounded read-only observation and report verified,
   failed, or unknown. No simulator input, debugger commands, access
   overrides, or automatic retries. If creation or dispatch is uncertain,
   inspect only the recorded identity; do not create a replacement.
4. On a new dispatch, once the second terminal is verified and no further
   input is needed, try once to open a separate Windows Terminal window
   with read-only `tmux attach -r`, if available. Always print its exact
   read-only attach command if the terminal identity is verified. On resume,
   print it without opening another window. Viewer failure is not an
   OpenOCD failure.

### 6. Checkpoint and report

`skills["local_tavor_veloce_run-emulation"]` in the session's `progress.json` uses the existing
skill envelope. Follow the shared whole-file atomic save rule, preserving
other entries; do not write an independent skill file. Fields below are
relative to this entry.

- `selection`: alias, remote user, build root/name/path, emulation name/path,
  source terminal identity/readiness nonce, mode (chooser/custom), mapping
  status/evidence or confirmation, revision/support evidence, debug and boot
  values/labels, low byte, raw input, normalized straps, reserved/compatibility
  acknowledgements, `backup: 0`, and final-command confirmation. Unknown is null.
- `verification`: exact source/terminal identity, attempt nonce, dispatch
  state, dispatch UTC time, last observation time, observed prompt/number,
  `verified_at`, and `retired_attempts`. No raw transcript or environment.
- Save the OpenOCD choice and explicit approval under `selection.openocd`
  and its planned name, independent terminal identity and source result,
  dispatch state, viewer attempt, and startup outcome under
  `verification.openocd`. Bind both to the current launch identity and nonce.
  Preserve the OpenOCD record with that launch under `retired_attempts` when
  invalidating it. Don't overwrite `vsim_ready` to represent an OpenOCD result.
- Save after every choice, before any remote operation that can send input,
  after each dispatch transition, and on every outcome. A clean initialization
  is `not_started`, all unknown selections/verification null; BACKUP=0 is a
  command requirement, not a fabricated user selection.
- Changes/failures of host, build, emulation or source readiness invalidate
  launch readiness transitively. Before clearing, report and preserve the
  old terminal/attempt under `verification.retired_attempts`, with original
  context, nonce and dispatch state. Never erase the only evidence of a
  possibly live emulator, including on repeated invalidations.

Report selected straps/command, host/build/emulation, exact pane identity,
CLI-ready observation or honest failure/uncertainty, separate OpenOCD outcome,
and checkpoint path. At readiness **send nothing else to the simulator
pane**, not even Enter or a CSH verification probe.

### Required terminal handoff

At the end of every **CLI-ready** run report, including an already-ready
read-only resume, automatically print the exact copy/paste-ready attach
command in a PowerShell code block. Do not wait for the user to ask or offer
to provide it later. Construct it from the validated saved alias, socket and
session actually used, not examples, stale context or these placeholders:

```powershell
ssh -t <verified-alias> "tmux -L <verified-socket> attach -r -t <verified-session>"
```

Substitute the real validated values before displaying it. The group creates
the socket and session with the same generated name; retained source/run
identity determines the target, never another session with a familiar name.
Say **read-only** and include: detach without stopping emulation by pressing
**Ctrl+B**, releasing, then **D**. If the original session is gone/replaced,
report that honestly, not a working attach command copied from history.
Printing the simulator attach command does not authorize the assistant to
attach to that session, send input, or change its tmux settings. CLI ready
remains distinct from boot complete.

## Manual workflow

These are **remote POSIX controller-shell recipes**, executed through bounded
SSH, not local PowerShell commands. Set verified `name`, `pane`, `expected`,
`idle`, and generated alphanumeric/hyphen `nonce` as safely quoted arguments.
`expected` is exactly the six-field metadata string used in the staging/
dispatch gates (session ID, creation time, pane ID, shell PID, current CSH
command and path), not the expanded inspection record; `idle` is the source
owner prompt without its trailing space. Fresh source checks must already
have passed.
Define the common `check_clients` function from `AGENTS.md` before these
recipes, and apply its foreground-interpreter/empty-input checks as well.

### Inspect without sending

```sh
set -eu
check_clients
printf '__TV_SNAPSHOT_%s_META_BEFORE__\n' "$nonce"
tmux -L "$name" display-message -p -t "$pane" '#{session_id}|#{session_created}|#{pane_id}|#{pane_pid}|#{pane_current_command}|#{pane_current_path}|#{pane_dead}|#{cursor_x}|#{cursor_y}'
printf '__TV_SNAPSHOT_%s_HISTORY__\n' "$nonce"
tmux -L "$name" capture-pane -p -J -S - -t "$pane"
printf '__TV_SNAPSHOT_%s_SCREEN__\n' "$nonce"
tmux -L "$name" capture-pane -p -t "$pane"
check_clients
printf '__TV_SNAPSHOT_%s_META_AFTER__\n' "$nonce"
tmux -L "$name" display-message -p -t "$pane" '#{session_id}|#{session_created}|#{pane_id}|#{pane_pid}|#{pane_current_command}|#{pane_current_path}|#{pane_dead}|#{cursor_x}|#{cursor_y}'
printf '__TV_SNAPSHOT_%s_END__\n' "$nonce"
```

First capture is joined history (boundary/fresh tail); second is the current
screen without `-J` (cursor coordinates). Parse separately from metadata.
The nonce-framed sections distinguish variable-length captures from metadata;
require every standalone frame marker exactly once and in the shown order,
and exit status zero before using any partial output. Never treat frame
markers inside captured text as valid duplicates.
tmux 2.7 right-pads captures; strip only horizontal right padding when matching
markers. Require matching metadata before/after; never use an old cursor
position against a newer screen. Refuse wrapped/truncated prompt ambiguity.
Use the untrimmed joined history tail to bound a prompt's cursor: an unjoined
screen can omit the legitimate trailing prompt space. Preserve that raw tail
while trimming only for line comparison, as `current_prompt` does above.
No `attach`, process replacement, interrupt, restart, or new server is used.

### Stage the fresh boundary in an already verified idle CSH

```sh
set -eu
check_clients
actual=$(tmux -L "$name" display-message -p -t "$pane" '#{session_id}|#{session_created}|#{pane_id}|#{pane_pid}|#{pane_current_command}|#{pane_current_path}')
test "$actual" = "$expected"
before=$(tmux -L "$name" display-message -p -t "$pane" '#{session_id}|#{session_created}|#{pane_id}|#{pane_pid}|#{pane_current_command}|#{pane_current_path}|#{pane_dead}|#{cursor_x}|#{cursor_y}')
screen=$(tmux -L "$name" capture-pane -p -t "$pane")
check_clients
after=$(tmux -L "$name" display-message -p -t "$pane" '#{session_id}|#{session_created}|#{pane_id}|#{pane_pid}|#{pane_current_command}|#{pane_current_path}|#{pane_dead}|#{cursor_x}|#{cursor_y}')
test "$before" = "$after"
tail=$(printf '%s\n' "$screen" | sed 's/[[:blank:]]*$//' | sed '/^$/d' | tail -n 1)
test "$tail" = "$idle"
check_clients
tmux -L "$name" send-keys -t "$pane" -l -- "echo \"__TV_RUN_BEGIN_${nonce}__\""
check_clients
tmux -L "$name" send-keys -t "$pane" Enter
```

Inspect until the standalone boundary and the same idle owner prompt are
visible; bound this preparation separately to 30 seconds. On any failure or
ambiguity stop, retain intent and inspect read-only. Checkpoint `staged` only
after verification. This boundary operation is not make and is never replayed
automatically after an uncertain send.

### Dispatch the confirmed launch once

```sh
set -eu
check_clients
actual=$(tmux -L "$name" display-message -p -t "$pane" '#{session_id}|#{session_created}|#{pane_id}|#{pane_pid}|#{pane_current_command}|#{pane_current_path}')
test "$actual" = "$expected"
before=$(tmux -L "$name" display-message -p -t "$pane" '#{session_id}|#{session_created}|#{pane_id}|#{pane_pid}|#{pane_current_command}|#{pane_current_path}|#{pane_dead}|#{cursor_x}|#{cursor_y}')
screen=$(tmux -L "$name" capture-pane -p -t "$pane")
check_clients
after=$(tmux -L "$name" display-message -p -t "$pane" '#{session_id}|#{session_created}|#{pane_id}|#{pane_pid}|#{pane_current_command}|#{pane_current_path}|#{pane_dead}|#{cursor_x}|#{cursor_y}')
test "$before" = "$after"
tail=$(printf '%s\n' "$screen" | sed 's/[[:blank:]]*$//' | sed '/^$/d' | tail -n 1)
test "$tail" = "$idle"
check_clients
tmux -L "$name" send-keys -t "$pane" -l -- "$command"
check_clients
tmux -L "$name" send-keys -t "$pane" Enter
```

`command` is constructed **only** by validated normalization above as
`make cli_run STRAPS=0x<five-lowercase-hex-digits> BACKUP=0`; never interpolate
raw user input. Persist `attempted` and start the monotonic deadline before
this recipe. A failed literal send must stop before Enter (`set -eu`).
A failed capture stops at its standalone assignment; do not hide tmux's exit
status inside a POSIX pipeline whose final filter could succeed.
A failed Enter/transport acknowledgement leaves uncertain delivery and must
not trigger a resend. Poll only the read-only inspection recipe afterward.

## Notes / approval

Creating/testing this instruction-only skill is **not** permission to SSH,
source the real environment, run Veloce, or start OpenOCD. Execution requires
the user to invoke this step and confirm each selected command. Do not change
Xwave, open Visualizer, enter a VSIM command, interrupt, clean up or retry a
remote process automatically. A stable rendered prompt plus foreground
evidence is an operational heuristic, not cryptographic proof: deliberately
spoofed simulator output cannot be distinguished from a genuine prompt by
terminal text alone. If evidence is ambiguous, report unknown, not success.
tmux send/capture operations are not atomic against an outside typist:
if another client may control the pane, stop for exclusive ownership rather
than claiming the check/send race is eliminated.
