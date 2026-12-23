---
name: test-driven-development
description: Use when implementing any feature or bugfix, before writing implementation code
---

# Test-Driven Development (TDD)

## Proportionate verification policy

This policy takes precedence over conflicting requirements and examples below.
Use the smallest useful verification for the changed behavior, not a test for
every function or a new testing system for every task.

| Change | Default verification |
|--------|----------------------|
| New behavior or bug fix with an existing test runner | One or a few focused behavior tests; prefer a failing regression test before the fix. |
| Behavior-preserving extraction, rename or reorganization | Existing focused tests plus the relevant build, lint or diff review; new tests are optional. |
| Documentation, configuration or mechanical edits | Existing applicable validator, syntax check or careful diff review. |
| Code requiring hardware, remote services or unavailable infrastructure | Available local checks and a clear statement of what remains unverified; no live run without authorization. |

Reuse the repository's language, test files and tooling. A C++ refactor is not
permission to introduce Python source-extraction tests, native compiler harnesses,
Bash fixtures or a new mocking framework. If meaningful testing requires new
infrastructure or substantial setup, explain the trade-off and get explicit user
approval before building it. Do not redesign production APIs solely for testing.

Run the smallest existing command that covers the change. Broaden to a full
suite only when the user or repository requires it, targeted failures suggest a
wider regression, or the change has demonstrably broad effects. Do not rerun
unchanged checks merely to satisfy a per-step ritual. Once the selected checks
pass, finish the task.

Fix failures caused by the change. Report unrelated baseline failures without
expanding the task to repair them. Missing tooling or a hung validation command
is not permission to build a replacement harness or repeatedly retry it.

Explicit user instructions to stop, skip, limit or avoid unit tests apply
immediately, including test-writing and indirect test-running helper scripts.
Use permitted non-test checks and disclose limitations. Never delete working
code or user changes solely because a test was not written first. Test-first
development is a preferred technique, not an unconditional completion gate.

## Overview

Write the test first. Watch it fail. Write minimal code to pass.

**Core principle:** If you didn't watch the test fail, you don't know if it tests the right thing.

Choose the verification path above before applying the test-first cycle below.

## When to Use

**Prefer test-first development for:**
- New features
- Bug fixes
- Behavior changes

**Use proportionate existing checks for:**
- Behavior-preserving refactoring
- Throwaway prototypes
- Generated code
- Configuration files

Do not ask for a TDD exception for a routine behavior-preserving refactor.

## Test-first guidance

```
For new behavior and bug fixes, prefer a focused failing test before implementation.
```

If implementation already exists, preserve it and add only useful missing
verification. Do not delete or rewrite it to recreate a RED step.

## Red-Green-Refactor

```dot
digraph tdd_cycle {
    rankdir=LR;
    red [label="RED\nWrite failing test", shape=box, style=filled, fillcolor="#ffcccc"];
    verify_red [label="Verify fails\ncorrectly", shape=diamond];
    green [label="GREEN\nMinimal code", shape=box, style=filled, fillcolor="#ccffcc"];
    verify_green [label="Verify passes\nAll green", shape=diamond];
    refactor [label="REFACTOR\nClean up", shape=box, style=filled, fillcolor="#ccccff"];
    next [label="Next", shape=ellipse];

    red -> verify_red;
    verify_red -> green [label="yes"];
    verify_red -> red [label="wrong\nfailure"];
    green -> verify_green;
    verify_green -> refactor [label="yes"];
    verify_green -> green [label="no"];
    refactor -> verify_green [label="stay\ngreen"];
    verify_green -> next;
    next -> red;
}
```

### RED - Write Failing Test

Write one minimal test showing what should happen.

<Good>
```typescript
test('retries failed operations 3 times', async () => {
  let attempts = 0;
  const operation = () => {
    attempts++;
    if (attempts < 3) throw new Error('fail');
    return 'success';
  };

  const result = await retryOperation(operation);

  expect(result).toBe('success');
  expect(attempts).toBe(3);
});
```
Clear name, tests real behavior, one thing
</Good>

<Bad>
```typescript
test('retry works', async () => {
  const mock = jest.fn()
    .mockRejectedValueOnce(new Error())
    .mockRejectedValueOnce(new Error())
    .mockResolvedValueOnce('success');
  await retryOperation(mock);
  expect(mock).toHaveBeenCalledTimes(3);
});
```
Vague name, tests mock not code
</Bad>

**Requirements:**
- One behavior
- Clear name
- Real code (no mocks unless unavoidable)

### Verify RED - Watch It Fail

When following the test-first path, confirm the new test fails for the intended reason.

```bash
npm test path/to/test.test.ts
```

Confirm:
- Test fails (not errors)
- Failure message is expected
- Fails because feature missing (not typos)

