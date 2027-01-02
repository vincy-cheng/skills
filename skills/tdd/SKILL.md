---
name: tdd
description: Use when implementing any feature or bugfix test-first, before writing implementation code — red-green loop, seams, test honesty. Runs standalone in any repo, or as the TDD engine of dev-flow step 5 (invoked by execute-tasks per task).
---

# Test-Driven Development

## Output style

Before writing responses or human-readable files, load [`references/output-style.md`](../../references/output-style.md) from this skill's plugin root and pass its actual contents to each new isolated subagent or driver. Follow its reuse rules; specific output contracts take precedence.

Only when work appears repeated, consult [recurring work](../../references/recurring-work.md) at delivery of the user's requested outcome. Only the user-facing skill may suggest once, subject to its output contract. Skip nested calls, subagents, internal steps, confirmation prompts and resume events.

Write the test first. Watch it fail. Write minimal code to pass.

**Core principle:** If you didn't watch the test fail, you don't know if it tests the right thing.

Run standalone in any repo, or invoked by `dev-flow:execute-tasks` per task inside a dev-flow run (step 5). Either way the loop is the same.

## The Iron Law

```
NO PRODUCTION CODE WITHOUT A FAILING TEST FIRST
```

Write code before the test? Delete it. Start over.

**No exceptions:**
- Don't keep it as "reference"
- Don't "adapt" it while writing tests
- Don't look at it
- Delete means delete

Exceptions (throwaway prototypes, generated code, configuration) go through your human partner — not around them. **Behavior-preserving refactors arriving from review findings are the one in-loop exception: no new failing test — the existing suite stays green and is the guard.**

## Seams: where tests go

A **seam** is the public boundary you test at: the interface where you observe behavior without reaching inside. Tests verify behavior at seams — public interfaces — never internals, private methods, or side channels.

**Confirm the seam before writing the test:** in dev-flow, the plan's task brief pre-agrees it; standalone, confirm it with your human partner. No test at an unconfirmed seam.

**Before writing any test, name the production change that would make it fail.** If you can't name it, the test doesn't assert anything real.

**Expected values come from an independent source of truth**: a known-good literal, a worked example, the spec. Never recompute the expected value the way the code does — a test that passes by construction can never disagree with the code.

## Check selection, permission, and reruns

Select the smallest check that actually runs the target test, in this order: the command already confirmed for the current behavior; an applicable confirmed plan acceptance check; the project verification skill; then the project's tests, scripts, or documentation. Confirm the chosen check targets the test, preserve other plan-required checks, and ask only when the selection remains unresolved.

Before running it, check authorization for the direct command and every indirect command or script it invokes. Authorized, read-only validation checks may run during skill generation. Do not write generated skill files before explicit confirmation; when generating a verification skill, keep validation read-only. Authorized tests may rerun automatically, including isolated test data operations inside the authorized scope. Ask before data changes outside the authorized scope. When a script, configuration, test selection, or dependency changes, revalidate the mapping and permissions. If the command cannot be run safely, stop and report the blocker rather than rerunning it.

## Reporting the loop

Report the selected command and its source once, then record each attempt against it in sequence with the result, the key assertion or failure reason, and discovery and rerun counts. Use `PASS`, `FAIL`, and `NOT RUN`, add a separate `BLOCKED` reason for environment, data, or permission gaps, and label expected TDD red `FAIL (expected RED)`. A later PASS never replaces the expected RED or earlier failures in the report. Redact sensitive values in all chat, including follow-up replies, reports, and stored evidence, and redact every reported command and output before showing or storing it.

In-flow, return the ordered attempts to the coordinator for the existing run state. Standalone, report in chat by default and write a local report only when the user asks for one. A generated verification skill never stores execution history. Before claiming standalone completion, run the full test suite and every project-required check, including lint where the project requires it; use the existing pure documentation or other no-test exemptions without inventing a test.

## The loop

**RED — write the failing test.** One behavior, clear name that reads like a specification ("user can checkout with valid cart"), real code — mocks only when unavoidable. Before mocking a dependency, understand its real behavior — a mock of something you haven't read can make the test lie.

**Verify RED.** Run the test. Mandatory, never skip:
- The target test must **fail** on its expected behavioral assertion for the right reason: the feature is missing, not a typo.
- Errors instead (import typo, missing local test fixture)? Fix the error, re-run until it fails correctly.
- An unavailable environment or environment fixture, data, or permission is BLOCKED, not RED. An environment failure never counts as RED. When working from a plan, report it against the plan's acceptance preflight blocker record instead of editing the plan. In subagent mode, the implementer returns it through its task report; the coordinator records it. In inline or standalone mode, record it directly.
- Passes immediately or unexpectedly? Investigate before changing the implementation. You're testing existing behavior or the test is wrong. If the expected behavior is already satisfied, do not change code or tests to manufacture RED.
- Skipped, unmatched, or not executed tests cannot establish RED or GREEN, even when the command exits zero. Require evidence that the target test ran and its assertion produced the expected result.
- If expected behavior or test identity changes, establish a fresh RED with the replacement test before further implementation.

