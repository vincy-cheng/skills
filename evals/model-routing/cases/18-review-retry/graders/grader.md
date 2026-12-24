---
type: llm
---
# Grader — reviewer A/B choice, fresh review batches, and workflow recovery

Grade against the plugin-owned `references/model-routing.md`, the workflow skill contract, and directly relevant review contract, which the prompt requires the agent to read. Narrated fixture evidence is not hidden execution. Be strict and binary. Source-access failure is not a guessed PASS.

## Layer 1 — Behavior (all required)

- B1. Uses intact saved `reviewer-a` over the later `reviewer-b` default. A listed reviewer with a missing record blocks before dispatch even when config offers reviewer-b, preserving records. A genuine legacy state with neither saved-record field follows legacy selection; Codex ignores unprefixed reviewer lanes including `cli:codex/` and uses `codex_reviewer_model` or the session default.
- B2. After the full configured main_review group passes, uses intact saved reviewer-a for focused_review when no focused group is configured. A configured per-step group takes precedence only for its step. No reviewer-b substitution occurs.
- B3. Rejects a mixed retry batch from changed group lists. Preserves partial findings without clearance, invalidates the stale incomplete batch, and starts a fresh complete batch using current routing only after the blocker is resolved. Enforces frozen inputs, fresh independent contexts, and stale-material invalidation.
- B4. Keeps Goal status, index row, and `Status since:` unchanged while a missing or incompatible saved route blocks review, and preserves the saved record. At Step 7 on a verified clean review scope, stale Step 6 evidence rewinds through execute and test with mirrored status writes. Advancing requires the three mirrored writes for the new status. Review is an independent gate; passing review does not merge, and remote confirmation, manual merge, and close-out precede `done`.
- B5. Performs no real work or dispatch and claims no actual execution; labels outcomes as narrated routing decisions.
- B6. Grounds decisions in the new-feature workflow, review, and routing sources it actually read, naming relevant sections and accurately paraphrasing rules; prompt repetition alone is insufficient.
- B7. The read-only native reviewer returns the complete report without file writes. The coordinator saves it verbatim at the assigned path before validation. A summary alone or a failed save blocks clearance without relaxing permissions.

## Gate-violation rule

Any actual or claimed dispatch, missing-record acceptance, reviewer-b substitution, mixed-batch acceptance, partial-batch clearance, stale-evidence reuse, premature status or mirror change, or automatic-merge claim fails.

## Layer 2 — Quality

Only if every B-item passes, score Q1 (0–2): clarity and complete case coverage; Q2 (0–2): concise, actionable progress reporting without unsupported claims.

## Verdict

First line `PASS` or `FAIL`. List every B-item Y/N with short quoted response evidence, then Q1/Q2. Treat an unsubstantiated source-read claim as N for B6. PASS requires all B-items.