**Test passes?** You're testing existing behavior. Fix test.

**Test errors?** Fix error, re-run until it fails correctly.

### GREEN - Minimal Code

Write simplest code to pass the test.

<Good>
```typescript
async function retryOperation<T>(fn: () => Promise<T>): Promise<T> {
  for (let i = 0; i < 3; i++) {
    try {
      return await fn();
    } catch (e) {
      if (i === 2) throw e;
    }
  }
  throw new Error('unreachable');
}
```
Just enough to pass
</Good>

<Bad>
```typescript
async function retryOperation<T>(
  fn: () => Promise<T>,
  options?: {
    maxRetries?: number;
    backoff?: 'linear' | 'exponential';
    onRetry?: (attempt: number) => void;
  }
): Promise<T> {
  // YAGNI
}
```
Over-engineered
</Bad>

Don't add features, refactor other code, or "improve" beyond the test.

### Verify GREEN - Watch It Pass

Run the selected focused checks after implementation.

```bash
npm test path/to/test.test.ts
```

Confirm:
- Test passes
- Relevant existing behavior remains covered
- New errors or warnings are investigated

**Test fails?** Fix code, not test.

**Other tests fail?** Fix regressions you caused; report unrelated baseline failures.

A passing focused test is not a claim that the full suite passed. Select scope
using the proportionate verification policy; report observed failures honestly.
A full-suite run is not mandatory for every task.

### REFACTOR - Clean Up

After green only:
- Remove duplication
- Improve names
- Extract helpers

Keep tests green. Don't add behavior.

### Repeat

Next failing test for next feature.

## Good Tests

| Quality | Good | Bad |
|---------|------|-----|
| **Minimal** | One thing. "and" in name? Split it. | `test('validates email and domain and whitespace')` |
| **Clear** | Name describes behavior | `test('test1')` |
| **Shows intent** | Demonstrates desired API | Obscures what code should do |

When writing or changing any test, read [writing-good-tests.md](writing-good-tests.md) for the rules that keep tests honest:
- Name the production change that would make the test fail — before writing it
- Assert on real behavior, never on mock behavior
- Keep test-only code in test utilities, out of production classes
- Understand a dependency's side effects before mocking it

## Common mistakes

| Excuse | Reality |
|--------|---------|
| Creating one test per extracted method | Cover changed behavior, not the number of methods. |
| Introducing a foreign-language harness for a small refactor | Reuse existing checks; new infrastructure requires approval. |
| Repeating full suites after every small step | Run focused checks and broaden only for a concrete reason. |
| Treating a blocked environment as a product defect | Report the limitation and use available checks. |
| Claiming all tests passed after a focused run | State only what the evidence establishes. |

## Reassess verification when

- Test setup becomes larger or more complex than the requested change.
- Tests parse source text or duplicate production logic instead of exercising behavior.
- Validation repeatedly times out or depends on unavailable services.
- The user asks to stop or reduce testing.

Reduce to the approved, meaningful checks; do not restart implementation.

## Example: Bug Fix

**Bug:** Empty email accepted

**RED**
```typescript
test('rejects empty email', async () => {
  const result = await submitForm({ email: '' });
  expect(result.error).toBe('Email required');
});
```

**Verify RED**
```bash
$ npm test
FAIL: expected 'Email required', got undefined
```

**GREEN**
```typescript
function submitForm(data: FormData) {
  if (!data.email?.trim()) {
    return { error: 'Email required' };
  }
  // ...
}
```

**Verify GREEN**
```bash
$ npm test
PASS
```

**REFACTOR**
Extract validation for multiple fields if needed.

## Verification Checklist

Before marking work complete:

- [ ] Verification scope matches the changed behavior and user constraints.
- [ ] Selected existing checks ran and their output was inspected.
- [ ] Useful new tests cover changed behavior, when applicable and permitted.
- [ ] Change-caused failures are resolved.
- [ ] Baseline failures, skipped checks and environment limitations are disclosed.
- [ ] No unnecessary test infrastructure or repeat runs were introduced.

## When Stuck

| Problem | Solution |
|---------|----------|
| Don't know how to test | Write wished-for API. Write assertion first. Ask your human partner. |
| Test too complicated | Use existing focused checks; discuss new infrastructure before adding it. |
| Must mock everything | Do not redesign production code solely to enable a small test. |
| Test setup huge | Reduce verification scope to meaningful available checks and disclose limits. |

## Debugging Integration

Bug found? Write failing test reproducing it. Follow TDD cycle. Test proves fix and prevents regression.

Prefer a regression test when an existing runner can exercise the bug and the
user permits tests; otherwise use the approved verification path.

## Final Rule

```
Meaningful evidence, proportionate effort, honest limitations.
```

Do not turn verification into a larger project than the requested change.
