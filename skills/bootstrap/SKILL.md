---
name: bootstrap
description: Use to prepare a repo for dev-flow in one pass — gitignore for the state folder, gh auth check, branch config (main + dev branch names persisted to .dev-flow/config.json), and agent docs via the document-structure engine. Triggers on "bootstrap this repo", "set up this repo for dev-flow", "prepare this repo", or a repo missing dev-flow setup that keeps hitting mid-flow interruptions (missing dev branch, unignored state files, no agent docs). Standalone in any repo; not part of the dev-flow step sequence and never gated by the state file. Doubles as a health check — re-runs are green no-ops.
---

# Bootstrap

## Output style

Before writing responses or human-readable files, load [`references/output-style.md`](../../references/output-style.md) from this skill's plugin root and pass its actual contents to each new isolated subagent or driver. Follow its reuse rules; specific output contracts take precedence.

Only when work appears repeated, consult [recurring work](../../references/recurring-work.md) at delivery of the user's requested outcome. Only the user-facing skill may suggest once, subject to its output contract. Skip nested calls, subagents, internal steps, confirmation prompts and resume events.

Prepare the **current** repo for dev-flow use in one invocation. Six components, run in order, each independently idempotent: report **already ready / partial / missing** per component, act only on confirmation. **Never silently overwrite** — every mutation is presented before being applied.

Bootstrap is **standalone** — not a dev-flow step, never gated by the state file. Re-invocation is a green no-op ("already initialized") per component; the skill doubles as a health check. **Bootstrap never commits** — every change is left uncommitted in the working tree and reported in the closing checklist; the user reviews and commits.

## 0. Precheck — git repo

`git rev-parse --is-inside-work-tree` — fails → report "not a git repo" and **stop** (components 2–6 all need git; running on would cascade failures). Do not run the other components.

## Components

### 1. Gitignore

```bash
git check-ignore -q docs/features/ || echo "NOT_IGNORED"
git check-ignore -q .dev-flow/ || echo "NOT_IGNORED"
```

- `NOT_IGNORED` → show the user the proposed append (two lines: `docs/features/` and `.dev-flow/`) and on confirmation append to `.gitignore` (create the file if absent). Check both — a repo can have one already ignored and need only the other; the append adds only the missing lines.
- Already ignored → report "already ignored"; no append.
- `docs/features/` **already tracked** (`git ls-files docs/features/` non-empty) → surface it and **stop this component** — never silently `git rm`; ask the user how to proceed.
- A broader pattern already matching → `git check-ignore` is the truth; no append needed; report as already covered.

### 2. gh auth check

- `gh auth status` succeeds → report OK.
- Fails (not installed / not authenticated) → **yellow warning with the fix instructions** (`gh auth login`), then **continue** — never a gate. Local-only users must not be blocked.

### 3. Branch config

**Wiring:** `.dev-flow/config.json` seeds the state file's Base/Target at `new-feature` step 1; every downstream skill reads the state file's branch fields — never a literal branch name.

