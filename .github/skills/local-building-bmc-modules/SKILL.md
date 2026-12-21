---
name: local-building-bmc-modules
description: Use when compiling a BMC module or BMC_template in ec_accurev_git with a Release, A35_Release, M7_Release, MCU_Release, or CPTRA_Release solution configuration.
---

# Build BMC modules in ec_accurev_git

1. Resolve `HOME_EC_ACCUREV_GIT_REPO` for the current clone using
   [checkout path settings](../../instructions/checkout-paths.md).
   Read `BMC\AGENTS.md`. Confirm the checkout, module, Win32 solution
   configuration, and required targets. Check the module's `.sln` and Git
   status. Do not invoke MSBuild directly.
2. From the firmware checkout, use the repository's incremental build task.
   `A35_Release` forces module artifact cleanup and needs explicit approval.
   Do not add upfront cleanup or delete `.vs`.

   ```powershell
   & .\BMC\.vscode\BmcModuleTask.ps1 -Action BuildModuleConfiguration -WorkspaceFolder (Resolve-Path .\BMC).Path -Module Booter -Configuration Release
   ```

   Replace `Booter` and `Release` with the confirmed values. Save the complete
   log and capture `$LASTEXITCODE` immediately. Inspect post-build Git status
   for generated changes. Do not run the built binaries or hardware tests.
3. **Classify the result before reporting or returning on a nonzero exit.**
   Read the complete log, identify the cause for each failed target, and
   check the selected outputs. Use one verdict:

   - **Non-blocking (`objs.txt` only):** The build exited nonzero, and every
     failure traces solely to a missing `objs.txt` as described below.
   - **Full pass:** Exit code 0, the `Build Complete` summary, and nonempty
     outputs for every selected target that were produced during the build
     or explicitly verified up to date.
   - **Blocking or unverified:** An independent or unexplained failure
     remains, or the evidence is insufficient to support either verdict above.

   Lead the report with the verdict and the actual exit code. List verified
   outputs and any missing or unverified outputs separately. For example:
   **Non-blocking (`objs.txt` only; exit 1):** `Host.exe` linked. The MCU image
   is unverified because its link failed. This is not a full build pass.

## Legacy `objs.txt` diagnostics

- `objs.txt` is a legacy linker response file, not a required build artifact.
  Ignore `Could Not Find ...\objs.txt` from the pre-build delete.
- The exception applies to Host and Core. Examples are
  `cannot find @..\objs.txt` and `...objs.txt: No such file or directory`.
  Treat missing `.elf`, `collect2`, and `MSB3073` errors as consequences only
  when the log ties them to the same missing `objs.txt` link failure.
- A new timestamp does not verify output from a failed link. The
  non-blocking verdict does not satisfy a full-pass requirement or prove
  that a test has the images it needs.
- Do not clean build artifacts, regenerate `objs.txt`, or retry solely to
  remove this diagnostic.
