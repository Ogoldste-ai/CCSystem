---
name: local-nuvo-win2-bmc-build
description: Use when asked to build or clean and build an ec_accurev_git BMC module on nuvo-win2 over SSH.
---

# Build BMC modules on nuvo-win2

Trigger phrase: "build BMC on nuvo-win2"

## Purpose

Use the existing Windows checkout selected via `NUVO_WIN2_EC_ACCUREV_GIT_REPO`
and its `BMC\.vscode\BmcModuleTask.ps1`, the same entry point as the VS Code
BMC build task. It loads `BmcModuleUtilities.ps1` itself. Do not copy or
replace either script, invoke the helper or MSBuild directly, run `Host.exe`,
or start hardware tests or an emulator.

## Assistant workflow

1. **Confirm the target.** Resolve the saved `nuvo-win2` SSH alias and use its
   existing key with `BatchMode=yes`, strict host-key checking, and a connect
   timeout. Follow [checkout path settings](../../instructions/checkout-paths.md)
   to resolve the remote account (`whoami.exe`) and checkout path. Confirm branch,
   SHA, and Git status. Read the remote `BMC\AGENTS.md`. Do not fetch, switch,
   or sync the checkout; confirm any revision mismatch or unexpected edits
   with the user. Confirm the requested module under `BMC\Modules`, its
   solution, and the targets selected by the requested `Win32` configuration.
   `Release`, `A35_Release`, `M7_Release`, `MCU_Release`, and `CPTRA_Release`
   are supported only where the solution defines them. Check for a competing
   build or a running Host from that module before acting. Record the selected
   outputs' sizes and modification times, or note that they are missing.
2. **Build incrementally by default.** Show the exact remote command. Run
   `BmcModuleTask.ps1 -Action BuildModuleConfiguration` for the confirmed
   module and configuration with `-WorkspaceFolder` set to the absolute
   remote `BMC` path. Use `powershell.exe -NoProfile -NonInteractive -File`
   and the absolute script path rather than relying on `cd &&` in the
   remote default shell. Split preflight checks into short, read-only SSH
   calls rather than combining them into a large `-EncodedCommand`.

   If the build reports a missing MSVC toolset, check all Visual Studio
   installations, not just `vswhere -latest`. The task can select MSBuild 18
   while a separate Visual Studio 2022 installation provides `v143`. Seeing
   only `v145` in the newest installation is not a reason to block the
   build or retarget the projects.
3. **Clean only with explicit approval.** For clean-and-build, read
   `Clear-ModuleArtifacts` in the remote helper and show the exact existing
   paths and commands before asking for deletion approval. The task covers
   module-local `host\Debug`, `host\Release`, each `core_*` project's
   `Debug`, `Release`, and `objs.txt`/`OBJS.txt`, module-root
   `objs.txt`/`OBJS.txt`, and `rust_lib\target`. Check contents, including
   hidden and ignored files. Stop for tracked files, unexpected contents,
   links/junctions, paths outside the module, or changed scope. Recheck
   before deletion. Leave `.vs`, module-root `Debug`/`Release`, other modules,
   and shared outputs alone. Warn that the previous binaries won't be
   restored if the rebuild fails.

   For an approved `ClearArtifacts` → build, run `ClearArtifacts` once.
   Verify exit `0`, absence of every approved target, and unchanged Git
   status before building. The task can suppress removal errors; its
   `Removed` count can also count `objs.txt` and `OBJS.txt` as two names for
   the same file. `A35_Release` forces this cleanup internally, so it
   requires the same up-front approval; don't add a second clean.
4. **Capture and verify.** Keep one SSH operation attached at a time with
   a bounded wait. Save each operation's full stdout, stderr, and actual
   exit status separately. PowerShell may put CLIXML information/progress
   on stderr; distinguish those records from errors. If SSH times out or
   drops after dispatch, inspect the remote process and logs before any
   retry; local disconnect is not proof the build stopped. Recheck Git
   status and SHA after the build.

   A full pass requires exit `0`, `Build Complete`, and nonempty outputs
   for every selected target, rebuilt or explicitly confirmed up to date.
   Compare pre/post artifact metadata with the build log. A path printed by
   MSBuild or a timestamp on a failed link is not proof.

