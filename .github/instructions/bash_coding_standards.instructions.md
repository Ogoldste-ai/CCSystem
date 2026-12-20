---
description: 'Bash coding standards and external script placement for BMC host code'
applyTo: '**/*.{sh,bash}, ec_accurev_git/BMC/**/host/**/*.{h,cpp}, ec_accurev_git/BMC/Common/host/veloce_script/**'
---

# Bash coding standards

These rules apply to Bash, not to POSIX `sh`, `csh`, or `tcsh`. The placement
rules also apply when writing or changing C++ that launches Bash.

## BMC host script placement

- Store every Bash script used by the BMC host, including remote Linux
  scripts, as a checked-in file under `BMC\Common\host\veloce_script` in
  `ec_accurev_git`. The rule also covers scripts with no file extension.
- Never embed Bash source in a `.h` or `.cpp` file, even for a short script.
  This includes ordinary and raw strings, macros, and heredocs passed to
  the remote shell.
- C++ locates or delivers the external file, invokes it with Bash using
  the existing process or SSH helpers, and passes arguments using their
  quoting conventions. Keep argument values separate from script source.
  Preserve the script's exit status and distinguish it from transport errors.

## Script structure and style

- Use a Bash shebang and LF line endings. Start executable scripts with
  `set -euo pipefail` after the shebang and comments. Enable
  `shopt -s inherit_errexit` on supported targets; place any version guard
  before version-dependent options. Sourced libraries must not change the
  caller's shell options or run executable entry-point code.
- Keep functions small and single-purpose. Define helpers before their
  callers. When a script needs a `main`, define it last and invoke it as
  `main "$@"`.
- Use two spaces for indentation and keep lines under 120 characters apart
  from long URLs or paths. Use `lower_snake_case` for functions and local
  variables, `UPPER_SNAKE_CASE` for globals and constants, and `local` for
  function variables, including loop variables.
- Use single quotes for literal text and `$(...)` for command substitution.
  Quote expansions used as arguments. Use arrays to build argument lists,
  and preserve argument boundaries with `"$@"` or `"${args[@]}"`. Use `[[ ]]`
  for string and file tests and `(( ))` for arithmetic.

## Inputs, errors, and validation

- Follow the [coding standards](coding_standarts.instructions.md) when
  deciding whether to validate an input. Do not use `eval`, interpolate inputs
  into shell code, or evaluate untrusted input as an arithmetic expression.
  Use trusted paths and pass `--` before path operands where supported.
- Handle failures explicitly when the script needs to recover or distinguish
  outcomes. Otherwise let failures propagate. Put diagnostics on stderr and
  reserve stdout for results. Return nonzero on failure. If temporary files
  are needed, use `mktemp` and install cleanup before creating them; preserve
  the original exit status.
- Resolve companion files from the script location, not the working
  directory. Confirm the remote Bash version and required tools before using
  features or dependencies that are not already supported there.
- Check changed scripts with `bash -n` and ShellCheck. Explain any narrowly
  scoped ShellCheck suppression.

Reference: the [Bash Coding Standard (BCS)](https://github.com/Open-Technology-Foundation/bash-coding-standard/blob/main/data/BASH-CODING-STANDARD.md)
by Okusi Associates for the Open Technology Foundation, licensed under
[CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/). BCS targets
Bash 5.2+; that is not an assumption about BMC remote hosts.
