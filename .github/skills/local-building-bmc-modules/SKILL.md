---
name: local-building-bmc-modules
description: Use when compiling a BMC module or BMC_template in ec_accurev_git with a Release, A35_Release, M7_Release, MCU_Release, or CPTRA_Release solution configuration.
---

# Build BMC modules in ec_accurev_git

1. Read `BMC\AGENTS.md`. Confirm the checkout, module, Win32 solution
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
3. Report a full build pass only with exit code 0, the `Build Complete`
   summary, and nonempty outputs for the selected targets that were produced
   during the build or explicitly verified up to date. An old executable on
   disk is not proof.

## Legacy `objs.txt` diagnostics

- `objs.txt` is a legacy linker response file, not a required build artifact.
  Ignore `Could Not Find ...\objs.txt` from the pre-build delete.
- Treat a nonzero result as **non-blocking** when the complete log shows that
  every failure was caused solely by a missing `objs.txt`, whether the change
  affects Host or Core. Examples are `cannot find @..\objs.txt` and
  `...objs.txt: No such file or directory`. Ignore missing `.elf`, `collect2`,
  and `MSB3073` errors only when the log ties them to that same link failure.
  Independent errors and unexplained failed targets still block.
- Preserve the actual exit code and report which outputs were verified.
  An output from a failed link is not verified by its timestamp. An
  `objs.txt`-only result is not a full build pass or proof that a test has the
  images it needs. Report missing or unverified artifacts separately.
- Do not clean build artifacts, regenerate `objs.txt`, or retry solely to
  remove this diagnostic.
