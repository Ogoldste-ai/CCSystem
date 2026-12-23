---
name: local-nuvo-win2-bmc-test
description: Use when the user wants to clean, build and run one ec_accurev_git BMC module host test by index with host.exe on nuvo-win2 over SSH.
---

# Run one BMC module test on nuvo-win2

Remote version of `local-running-bmc-module-test`. Same flow, executed over
SSH in the checkout verified by `local-nuvo-win2-bmc-build` using
`NUVO_WIN2_EC_ACCUREV_GIT_REPO`. Replace `REMOTE_REPO` in both examples
with that same verified absolute path, without a trailing separator.

The user invoking this skill has already prepared any setup the test needs.
Do not ask for run confirmation and do not add extra flags.

1. **Choose.** Confirm the module (`BMC\Modules\<Module>`) and the Win32
   solution configuration (`Release`, `A35_Release`, `M7_Release`,
   `MCU_Release`, `CPTRA_Release`).
2. **Clean, then build.** Invoke `local-nuvo-win2-bmc-build` for that module
   and configuration as a clean-and-build. Invoking this skill is the user's
   approval for its `ClearArtifacts` step; still list the paths, run its
   checks, and stop if any target remains. Continue only on a full build
   pass or an `objs.txt`-only result with a freshly built
   `host\Debug\host.exe`; report the result either way. Stop on any other
   error. That skill's "do not run `Host.exe`" rule is lifted here only for
   steps 3 and 4.
3. **List tests.** Run in the remote `BMC\Modules\<Module>\host` (not
   `host\Debug`):

   ```bash
   ssh -T -o BatchMode=yes -o StrictHostKeyChecking=yes -o ConnectTimeout=10 nuvo-win2 -- \
     "powershell.exe -NoProfile -NonInteractive -Command \"Set-Location -LiteralPath 'REMOTE_REPO\BMC\Modules\BMC_template\host' -ErrorAction Stop; .\Debug\host.exe -test_list; exit \$LASTEXITCODE\""
   ```

   Host resolves the core firmware (`..\core_*\Release\*.bin`) and `Logs\`
   relative to the working directory, like the Visual Studio debugger does.
   From `host\Debug` the core load fails and the core runs garbage.

   Show the numbered list exactly as printed and let the user pick one
   number `N`. Indexes are 1-based. Do not use `TestInfo.cpp` as the list.
4. **Run.** Record the remote start time (`Get-Date`), then from the same
   directory run only:

   ```bash
   logs=$(mktemp -d) || exit 1
   rc=0
   ssh -tt -o BatchMode=yes -o StrictHostKeyChecking=yes -o ConnectTimeout=10 \
     -o ServerAliveInterval=15 -o ServerAliveCountMax=2 nuvo-win2 -- \
     "powershell.exe -NoProfile -NonInteractive -Command \"Set-Location -LiteralPath 'REMOTE_REPO\BMC\Modules\BMC_template\host' -ErrorAction Stop; .\Debug\host.exe -start_index N -end_index N; \$rc = \$LASTEXITCODE; 'HOST_EXIT=' + \$rc; exit \$rc\"" \
     >"$logs/test.stdout.txt" 2>"$logs/test.stderr.txt" || rc=$?
   printf 'SSH exit=%s; logs=%s\n' "$rc" "$logs"
   grep -a -o 'HOST_EXIT=[0-9-]*' "$logs/test.stdout.txt" || echo 'HOST_EXIT missing'
   ```

   Keep `-tt` here. Without a terminal, the Windows OpenSSH client that
   host.exe starts for Veloce (`-veloce`) work drops its piped input and
   does not exit after remote output. The test then fails with "AVB
   availability unknown". With `-tt`, nuvo-win2 returns SSH exit 0 whatever
   host.exe returned, so take the remote exit code from the `HOST_EXIT=`
   line; a missing line means it is unknown. Remote stderr and terminal
   escape sequences arrive in `test.stdout.txt`; `test.stderr.txt` holds only
   local SSH messages.

   Replace `REMOTE_REPO`, `BMC_template` and `N`. Flags take a **single
   dash**; `--start_index` is rejected. `-start_index 0` would run all
   tests. Keep one SSH operation attached with a bounded wait. If SSH drops
   or times out, inspect the remote `host.exe` process and logs read-only
   before anything else; a local disconnect does not stop the remote test.
5. **Report.** With a short read-only SSH call, find the logs under the
   remote `BMC\Modules\<Module>\host\Logs\**` newer than the recorded
   start (the clean does not delete older logs there). Read the `sum\*.csv`
   result row and the end of the run log. Report the test's pass/fail
   verdict from those logs, the `HOST_EXIT` code, and the log paths.
   Exit code 0 alone is not a pass. If no fresh log exists, say so; never
   fall back to an older log. `-start_index` skips tests registered as
   manual and still prints `P A S S`; report `Skipped Test#N` as SKIPPED.

Do not clean other modules, add flags, kill remote processes, or rerun on
failure without being asked.