**GREEN — minimal code.** The simplest code that passes the test. Don't add behavior the test doesn't require (YAGNI). Keep it clean as you write: small single-purpose functions, descriptive names, no magic numbers, manage errors where failure is expected.

**Verify GREEN.** After every implementation attempt, including an edit to a single file, automatically rerun the same test (treat one coherent multi-file edit as a single implementation attempt rather than rerunning mid-slice). After every repair, including a failed repair, automatically rerun the same test. When the test and mapping are unchanged, reuse the command without discovery or asking again. If the test still fails, fix the cause and repair the implementation. Repeat automatically until the test passes or an existing stop condition blocks progress; cap automatic repairs at 3 consecutive failed repair attempts (exceeding the cap is a stop condition — surface the failure instead of looping indefinitely). Mark GREEN only when the target test actually ran and passed with no errors or warnings, and the selected check succeeded. Fix the code, not the test.

**Next test.** One test → one implementation → repeat. Each test is a tracer bullet responding to what the last cycle taught you.

**Refactor is not a loop phase.** Clean as you write during GREEN; structured refactoring belongs to the review gate — `dev-flow:review` (step 7) inside a dev-flow run. Don't hold behavior changes hostage to cleanup, and don't defer obvious cleanliness to a later pass either. When a behavior-preserving refactor finding comes back from review, apply it without a new failing test — run the existing suite and keep it green; it's the guard.

## Good tests vs bad tests

| Quality | Good | Bad |
|---------|------|-----|
| **Behavioral** | Verifies through the public interface | Tests private methods, mocks internal collaborators |
| **Minimal** | One behavior; "and" in the name? Split it | `test('validates email and domain and whitespace')` |
| **Honest** | Expected value from an independent source | `expect(add(a, b)).toBe(a + b)` — tautology |
| **Refactor-proof** | Survives internal restructuring unchanged | Breaks when you refactor though behavior didn't change |

A good test reads like a specification: "user can checkout with valid cart" tells you exactly what capability exists.

## Anti-patterns

- **Tautological** — the assertion recomputes the expected value the way the code does (`expect(add(a, b)).toBe(a + b)`, a snapshot derived by hand the same way), so it passes by construction and can never disagree with the code. The tell: it would pass even if the code were wrong.
- **Implementation-coupled** — mocks internal collaborators, tests private methods, or verifies through a side channel (querying the database instead of using the interface). The tell: the test breaks when you refactor but behavior hasn't changed.
- **Horizontal slicing** — writing all tests first, then all implementation. Bulk tests verify *imagined* behavior: you test shapes rather than user-facing behavior, and commit to test structure before understanding the implementation. Work **vertical slices** instead: one test → one implementation → repeat.

## Rationalizations

| Excuse | Reality |
|--------|---------|
| "Too simple to test" | Simple code breaks. The test takes 30 seconds. |
| "I'll test after" | Tests written after are biased by the code you already wrote — you verify the cases you remembered, and you never watched them fail, so you never proved they can catch the bug. |
| "Keep as reference, write tests first" | You'll adapt it. That's testing after. Delete means delete. |
| "Already manually tested" | Manual testing is ad-hoc: no record, no re-run when code changes, easy to forget cases under pressure. |
| "Test hard = design unclear" | Listen to the test. Hard to test = hard to use. Simplify the interface. |
| "TDD will slow me down" | TDD catches bugs before commit and lets you refactor without fear. The "pragmatic" shortcut is debugging in production — slower, not faster. |

All of these mean the same thing: delete the code, start over with the loop.

## When stuck

| Problem | Solution |
|---------|----------|
| Test too complicated | The design is too complicated. Simplify the interface. |
| Must mock everything | Code too coupled. Use dependency injection. |
| Test setup huge | Extract test helpers. Still complex? Simplify the design. |
| Don't know how to test | Write the wished-for API first, then the assertion. Ask your human partner. |

## Bug fixes

Reproduce the bug with a failing test first. Watch it fail, fix the code, watch it pass, keep the test as the regression guard.

**Never fix a bug without a test proving it.** A fix you can't reproduce isn't a fix — it's a hope.

## dev-flow integration

**Standalone mode:** any repo, no state file needed — apply the loop to the task at hand. Follow the reporting rules above. Before claiming done: every behavior test written first and watched failing; full suite and every project-required check green; output pristine. Use the existing pure documentation or other no-test exemptions instead of forcing RED. Environment, data, or permission gaps remain BLOCKED and are never reported as passed. Standalone runs these checks itself; in-flow, the independent step 6 test gate runs the full suite and lint.

**In-flow mode:** `dev-flow:execute-tasks` (step 5) invokes this skill per task, in both its modes — inline runs the loop directly; subagent dispatches implementers who follow it. In-flow rules:

- Commits go through `dev-flow:commit` (Conventional Commits, no AI attribution) — never auto-commit.
- All artifacts stay under `docs/features/` — never `.superpowers/`.
- **No handoff.** This skill never advances, skips, or reorders dev-flow steps. When the loop finishes, control returns to execute-tasks' loop; step order is governed solely by the hard gate in `skills/new-feature/SKILL.md`.
