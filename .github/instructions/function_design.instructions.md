---
description: 'Architecture-first function design: outline small single-purpose helpers (signatures only), get approval, then implement one helper at a time'
applyTo: '**/*.{c,cpp,h,py,ps1}'
---

# Function design: plan the breakdown, then implement

## Purpose

Keep functions short and single-purpose, and keep the overall change small.
Decide the structure before writing code, so the user approves the design while
it is still cheap to change.

## When this applies

- New functions, or existing functions you were asked to modify, when the work
  is non-trivial (roughly 40 or more new lines of code).
- Not for small fixes, one-line edits, or code you were not asked to touch.
  Do not refactor unrelated code (see "Keep changes simple and focused").
- Not while Manual Mode is active (`manual_mode.instructions.md`).

## Step 1 - Outline signatures only

Before writing any implementation, list the helper functions needed. For each:

- name, parameters and return type
- a one-line description of its single purpose

Also provide:

- the top-level function as a short sequence of helper calls, to show the
  pieces fit together
- the data structures the helpers share and who owns state or resources

Do not write implementation code in this step. Stop and wait for the user's
approval or changes.

## Step 2 - Implement incrementally

After approval, implement one helper at a time. Build or check after each
helper, once the `Shared_Anthropics_code_simplifier` step has run on it.

## Rules for the breakdown

- Target at most about 30 lines per function; one level of abstraction each.
- Do not over-split: no trivial one-use wrappers, and no helper whose name just
  restates its single line.
- Helpers are plain functions in the existing file. A new file, class or layer
  is still governed by "Keep changes simple and focused" and needs approval.
- Reuse existing functions before proposing a new helper.
- C/C++: the signatures belong in the `.h` file with full documentation, with
  no hard-coded numbers (use `#define`s). Do not add unit tests for helpers
  unless asked.
- Keep required error handling, resource ownership and bounded waits intact.