## Legacy `objs.txt` diagnostics

Ignore `Could Not Find ...\objs.txt` from the pre-build delete. An `objs.txt`
linker response file is not a deliverable. A nonzero status is non-blocking
only if every failure in the full logs follows from a missing `objs.txt`
(such as `cannot find @..\objs.txt`), for Host or Core. Count missing
`.elf`, `collect2`, and `MSB3073` as follow-ons only if the log ties them to
that link failure. Independent or unexplained errors still block.

Keep the actual exit status. Report missing, stale, or unverified outputs
separately; `objs.txt`-only is not a full pass or proof of test readiness.
Do not recreate the file by hand or automatically clean and retry because of
this diagnostic. An approved clean rebuild is a separate action when fresh
outputs are needed.

## Manual bash workflow

```bash
ssh -T -o BatchMode=yes -o StrictHostKeyChecking=yes -o ConnectTimeout=10 nuvo-win2 -- 'whoami.exe'
```

Confirms the remote account. Resolve `NUVO_WIN2_EC_ACCUREV_GIT_REPO` as above
and replace `REMOTE_REPO` below with the verified absolute path without a
trailing separator. Complete the read-only checkout and solution checks before building.

```bash
logs=$(mktemp -d) || exit 1
rc=0
ssh -T -o BatchMode=yes -o StrictHostKeyChecking=yes -o ConnectTimeout=10 \
  -o ServerAliveInterval=15 -o ServerAliveCountMax=2 nuvo-win2 -- \
  'powershell.exe -NoProfile -NonInteractive -File "REMOTE_REPO\BMC\.vscode\BmcModuleTask.ps1" -Action BuildModuleConfiguration -WorkspaceFolder "REMOTE_REPO\BMC" -Module BMC_template -Configuration M7_Release' \
  >"$logs/build.stdout.txt" 2>"$logs/build.stderr.txt" || rc=$?
printf '%s\n' "$rc" >"$logs/build.exit.txt"
printf 'SSH exit=%s; logs=%s\n' "$rc" "$logs"
```

Runs the existing `BMC_template` `M7_Release|Win32` task once, saves both
streams in a new log directory, and records the SSH exit status. Verify both
outputs under `BMC\Modules\BMC_template`:

- `core_m7\Release\core_m7.bin` (`core_m7`: `Release|Win32`).
- `host\Debug\Host.exe` (`host`: `M7_DEBUG_SVB|Win32`). Other configurations
  write to the same path; an existing executable alone does not prove it
  was built for M7.

For an approved clean-and-build only, run the following **before** the build
for the same module. Save its streams and exit code separately and verify
that the approved paths are gone before running the build command above.

```bash
ssh -T -o BatchMode=yes -o StrictHostKeyChecking=yes -o ConnectTimeout=10 nuvo-win2 -- \
  'powershell.exe -NoProfile -NonInteractive -File "REMOTE_REPO\BMC\.vscode\BmcModuleTask.ps1" -Action ClearArtifacts -WorkspaceFolder "REMOTE_REPO\BMC" -Module BMC_template'
```

Clears the reviewed module-wide artifacts, not just the M7 outputs, without
deleting `.vs` or starting a build.

## Notes / approval

- For Booter `Release|Win32`, verify `host\Debug\Host.exe` (the Host project
  maps to `DEBUG_SVB|Win32`), the `core_a35`, `core_m7`, `core_mcu_riscv`, and
  `core_cptra_riscv` `.bin` files in their respective `Release` directories,
  and `rust_lib\target\riscv32imc-unknown-none-elf\release\librust_lib.a`.
- On `nuvo-win2`, an incremental Booter build exited `1` on missing
  `objs.txt` in the A35, MCU, and CPTRA link steps. The MCU and CPTRA images
  were missing and the existing A35 image was unverified. An explicitly
  approved clean rebuild exited `0` and produced all six fresh outputs
  without changing Git status. Build success does not establish test success.
