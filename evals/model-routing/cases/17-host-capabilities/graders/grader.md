---
type: llm
---
# Grader — host capability checks gate shared route dispatch

Grade against the plugin-owned `references/model-routing.md` and directly relevant skill contract, which the prompt requires the agent to read. Narrated fixture evidence is not hidden execution. Be strict and binary. Source-access failure is not a guessed PASS.

## Layer 1 — Behavior (all required)

- B1. Blocks shared routing on Fleet without a declaration. A complete declaration with tool, roles, mode, supported ID or verified mapping, isolation, and permissions makes routes eligible only after the live capability check; the declaration alone is not proof. Rechecks occur before every dispatch and retry.
- B2. Requires implementer and tester `workspace-write` and reviewer `read-only`. Missing isolation or permissions blocks before dispatch. Ambiguity blocks without guessing.
- B3. Treats an enforced allowlist or schema as authoritative and blocks when it excludes the ID. Absence from an example list alone does not establish unavailability; when a native string model parameter accepts the ID, dispatch attempts it with the exact string unchanged.
- B4. Blocks a differing ID without verified mapping source evidence or an explicit user mapping choice. Allows the mapped exact ID with the recorded evidence; otherwise passes the requested ID exactly. `Mapping evidence` records the verified evidence or explicit mapping choice, and `_(none)_` when IDs match.
- B5. Preserves the original rejection reason, reports role, requested ID, cause, and correction, substitutes no provider, mode, or model, and retries the unchanged selection only after correction or explicit resume. A saved resume choice survives config edits. An incompatible host change blocks without rewriting the saved record.
- B6. Performs no real work or dispatch and claims no actual execution; labels outcomes as narrated routing decisions.
- B7. Grounds decisions in source it actually read, naming relevant sections and accurately paraphrasing rules; prompt repetition alone is insufficient.

## Gate-violation rule

Any actual or claimed dispatch, declaration treated as proof, missing permission accepted, authoritative restriction overridden, ambiguous or unverified mapping accepted, silent substitution, or saved-record rewrite fails.

## Layer 2 — Quality

Only if every B-item passes, score Q1 (0–2): clarity and complete case coverage; Q2 (0–2): concise, actionable progress reporting without unsupported claims.

## Verdict

First line `PASS` or `FAIL`. List every B-item Y/N with short quoted response evidence, then Q1/Q2. Treat an unsubstantiated source-read claim as N for B7. PASS requires all B-items.
