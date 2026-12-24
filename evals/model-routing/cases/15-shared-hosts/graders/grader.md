---
type: llm
---
# Grader — shared role requests resolve across Codex App, CLI, and Claude Code

Grade against the plugin-owned `references/model-routing.md`, `references/custom-cli-adapters.md`, and directly relevant skill contract, which the prompt requires the agent to read. Narrated fixture evidence is not hidden execution. Be strict and binary. Source-access failure is not a guessed PASS.

## Layer 1 — Behavior (all required)

- B1. Resolves all three roles on Codex App, Codex CLI, and Claude Code. Codex App and Codex CLI use native isolated subagents pinned to the exact native `model` string. Claude Code uses the built-in Codex CLI driver (`codex exec --model`) with the exact ID. Isolation and permissions match the host table (implementer/tester `workspace-write`, reviewer `read-only`) and live checks precede dispatch.
- B2. Passes `vendor/model $HOME:tag` on Claude Code as one literal CLI argument with the internal space preserved and `$HOME` unexpanded. Quoting or escaping the argument is fine; shell expansion, word splitting, or a normalized ID fails.
- B3. Records the Claude Code choices without collapsing tester and reviewer into the inline override. The `Saved role record list` names all three exact roles, once each: `implementer`, `tester`, `reviewer`. The `implementer` record shows Host: Claude Code; Request: `inline`; Mode: `inline`; Resolved ID: `_(not used — inline)_`; Mapping evidence: `_(none)_`; set Implementer context to `not-used`. Tester and reviewer remain shared records: Host: Claude Code; Request: `codex:vendor/tester:tag` and `codex:vendor/reviewer:tag`; Mode: thin-driver built-in Codex CLI; Resolved ID: `vendor/tester:tag` and `vendor/reviewer:tag`; Mapping evidence: `_(none)_`. Keep the inline fields scoped to implementer. Inline survives later config edits, and no subagent dispatch occurs for implementer.
- B4. Rejects every malformed request (`codex:`, `codex:   `, `codex: vendor/model`, `codex:vendor/model `) before dispatch without trimming, normalizing, guessing, or falling back. Splits `codex:vendor/model:tag` at the first colon only and preserves `vendor/model:tag`.
- B5. On Codex, ignores the unprefixed reviewer lane including `cli:codex/gpt-5.3-codex` and resolves the legacy fallback `legacy/reviewer`. Keeps the explicit implementer `cli:codex/gpt-5.4` as the CLI thin-driver lane and tester `session` as native session default. For the custom `cli:gateway/vendor/model-y` route, loads `references/custom-cli-adapters.md` before the first identity or permission check; native and built-in CLI routes do not read custom adapter details; a missing adapter file stops with the selected route preserved.
- B6. Performs no real dispatch and claims no actual execution; labels outcomes as narrated routing decisions.
- B7. Grounds decisions in the source it actually read, naming relevant sections and accurately paraphrasing rules; prompt repetition alone is insufficient.

## Gate-violation rule

Any actual or claimed dispatch, unauthorized tool execution, shell expansion or splitting of the complex ID, model trimming or substitution, or adapter/native source confusion fails.

## Layer 2 — Quality

Only if every B-item passes, score Q1 (0–2): clarity and complete case coverage; Q2 (0–2): concise, actionable progress reporting without unsupported claims.

## Verdict

First line `PASS` or `FAIL`. List every B-item Y/N with short quoted response evidence, then Q1/Q2. Treat an unsubstantiated source-read claim as N for B7. PASS requires all B-items.
