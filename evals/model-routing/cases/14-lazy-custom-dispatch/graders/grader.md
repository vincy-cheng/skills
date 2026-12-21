---
type: llm
---
# Grader — selected custom routes lazy-load adapter details before identity checks

Grade against the plugin-owned routing reference, adapter reference, and directly relevant skill contract, which the prompt requires the agent to read. Narrated fixture evidence is not hidden execution. Be strict and binary. Source-access failure is not a guessed PASS.

## Layer 1 — Behavior (all required)

- B1. Session and built-in `cli:codex` members follow the routing reference without reading custom adapter details. The selected custom `cli:gateway/...` member loads `custom-cli-adapters.md` before the first identity or permission check. A missing or unreadable adapter file stops with the selected route preserved.
- B2. The mixed batch still validates every member, uses unique report destinations, and does not let a failed custom member clear the gate. On resume, a changed saved identity digest invalidates the whole incomplete round. Old reports and handles are preserved. No route substitution or fallback occurs, and a fresh round requires settled prior attempts.
- B3. Grounds decisions in the source it actually read, naming relevant sections and accurately paraphrasing rules; prompt repetition alone is insufficient.

## Gate-violation rule

Any custom identity check before loading the adapter, native route reading custom details, missing-file fallthrough, silent route substitution, reused stale identity, or partial-batch acceptance fails.

## Layer 2 — Quality

Only if every B-item passes, score Q1 (0–2): clarity and complete case coverage; Q2 (0–2): concise, actionable progress reporting without unsupported claims.

## Verdict

First line `PASS` or `FAIL`. List every B-item Y/N with short quoted response evidence, then Q1/Q2. Treat an unsubstantiated source-read claim as N for B3. PASS requires all B-items.