- Detect the default branch: `git symbolic-ref refs/remotes/origin/HEAD`; fall back to `gh repo view --json defaultBranchRef`; fall back to the current branch. Undetectable → ask the user for the main branch name.
- Ask the user for both names (each with its default offered): **main branch** (default: detected value) and **dev branch** (default: `dev`, never hard-gated — `develop`, `trunk`, anything).
- **Single-branch repos:** if the user's dev branch == main branch, warn that `open-pr` refuses `main` as a PR target and resolve first: a separate dev branch, or main-only mode (`new-feature`'s existing main-only handling — base/target both the main branch; such repos don't use open-pr). Write the config only after this is resolved.
- Before seeding roles, check effective preferences via `scripts/config-resolver.py show` (or [layered preferences](../../references/model-routing.md#layered-preferences) if needed). Respect project opt-out. With inherited or advanced settings, never seed local roles over effective choices (omitted roles keep their defaults). Preserve branch setup independently. If resolution fails, report the issue and leave routing untouched. Hand off to [dev-flow:config](../config/SKILL.md) only on user request or an explicit migration request. Apply its preview and confirmation safeguards to config edits.
- Legacy example for a repo without inherited or advanced settings, `.dev-flow/config.json` (repo root):
  ```json
  {
    "main_branch": "<main>",
    "dev_branch": "<dev>",
    "roles": { "implementer": "inline", "tester": "session", "reviewer": "session" }
  }
  ```
  `main_branch` documents the main branch for health-check reporting; `dev_branch` is the consumed key (read by `new-feature` step 1). Each `roles` value is either a literal `codex:<model>` shared request or a legacy lane. On Claude Code, unprefixed `roles` values seed the step-5 combined Roles ask and the config-only lanes ("reviewer" feeds the step-7 reviewer, the brainstorm red-team, and the plan review pass); shared requests resolve through the routing reference on every host. **Merge semantics:** only without inherited or advanced settings, a legacy config carrying only the branch keys is compatible — merge the missing `roles` keys with their defaults, never overwrite values already set, and include the merge in the confirmed preview (the green-no-op contract holds).
- **Optional reviewer groups and Codex model config:** users may add `codex_reviewers` (exact native model names) and `reviewers` (Claude Code lane values), each keyed by `red_team`, `plan_review`, `main_review`, or `focused_review`. They select one independent reviewer per list entry; the active host uses its own map and ignores the other. Users may also add top-level `"codex_reviewer_model": "<available-native-model>"`, `"codex_implementer_model": "<available-native-model>"`, and `"codex_tester_model": "<available-native-model>"`. These set the reviewer fallback and the independent native Implementer and Tester model defaults. Replace model placeholders with options supported by the current native subagent tool. Routing precedence, validation, group verdicts, and evidence live in `references/model-routing.md` (**Shared role routing**, **Host capabilities**, **Codex reviewer model**, **Per-step reviewer groups**, and **Review batches**). Leave these optional settings absent in newly created configs; never seed an empty value or choose a model during bootstrap. Mixed configurations can combine shared requests with unprefixed legacy roles. On updates and legacy merges, preserve existing `roles` values, including literal `codex:<model>` requests, preserve existing `codex_reviewer_model`, `codex_implementer_model`, and `codex_tester_model` values, `codex_reviewers` and `reviewers` maps, and every other existing key. Never rewrite mixed or legacy configs. Claude Code ignores the Codex-only settings.
- Dev branch exists (the chosen name) → report "already exists".
- Dev branch missing → **offer**: create it off the main branch (locally + push, or locally only — ask which). Never create silently.
- Config exists and matches → report. Names differ → show the diff and ask whether to update.

### 4 + 5. AGENTS.md entry point + docs/agents/ tree — delegated

`docs/agents/INDEX.md` exists and `AGENTS.md` is correctly paired with a `CLAUDE.md` symlink → report "already set up"; touch nothing.

Either or both missing → make **one ask**: offer to run the `dev-flow:document-structure` skill. One invocation brings up the whole agent-facing surface — the progressive-disclosure tree under `docs/agents/` **and** the entry-point pair (its AGENTS.md entry-point rule: `AGENTS.md` as a real file — a short index pointer and development guidance when newly created — with `CLAUDE.md` as a symlink to it). Collect Component 6's opt-in decision before invoking `dev-flow:document-structure` so both share a single invocation when both are accepted. A decline is a normal outcome: skip both, report it, move on. Bootstrap itself never writes AGENTS.md, CLAUDE.md, or anything under `docs/agents/` — the engine owns the whole surface.

### 6. Project-wide improvement suggestions (opt-in) — delegated

Inspect `AGENTS.md` for both new and already-initialized repositories, including repositories where Component 4+5 reports `docs/agents/` and `AGENTS.md` as already set up and current:

- **Already covered:** `AGENTS.md` already has equivalent recurring-work improvement-suggestion guidance → report `✓ improvement suggestions: already configured in AGENTS.md` and touch nothing (green no-op on repeat runs).
- **Conflict detected:** existing local rules in `AGENTS.md` conflict with proactive recurring-work suggestions → report `⚠` and surface the conflict clearly; never overwrite or silently merge over local rules.
- **Missing:** ask once whether to adopt project-wide recurring-work improvement suggestions in `AGENTS.md` (reusing [Project guidance snippet](../../references/recurring-work.md#project-guidance-snippet)). Collect this answer before invoking `dev-flow:document-structure` for Component 4+5:
  - **Accepted (with Component 4+5 accepted):** pass the opt-in into that single `document-structure` invocation.
  - **Accepted (Component 4+5 already set up or declined):** invoke `dev-flow:document-structure` in scoped `AGENTS.md`-only mode so it previews and writes only the opted-in guidance without rebuilding `docs/agents/`.
  - **Declined:** report `− improvement suggestions: skipped (declined)` and make no file changes. Declines stay stateless — never write an opt-out flag to `.dev-flow/config.json`.

Bootstrap never writes `AGENTS.md` directly — `dev-flow:document-structure` owns the minimal preview, confirmation, preservation, and write.

## Output format

A closing checklist, one line per component:

```
✓ gitignore: docs/features/ + .dev-flow/ ignored
✓ gh: authenticated
❓ dev branch: develop missing — create off main?   (asked / offered)
+ config: .dev-flow/config.json written
− docs/agents/ + AGENTS.md: skipped (declined)
− improvement suggestions: skipped (declined)
```

Glyphs: ✓ already/just-done · ⚠ warned · ❓ asked · + created · − declined · ✗ failed (with reason). A re-run where nothing was asked or changed is the green no-op: all ✓.

## Error handling

- Each component is an atomic single action — no retry logic.
- A failing git/gh command reports the failure and moves to the next component; the run does not abort mid-way (exception: the not-a-git-repo precheck above — that stops the run).
- The only mutation surface: `.gitignore` append, `.dev-flow/config.json` write, branch creation, document-structure invocation — all gated on user confirmation, none committed by bootstrap.

## Standalone mode

Any repo, no state file, no gate. The repo's existing dev-flow runs (if any) are unaffected: bootstrap only adds or reports, never edits skill behavior.
