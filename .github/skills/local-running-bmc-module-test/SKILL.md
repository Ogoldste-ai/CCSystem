---
name: local-running-bmc-module-test
description: Use when the user wants to build an ec_accurev_git BMC module and then run one of its host tests by index with host.exe.
---

# Run one BMC module test in ec_accurev_git

The user invoking this skill has already prepared any setup the test needs.
Use the same `HOME_EC_ACCUREV_GIT_REPO` checkout resolved by
`local-building-bmc-modules` for both the build and the test.
Do not ask for run confirmation and do not add extra flags.

1. **Choose.** Confirm the module (`BMC\Modules\<Module>`) and the Win32
   solution configuration (`Release`, `A35_Release`, `M7_Release`,
   `MCU_Release`, `CPTRA_Release`).
2. **Clean, then build.** Invoke `local-clearing-bmc-module-artifacts` for
   that module only. Invoking this skill is the user's approval for that
   cleanup, including the module's `.vs`; still list the paths, run its
   checks, and stop if any target remains. Then invoke
   `local-building-bmc-modules` with the module and configuration; this
   clean replaces its "no upfront cleanup" rule. Continue only on a full
   build pass or an `objs.txt`-only result with a freshly built
   `host\Debug\host.exe`; report the result either way. Stop on any other
   error. That skill's "do not run the built binaries" rule is lifted here
   only for steps 3 and 4.
3. **List tests.** From `BMC\Modules\<Module>\host` (not `host\Debug`),
   run:

   ```powershell
   .\Debug\host.exe -test_list
   ```

   Host resolves the core firmware (`..\core_*\Release\*.bin`) and `Logs\`
   relative to the working directory, like the Visual Studio debugger does.
   From `host\Debug` the core load fails and the core runs garbage.

   Show the numbered list exactly as printed and let the user pick one
   number `N`. Indexes are 1-based. Do not use `TestInfo.cpp` as the list.
4. **Run.** From the same directory, run only:

   ```powershell
   .\Debug\host.exe -start_index N -end_index N
   ```

   Flags take a **single dash**; `--start_index` is rejected as an invalid
   argument. `-start_index 0` means "not set" and would run all tests.
   Save the complete console output and capture `$LASTEXITCODE` immediately.
5. **Report.** Find the log written by this run under
   `BMC\Modules\<Module>\host\Logs\**` (newer than the run start; the
   clean does not delete older logs there). Report the
   test's pass/fail verdict from that log, the exit code, and the log path.
   Exit code 0 alone is not a pass. If no fresh log exists, say so; never
   fall back to an older log.

Do not clean other modules, add flags, or rerun on failure without being asked.
