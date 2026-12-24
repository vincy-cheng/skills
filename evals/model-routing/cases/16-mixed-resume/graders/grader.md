---
type: llm
---
# Grader — mixed defaults and saved records survive resume without drift

Grade against the plugin-owned `references/model-routing.md` and directly relevant skill contract, which the prompt requires the agent to read. Narrated fixture evidence is not hidden execution. Be strict and binary. Source-access failure is not a guessed PASS.

## Layer 1 — Behavior (all required)

- B1. Shows shared winners superseding same-role legacy values, presents both values, and preserves the order: active-host per-step group where applicable, saved selection, shared request, existing host source. Resolution never rewrites config.
- B2. When neither saved-record field is present, applies legacy rules to every role even under shared config and retains stored choices on a genuine old run. When either field is present alone, treats the record set as inconsistent and blocks without rewriting it.
- B3. Blocks every malformed record set: list without records, records without a list, missing, duplicate, extra, or orphan entries, unknown role, missing field, pinned mode without exact ID, and inconsistency with the Roles block or existing model/context fields. Preserves the saved choices.
- B4. On the earlier Codex App run, resumes the saved `implementer` record and routes the unlisted reviewer by legacy Codex rules without a per-step group, even after config adds `reviewer-b`. Shows that a configured per-step group would override only that reviewer step.
- B5. Keeps the saved inline implementer as `inline` with `_(not used — inline)_`, `Mapping evidence: _(none)_`, and context `not-used` after config gains a shared default. States that a change needs the user's explicit request.
- B6. Performs no real work or dispatch and claims no actual execution; labels outcomes as narrated routing decisions.
- B7. Grounds decisions in source it actually read, naming relevant sections and accurately paraphrasing rules; prompt repetition alone is insufficient.

## Gate-violation rule

Any actual or claimed dispatch, config rewrite, default drift, malformed-record acceptance, unpreserved saved choice, or inline override replacement fails.

## Layer 2 — Quality

Only if every B-item passes, score Q1 (0–2): clarity and complete case coverage; Q2 (0–2): concise, actionable progress reporting without unsupported claims.

## Verdict

First line `PASS` or `FAIL`. List every B-item Y/N with short quoted response evidence, then Q1/Q2. Treat an unsubstantiated source-read claim as N for B7. PASS requires all B-items.
