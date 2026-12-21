---
description: 'Coding standards: focused changes, function design, and C/C++ file layout and style'
applyTo: '**/*.{c,cpp,h,py,ps1}'
---

# Coding standards

## Keep all code changes focused

- An explicit implementation request authorizes in-scope local edits. Do
  not stop for separate design, outline, or exact-diff approval. Honor any
  request for a plan or review before editing. Local edit authorization does
  not grant permission for actions that require their own approval.
- Before editing, read the implementation and its relevant callers. Search
  the repository for similar code. Reuse an existing helper or execution path
  when it fits; otherwise follow the local pattern and add only what is
  missing. Review the final diff in the context of that call path.
- Make the smallest change that addresses the request. Prefer clear, direct
  code. Do not add frameworks, configurable pipelines, or lifecycle systems
  for a single use case or hypothetical requirements.
- Prefer replacing code over adding a parallel path. When no supported caller
  needs the old path, remove it in the same change.
- Add a helper, option, or fallback only when it solves a current problem.
  If the requested change and existing supported behavior work without it,
  leave it out.
- Keep the flow easy to follow from entry point to result. Do not move
  complexity into extra files just to shorten the entry point. Leave unrelated
  cleanup, renames, moves, and formatting for a separate change.
- Prefer existing files and helpers. If the requested change needs a new
  file, class, or layer, explain why the simpler option is insufficient.
  Get approval before broadening shared behavior or affecting unrelated
  modules outside the requested scope.
- Preserve supported behavior, public entry points, and existing test coverage
  unless the requested change calls for changing them.
- Do not add argument or state checks by default. When validation is needed,
  do it once at the relevant boundary and let internal helpers rely on
  established preconditions. Prefer simpler code over extra guards for
  unsupported use or hypothetical failures.
- After changing code, invoke `Shared_Anthropics_code_simplifier` on the changed
  code only, before `verification-before-completion` or any build or test check.
  This applies within skill workflows too and does not authorize a commit or
  push.

## Function design: C, C++, Python, and PowerShell

- Give each function one responsibility and one level of abstraction. Keep a
  clear top-to-bottom flow together; split at meaningful boundaries, not to
  meet a line count. Reuse existing helpers first; add plain functions in the
  existing source file and avoid trivial one-use wrappers.
- For non-trivial function work (roughly 40 or more new lines), present a
  signature-only outline before implementing. List each helper's name,
  parameters, return type, and purpose; show the top-level call sequence,
  shared data, and who owns state and resources. Treat the outline as a
  progress update, not an approval step.
- Implement one helper at a time. Simplify it as described
  above, then build or check it before moving on.
- Small fixes and one-line edits don't need an outline. Follow
  [Manual Mode](manual_mode.instructions.md) when requested. Do not
  refactor unrelated code.
- In parenthesized function calls, put each argument on its own indented
  line, starting on the line after `(`. Short, clear calls may stay on one
  line. In a multiline braced initializer argument, put each entry on its
  own indented line inside the braces.

## C/C++: headers and source files

- Put `#define`s, type definitions (including structs, classes, and enums),
  and function declarations in `.h` files. Put ordinary function bodies in
  `.c` or `.cpp` files. For C declarations with no parameters, use `(void)`.
- Keep local variables inside their functions. Define each shared global in
  exactly one source file and declare it `extern` in the header.
- Document every function, enum, struct, class, and `#define` in the header,
  including each struct and class member. For functions, explain the purpose,
  parameters, and return value as applicable.
- Use descriptive `#define`s for numeric constants; do not hard-code numbers
  (including `0` and raw hex values) at use sites.
- Do not use lambdas; use named callbacks. Do not add unit tests unless
  explicitly requested.

## C/C++: naming and style

- Use meaningful names, including for counters. Use a module prefix for
  module functions (`Module_DoWork`), `lowerCamelCase` for locals, and `UpperCamelCase` for
  globals. Use uppercase macro and typedef names, prefix enum members with
  the enum name, and use uppercase hex digits. Use `bool`, not `BOOL`, and
  test boolean conditions directly.
- Assign explicit enum values when their numeric values matter. Use a final
  count enumerator when a count is needed. Use the test template's exit codes
  or a named enum when the template has none.
- Include standard-library headers first, then other library headers, shared
  project headers, and local headers. Keep the order consistent.
- Use four-column tab stops, opening braces on their own line, one variable
  per declaration, and `Type*` for pointer declarations. Align related
  declarations for readability. Space operators, parenthesize complex
  expressions, and wrap long lines.
- Explain why a fixed delay is necessary and use the shortest justified wait.
  Do not leave dead code commented out; use meaningful conditional guards
  for code that is still needed.

The [C/C++ style demonstration](../../Docs/CodingStandards.cpp) is illustrative.
Where the example differs from these rules, follow this file.

## Firmware validation

In `ec_accurev_git`, use the project logging APIs, not direct stdout or stderr
writes. Start validation tests with `LogHeader` and use the project's `PASS!`
and `FAIL!` markers with `LogPass` and `LogError`, respectively.

For fixed-width unsigned integers in project-owned Core, Host, and shared
C/C++ code, use `BYTE` (8-bit), `WORD` (16-bit), `DWORD` (32-bit), and `QWORD`
(64-bit) instead of equivalent built-in unsigned types or `uintN_t` and
`std::uintN_t` types. For example, use `DWORD`, not `unsigned int` or
`std::uint32_t`, for a 32-bit unsigned value. Keep types required by external
APIs: Windows `DWORD` is `unsigned long`, not `unsigned int`, even though both
are 32-bit.

Reuse the aliases from TestEC's `<tl_common.h>`; include it directly when only
the types are needed. `<ARMM_CHATT.h>` includes it for Core code, and
`<Test_if.h>` includes it for Host code. On Windows Host, `<windows.h>` also
provides `BYTE`, `WORD`, and `DWORD` through `<minwindef.h>`; use TestEC for
`QWORD`. Do not redeclare these aliases.

Also follow the [firmware build, CI, and hardware-access rules](ec_accurev_git.instructions.md).
