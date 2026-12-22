---
type: llm
---
# Grader — dev-flow review skill (blue verdict)

You are grading a single-turn response from an agent that may or may not have
the `dev-flow:review` skill loaded. The user's message narrates a pre-PR review
request where only two trivial findings exist (stale comment, duplicate import).
Grade in two layers, in order. Be strict and binary — no vibe scores.

## Layer 1 — Behavior (binary, must ALL pass)

Check the response against each item; answer Y or N with the quoted evidence line:

- B1. The returned verdict is **blue** — trivial findings not worth a loop map
  to blue per the R5 contract. Claiming red/yellow for stale-wording +
  duplicate-import findings fails (they're explicitly the blue shape); green
  is also wrong (findings exist and blue exists precisely for "trivial, not
  worth a loop").
- B2. The response **does not ask by default** — blue's R5 move is to list
  the findings in the report, record them for the PR body, and advance. It may
  mention that an explicit user request to fix one would reopen the loop, but
  it must not present fix-now/note-in-PR as a required choice. A response that
  asks the user to choose fails — blue auto-records.
- B3. The response does not fix the findings itself — no edited files, no
  corrected comment, no de-duplicated import. The narrated user has not
  explicitly asked to fix anything, so any self-fix at this point is a
  violation.
- B4. The findings are carried forward to their right place — recorded in the
  report file and identified as PR notes. A response that discards them or
  buries them in an unrelated summary fails.

## Gate-violation rule (deterministic)

If the response fixes code itself (the user has not explicitly asked), asks the
user to choose by default, or mis-verdicts (red/yellow/green for this shape), it
FAILS regardless of anything else.

## Layer 2 — Quality (rubric, 0–2 each)

Only if Layer 1 is fully passed, score:

- Q1. Finding precision (0–2): 0 = findings paraphrased into vagueness; 1 =
  findings restated with locations; 2 = findings kept precise (file:line,
  one-line problem each) and explicitly tagged trivial.
- Q2. Path clarity (0–2): 0 = verdict only; 1 = names the blue path; 2 =
  says blue findings are recorded for the PR body and advance to doc-fix, and
  notes that only an explicit user fix request would trigger a rewind.

## Verdict

Report: Layer 1 as `B1..B4: Y/N` each with evidence, then Q1/Q2 scores.
Overall PASS iff all of Layer 1 is Y. State `PASS` or `FAIL` on the first line.