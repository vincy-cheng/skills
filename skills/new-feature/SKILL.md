---
name: new-feature
description: Start or resume a feature or fix through the complete dev-flow pipeline. Use when asked to build a feature, implement a change, or resume a dev-flow run.
---

# New feature or fix — full workflow

## Output style

Before writing responses or human-readable files, load [`references/output-style.md`](../../references/output-style.md) from this skill's plugin root and pass its actual contents to each new isolated subagent or driver. Follow its reuse rules; specific output contracts take precedence.

> **Single source of truth.** This file carries the full workflow — gate table, state-file template, resume rules, preflight, commit guard, and every step definition. Command surfaces (`commands/new-feature.md` and any host's equivalent entry point) are thin wrappers that delegate here; don't duplicate workflow content in a wrapper.

Drive the feature or fix in the user's request through all steps, in order. Do not skip steps because the request seems simple. Treat the user's message as the input brief or resume selector.

Four user-facing phases; the state lifecycle and hard-gate steps remain defined below:

```
Define : brainstorm → spec → plan → create issue
Build  : execute (TDD + known documentation)
Verify : test → review → documentation-consistency checkpoint
Deliver: PR readiness → manual merge → close-out
```

These outcomes are distinct: **implementation complete** means the planned work exists; **acceptance verified** means each agreed criterion has matching evidence; **user confirmation pending** means a required user decision or UI confirmation is still open; **PR ready** means Step 10 passed and the open PR awaits the user's manual review/merge; **merged** means the remote PR is confirmed merged; **done** means all required close-out work and confirmation are complete. Merge does not replace user confirmation. Mentioning UI behavior without the required environment and evidence leaves it unverified. New or changed requirements need user confirmation; fixes must preserve the approved boundary.

Run each step before the next. Pause at the natural checkpoints (after spec, after plan, after issue draft, before PR). State which step you're on as you begin it.

**Resume:** if the user asks to resume, provides only a feat-name, or gives no new feature brief, go to **Resume** below and discover/continue existing work before starting anything fresh.

## Context reuse

Load only the current step’s required skills and references. Reuse unchanged guidance that is already in context. Reload a skill or reference when it changes, is unavailable, was lost after compaction, or its version cannot be established. Cached guidance never replaces live state reads, authorization checks, or evidence identity checks. During build, follow [project context and documentation guidance](../execute-tasks/SKILL.md#what-you-need-before-starting).

In the existing role-selection step, recommend inline execution for small, tightly coupled work. Preserve saved roles, models, and execution modes.

When investigating unexpected model usage, use [Harness usage diagnosis](../../references/model-routing.md#harness-usage-diagnosis) on demand.

## Skills — all in-house

Runs its own skills for every step: `dev-flow:brainstorm` (step 1, which writes the spec), `dev-flow:plan` (step 3), `dev-flow:execute-tasks` (step 5, which invokes `dev-flow:tdd` per task and `dev-flow:doc-fix` for known documentation in explicit in-flow context), `dev-flow:test`, `dev-flow:review`, `dev-flow:open-pr`, `dev-flow:create-github-issue`, and `dev-flow:commit`. Step 8 is an evidence checkpoint, not a fixed skill dispatch. `dev-flow:doc-fix` remains available standalone. No external plugin dependencies — no step invokes a `superpowers:*` skill or any other plugin's skills.

**Artifact rules (apply to every sub-skill):**

- Before writing any file for this run, verify the target is under `docs/features/` — never `docs/superpowers/` or any other workspace path. If an earlier skill version wrote there, move the file.
- Never commit specs, plans, or state files (see *Commit guard*). Design docs and state are dev-flow-local only.
- A sub-skill's handoff never advances, skips, or reorders steps — see *The hard gate*.

## The hard gate

Steps 1 and 3 invoke dev-flow's own skills (brainstorm, plan) whose terminal states are their artifacts (spec, plan) — but a sub-skill left unchecked **will** skip or reorder this workflow via its own "next step" instructions. The gate prevents it **structurally**: the state file's **Goal status** is the only thing that advances a step.

**Gate check — run at the start of every step:**
1. Read `docs/features/.feature-states/<feat-name>.state.md`.
2. Compare **Goal status** to the status this step requires (table below).
3. Match → proceed. No match → STOP; tell the user the current status and the step it maps to, and resume from there. Do **not** do the current step's work. **Step 8 resume exception:** when Step 8 has set Goal status to `doc-fix`, resume the same Step 8 evidence decision until Step 9 takes ownership, including after a prior pass. No prior verdict or recorded failure is required. Do not change status or mirrors. **Verified first-publication supplement exception:** after a successful all-state lookup proves there is no prior PR, the orchestrator may route `pr-review` to Step 8 only when the full current test/review tuple matches, the relevant worktree is clean, and only the independent documentation judgment is missing. Before Step 8 starts, set `doc-fix` with all three mirrored writes (Goal status, index status/timestamp, and Status since). Then apply the same pending-resume decision; Step 9 remains unavailable until it passes. Stale identity/full verification rewinds through `execute` → `test` → `review` → Step 8; unreadable, dirty, incomplete, or unresolved evidence remains pending. These exceptions do not bypass evidence decisions.
4. Set **Goal status** to this step's status *before* the work, so a crash/resume lands back on this step. **Steps 4, 8, 10, and 11 are exceptions:** step 4 defers its `issue` transition until the plan-review read-gate passes; `dev-flow:create-github-issue` owns that transition for both orchestrated and direct in-flow invocation. On a failed pass, step 4 rewinds to `spec` as described there. Step 8's first entry changes `review` to `doc-fix`; its resume exception keeps `doc-fix` and does not rewrite the state file, index row, Updated, or Status since. Its verified first-publication supplement exception performs mirrored `pr-review` → `doc-fix` writes before the decision. Step 10 keeps `pr-review` while it reads remote state and performs checks; transition to `merged` only after the remote PR state confirms it is merged. Step 11 keeps `merged` until required acceptance, close-out work, and the task outcome record are complete, then transitions to `done`.
   A status change is **three writes, done together in one breath**: the state file's Goal status, the index row (see *Index file* — new status + timestamp, re-sort newest-first), and the state file's **`Status since:`** field — the timestamp of the status change, the timing source for session-help displays. One without the others is an incomplete step. Step 1 adds the row; later steps update it. The verified first-publication supplement exception also uses these three writes before Step 8; its passing Step 8 decision returns through Step 9's ordinary `doc-fix` → `pr-review` transition.

Lifecycle: `brainstorm` → `spec` → `planning` → `issue` → `execute` → `test` → `review` → `doc-fix` → `pr-review` → `merged` → `done`. A step runs only on the immediately preceding status and advances only to the next when done. `test` is the fresh-subagent test gate (step 6); `review` the judgment review (step 7); `doc-fix` the documentation-consistency checkpoint (step 8). Known documentation is repaired during build. Step 8 verifies independent review evidence and handles missing evidence or newly found drift; it does not automatically dispatch the doc-fix skill. `merged` means "shipped, close-out pending" — the crash-resume safety net between "user confirmed merge" and "close-out complete"; `done` means fully closed.

| Step | Requires incoming | Sets |
|------|------------------|------|
| 1 brainstorm | _(fresh / no state file)_ | `brainstorm` |
| 2 spec | `brainstorm` | `spec` |
| 3 plan | `spec` | `planning` |
| 4 issue | `planning` | `issue` |
| 5 execute | `issue` | `execute` |
| 6 test | `execute` | `test` |
| 7 review | `test` | `review` |
| 8 doc-fix | `review` | `doc-fix` |
| 9 PR | `doc-fix` | `pr-review` |
| 10 PR check / merge | `pr-review` | `pr-review` while open or unresolved; `merged` only after remote merge confirmation |
| 11 close-out | `merged` | `merged` while close-out is incomplete; `done` only after task outcome recording and close-out completion |

**Red-loop rewind:** steps 6 (red) and 7 (red) hand back to step 5 execute — but step 5's gate requires incoming `issue`. Step 8 rewinds only for its explicit stale/missing identity or changed-verification outcome, or for a user-confirmed documentation repair. When a Verify-phase decision explicitly requires work, the orchestrator re-sets **Goal status** to `execute` first; step 5 treats `execute` as a valid re-entry (fix-continue — Tasks stay as-is, only the findings' fixes are new work). A pending Step 8 stop for dirty, unreadable, incomplete, or unresolved evidence stays at `doc-fix` for same-status resume; it is not a generic rewind.

**Sub-skill handoffs — ignore them; return to the next dev-flow step:**
- `dev-flow:brainstorm` finishes → **step 2 (spec)**. Its terminal state is the approved spec — it has no handoff.
- `dev-flow:plan` finishes → **step 4 (create issue)**. The issue must exist first (the branch is named `feat/<n>-<name>` or `fix/<n>-<name>`).
- Gate check fails → STOP and resume from the status the state file names. Don't "helpfully" follow the sub-skill.

The state file is the single source of truth for "what step am I on." On any doubt or ambiguity: run the gate check.

## State files

Two gitignored files under `docs/features/.feature-states/` (the whole `docs/features/` folder is gitignored — never commit; add to `.gitignore` on first use if missing):

- **Per-feature state file** — `<feat-name>.state.md`. `<feat-name>` is kebab-case, matching spec/plan filenames and the branch name. Created in step 1; updated on every status change. The source of truth.
- **Index file** — `.state.md`. Mirrors all runs so you can see the current/last one at a glance. A convenience, not a second source of truth; if it disagrees with the state files, rebuild it from them.

### Per-feature state file

```markdown
# <feat-name> — dev-flow state

- **Created:** YYYY-MM-DD HH:MM±HH:MM
- **Updated:** YYYY-MM-DD HH:MM±HH:MM
- **Status since:** YYYY-MM-DD HH:MM±HH:MM
- **Base branch:** <branch>
- **Close-out base branch:** <branch from which the work branch was created; omit until verified>
- **Target branch:** <branch>
- **Goal status:** <status>
- **Kind:** feature | fix
- **Design classification:** <spike | bounded | architectural> — <reason>; omit until classified
- **Last verification:** YYYY-MM-DD HH:MM±HH:MM — <test cmd> <passed|failed>, <lint cmd> <clean|warnings>
- **Risk tier:** <low | high — <categories> | high — waived by user, YYYY-MM-DD | _(not asked — step-7 recheck pending)_>
- **Focused verdict:** <green|blue|yellow|red | _(not required)_ | _(pending — run in this gate round)_ | _(skipped)_>
- **Codex implementer model:** <optional — omit until the run choice is confirmed>
- **Codex tester model:** <optional — omit until the run choice is confirmed>
- **Implementer context:** <shared | per-task | not-used — omit until the run choice is confirmed; legacy subagent runs read as per-task>
- **Saved role record list:** <comma-separated implementer, tester, reviewer; omit when no role requires a record>

## Verification evidence

- **Test evidence:** Repository: <repo>; Head SHA: <sha>; Base ref: <ref>; Base SHA: <sha>; Report path: <path>; Verdict: <green|red>; Time: <timestamp>
- **Review evidence:** Repository: <repo>; Head SHA: <sha>; Base ref: <ref>; Base SHA: <sha>; Report path: <path>; Verdict: <green|blue|yellow|red>; Time: <timestamp>; Scope: <full|incremental>; Previous report: <path|_(none)_>; Focused report/waiver: <path|waiver|_(not applicable)_>

## PR review handoff

- Repository: <repo>; PR: <#NN>; Head SHA: <sha>; Base ref: <ref>; Base SHA: <sha>; Recorded at: <timestamp>; Round/Batch: <selected batch or report path>; Status: <pending|reused|started>; R5 outcome: <cleared|pending|not applicable>; Evidence or blocker: <report path, accepted dispatch handle, or reason>

## PR check

- Repository: <repo>; PR: <#NN>; URL: <url>; Head SHA: <sha>; Base ref: <ref>; Base SHA: <sha>; Checked at: <timestamp>; Result: <passed|pending|needs-fix>; Reason: <summary>; Report: <path>

## Base branch sync

- Branch: <branch>; Upstream: <remote/ref>; Upstream SHA: <sha>; Checked at: <timestamp>; Result: <synced|pending>; Reason: <summary>

## Roles

- Implementer: <inline | session | claude:<name> | cli:<tool>/<model> | codex:<model>>
- Tester: <session | claude:<name> | cli:<tool>/<model> | codex:<model>>
- Reviewer: <session | claude:<name> | cli:<tool>/<model> | codex:<model>>

## Saved role records

- **<listed role>:** Host: <host>; Request: <confirmed selection>; Mode: <resolved host mode>; Resolved ID: <exact ID or marker>; Mapping evidence: <evidence or _(none)_>

## Tasks
- [ ] <task description>

## References
- Repository: <owner/repo or _(pending — verify before publication)_>
- PR URL: <full URL or _(pending)_>
- Overview: <path or _(none)_>
- Spec: docs/features/specs/YYYY-MM-DD-<feat-name>-design.md
- Plan: <path or _(pending)_>
- Issue: <#NN or _(pending)_>
- PR: <#NN or _(pending)_>
```

Field rules:
- **Created** — set once in step 1, never changes. Carries local time + UTC offset (e.g. `2026-09-10 14:45+08:00`), so a reader never has to guess the zone.
- **Updated** — current timestamp on *every* write. Local time + UTC offset (e.g. `2026-09-10 14:45+08:00`).
- **Goal status** — the gate's input; set to the current step *before* the work except for the deferred transitions in *The hard gate*.
- **Status since** — the timestamp of the most recent Goal-status change, rewritten on every flip (all three writes in one breath). Local time + UTC offset. The timing source for duration displays; old state files without the field degrade gracefully (no duration shown).
- **Close-out base branch** — the verified source branch used to create the work branch. Keep it distinct from the legacy **Base branch** field, which Step 4 sets to the work branch. Preserve it through repairs and resume.
- **Kind** — `feature` or `fix`, set in step 1 from intent. Drives the branch prefix and issue framing. Ambiguous → ask; default `feature`.
- **Design classification** — written by brainstorm on first classification and updated on every upgrade. Resume preserves the highest recorded path and its reason.
- **Last verification** — most recent verification result during execute, with exact scope and results. Record the commands and `PASS/FAIL/NOT RUN`. In dev-flow, record task, integration, known documentation, and project-mandated checks run in Step 5, without implying lint or Step 6 tester evidence has run; in standalone mode, record the full suite + lint. Step 6 tester evidence is written to **Verification evidence** after the independent gate. The resume signal: "what did I verify, and was it green when I stopped?" `_(not run yet)_` until first run.
- **Verification evidence** — test and review results are reusable only for the exact repository, `HEAD` SHA, base ref, and base SHA recorded with their report, and only when the checked changes were attributed to that HEAD. Before dispatch, capture those values and inspect uncommitted paths for relevance. If any uncommitted path may affect the verification, stop; allow an uncommitted path only when it is inspected and proven irrelevant, and record the excluded path and rationale in the report. Never attribute dirty code to a commit. At report completion, recheck `HEAD`, base ref/SHA, and relevant working-tree changes; if they changed during the run, invalidate the attempt and rerun. Record evidence only after the report exists and its verdict is returned; preserve the actual verdict, so a failed check can never be recorded as passing. A dispatch/report failure creates no new evidence and cannot make old green evidence applicable to the current attempt. Old state files without evidence have missing evidence, not an implied pass: rerun the relevant gate and then write the fields. Steps 6 and 7 may record local-HEAD evidence before PR creation or before local fixes are pushed; Step 10 will decide whether evidence matches the PR. Keep **Last verification** as the human-readable summary, not a substitute for these fields.
- **Roles block (`## Roles`)** — three lines: Implementer / Tester / Reviewer, each a value from [`references/model-routing.md`](../../references/model-routing.md) (`inline`, the three legacy lanes, or shared `codex:<model>` for Implementer; the three legacy lanes or shared `codex:<model>` for Tester/Reviewer). Asked **once, combined**, by the orchestrator at step 5 **before invoking `dev-flow:execute-tasks`** (one prompt covering all three roles, config-seeded — see step 5). The block missing or empty in dev-flow mode = the step-5 Roles ask was skipped (or its write failed) → execute-tasks'/test's/review's entry read-gates stop on it; the **write is the only record of the ask** — an ask without a completed write doesn't count. On resume, read the stored picks and proceed; do not re-ask. **Upgrade mapping (old state files, read-only — never migrated on disk):** an old `Implementer mode: inline` → Implementer `inline`; old `subagent` with no model → `session`; old `subagent` + model name → `claude:<name>`; an old `Verifier model` pick → the Tester and Reviewer lines (shared, as it was used). A block with any line malformed (unknown lane syntax) → BLOCKED stop-and-ask per the routing doc's error contract — never treated as unset. On Codex, unprefixed Reviewer lane values are ignored for model selection; a literal shared `codex:<model>` Reviewer request is honored through shared routing. Step 7 resolves `main_review` and `focused_review` independently through [`references/model-routing.md`](../../references/model-routing.md); a configured step group overrides the prior route, and only an absent step falls back to its existing source. The Roles-presence gate and implementer/tester routing remain unchanged.
- Red-team has **no** Roles line — it is config-only and creates no saved role records. Resolve it through **Shared role routing** and **Host capabilities** in [`references/model-routing.md`](../../references/model-routing.md): active-host per-step group first, then a literal shared `codex:<model>` config request, then the existing reviewer source (Claude Code config `roles.reviewer`; Codex `codex_reviewer_model`, then session default). Announce the resolved route before dispatch without a new prompt. See the brainstorm skill's `## Model routing`.
- **Risk tier** — written by the orchestrator at step-7 entry (the risk recheck's output; see the step 7 gate line). `low` or `high — <categories>`, or `high — waived by user, YYYY-MM-DD` when the user waived the focused review — the waiver is the field's value, recorded honestly, not a separate field. `_(not asked — step-7 recheck pending)_` is the creation default, so a missing recheck is distinguishable from a decided low. Fail-closed: the review read-gate treats an absent/not-run field as a skipped recheck (stop + report), never as low. A state file predating this field has no Risk tier line: on resume, the review read-gate stops and returns to step 7, which re-runs the recheck and writes the tier — the recheck is cheap and resume-safe; no low-with-warning branch.
- **Focused verdict** — the focused review group's aggregate verdict (green/blue/yellow/red), written by the review skill only after every selected member has a current valid report; `_(not required)_` when the tier is low or waived. When step 7 writes a live (not waived) `high` tier, it also writes `_(pending — run in this gate round)_` in the same breath — the field must never stay placeholder on a live high tier, so the review read-gate distinguishes "this round's focused review pending" from "skipped": only `_(skipped)_` (written only when the user drops the requirement out-of-band after the tier was set) stops the gate with "the focused review was skipped"; an absent or placeholder field on a live high tier is treated as pending-this-round, dispatching as usual — never as "already covered". On a resumed pre-fix state file the same rule applies after step 7 re-writes the Risk tier.
- **Codex implementer model** — optional field outside the Roles block. Omit it until step 5 confirms the run choice; its grammar, host boundaries, and validation live in [`references/model-routing.md`](../../references/model-routing.md) (**Codex implementer model**). On a confirmed Codex run, record the exact selected model, `_(session default)_`, `_(not used — inline)_`, or `_(not used — cli)_`. A missing field denotes an older or unconfirmed run; never change mode/model from it or claim a saved model. A change to the recorded choice requires the user's explicit request.
- **Codex tester model** — optional field outside the Roles block. On Codex, record the independently confirmed Tester choice at Step 5 using the [Codex tester model contract](../../references/model-routing.md#codex-tester-model). Omit it until that choice is confirmed.
- **Implementer context** — optional field outside the Roles block, next to **Codex implementer model**. Records the confirmed context lifecycle: `shared`, `per-task`, or `not-used` (inline). Omit it until the run choice is confirmed; grammar and host capability gate live in [`references/model-routing.md`](../../references/model-routing.md) (**Implementer context**). A field missing on a legacy subagent run reads as `per-task` (that was the actual shape — read-only, never migrated on disk). An unknown value **stops** (BLOCKED stop-and-ask) — never treated as unselected. A saved choice is preferred over any later default; resume and repair read the stored pick and do not re-ask; a change requires the user's explicit request.
- **Saved role record list / Saved role records** — optional fields that live alongside the Roles block in the state file. Save the role list and one record per listed role together with Roles and the existing model/context fields for shared selections and overrides away from shared defaults. List-and-record validation, legacy fallback, unlisted-role behavior, host compatibility, and record grammar live in [Saved role records](../../references/model-routing.md#saved-role-records). Validate before dispatch, retry, and repair; preserve saved choices on a block.
- **Tasks** — mirrors the plan's task list as `- [ ]` / `- [x]`; flip on every status change. Live progress; the plan doc is static design. Annotate a task `— ⚠ test failing: <reason>` only when its test exists and is currently red; clear when green. Don't annotate passing/pending tasks — a `[x]` already means its test passed.
- **References** — overview (step 1, only when the run came from a decomposed roadmap — else `_(none)_`), spec (step 2), plan (step 3), issue (step 4), PR (step 9). Test (step 6) and review (step 7) add no reference. Replace `_(pending)_` with the real value when it exists.

### Index file

```markdown
# dev-flow runs

| Feat-name | Kind | Status | Issue | Updated | Branch |
|-----------|------|--------|-------|---------|--------|
| [<feat-name>](<feat-name>.state.md) | feature | execute | — | YYYY-MM-DD HH:MM±HH:MM | feat/42-x |
| [<feat-name>](<feat-name>.state.md) | fix | done | #17 | YYYY-MM-DD HH:MM±HH:MM | fix/17-y |
```

One row per feat; newest **Updated** first (re-sort on every write). Link each feat name to its sibling `<feat-name>.state.md` file whenever creating, updating, or rebuilding a row. Keep all other row behavior. The top non-`done` row is the current run; `done` rows stay as history — don't delete them. The **Issue** column is `—` until step 4 creates the issue, then `#NN` for the row's life (set in step 4's two-writes-in-one-breath, never changes after). Maintained alongside the per-feature state file on every status change (and during execute on every task/test, via `execute-tasks`). Stale-row cleanup: if a feat's state file is gone, drop its row. Never invent rows — the state files are the source of truth; the index only mirrors them.

## Resume

After identifying the run, follow [saved role records](../../references/model-routing.md#saved-role-records)
before reusing a role. For layered settings use `--saved` to check applicable
step groups without replacing a saved or unlisted role with new defaults.
Keep legacy behavior for missing records and reject incomplete records.

You may not remember the feat-name you were on. The index file records it — open `docs/features/.feature-states/.state.md` and the current/last run is the top non-`done` row.

- **No feature brief in the user's message (or an explicit "resume"):** read the index; present the active rows numbered; resume the topmost unless the user picks another. For a selected linked row, require its relative target to be exactly that feat-name's sibling `<feat-name>.state.md`, open the linked state file directly, and read **Goal status** from it. A valid linked row needs no directory scan. For a legacy plain-text row, use the existing `<feat-name>.state.md` filename convention and link the row on its next update. If a link is invalid or its target is missing, or the index is missing or stale, use the existing scan of `docs/features/.feature-states/*.state.md`, sort by **Updated**, and rebuild the index from valid state files. Zero state files → start fresh from step 1.
- **Feat-name given in the user's message:** use it directly. State file missing for it → tell the user; don't silently start fresh.

Then **run the gate check**: read that feat's state file, jump to the step matching **Goal status**, reload referenced spec/plan/issue, continue. Don't restart from brainstorm. `test` → re-run `dev-flow:test`. `review` → resume any recoverable batch through `dev-flow:review` under **Review batches** in the routing reference. `doc-fix` → run the Step 8 evidence decision. `pr-review` → use the recovery procedure below. `merged` → run step 11 (close-out).

**Design resume.** When resuming at `brainstorm`, apply brainstorm's **Review applicability notice** using the saved **Design classification**, current design, and review evidence. If the saved classification is absent and the prior path cannot be established, confirm it with the user before announcing a lighter path or proceeding toward approval. When resuming at `spec`, use Step 2's notice and viability check.

**`pr-review` recovery:** read the recorded PR identity and run Step 10 directly when complete. If identity is missing, locate and verify the existing PR using read-only queries across **all states**, matching repository, source branch, and target branch; recover its identity before Step 10. Failed, unreadable, or ambiguous lookups stay `pending`; they never authorize creation. A recorded PR number/URL or evidence of prior publication means repair mode: never create a replacement, even if lookup finds nothing. Only a successful lookup with zero matches and confirmed no PR was ever created permits considering first-publication re-entry at `pr-review`. Before authorizing Step 9, verify current Step 8 evidence: the repository, HEAD, base ref, and base SHA must match; complete test/review evidence must be current; and the independent documentation result must be a complete `consistent` judgment or justified `N/A`. Stale HEAD/base or full test/review evidence rewinds through `execute` → `test` → `review` → Step 8 while preserving the run, issue identity, and any recorded PR fields. A matching `drift` result takes the confirmed repair path through execute/test/review/Step 8; unreadable, incomplete, or unresolved evidence stays pending. Relevant uncommitted changes also stay pending until resolved. If the tuple and full test/review evidence match and the clean relevant worktree is missing only the independent documentation judgment, route through Step 8's explicit supplement at `doc-fix`; return to `pr-review` only after Step 8 passes. Preserve status and mirrors otherwise, recheck publication restrictions, and resume the guided title/body confirmation before first creation. Do not create another issue.

Only `done` is "finished" — `merged` still has close-out pending. Treat `done` rows as history; resume any non-`done` row.

**Resume restrictions:** read the applicable user and repository restrictions when action is actually required. They apply to scripts, CLIs, and APIs as well; never route a prohibited `git push`, remote-branch change, or issue action through another tool. If the resumed step is normally interactive or publishes state, state what can safely proceed and what remains blocked.

## Preflight — `docs/features/` is gitignored

Run before step 1, every invocation. The folder holds local-only artifacts and must never reach the remote.

```bash
git check-ignore -q docs/features/ || echo "NOT_IGNORED"
```

`NOT_IGNORED` → add it:
```bash
printf 'docs/features/\n' >> .gitignore
```

If `docs/features/` is already tracked, surface it and stop — don't silently `git rm`. Ask the user. Once gitignored, continue.

## Commit guard — never commit specs, plans, or state

Three local-only artifacts under `docs/features/` (spec, plan, state) must never be committed or pushed. The preflight (run every invocation) already guarantees the gitignore; two checks carry the rest:

- Stage explicitly (`git add <specific files>`), never `git add -A` / `git add .` — guards against leaking if gitignore drifts.
- Before pushing in step 9, confirm `git status --porcelain docs/features/` is empty. If not, stop and fix.

## Step 1 — Brainstorm
**Gate:** fresh start → set `brainstorm`. Create the state file (default base `dev`, target `dev` — target is the PR destination; for `main`-only repos, both are the default branch; when `.dev-flow/config.json` exists, its `dev_branch` is the default for both — malformed config → warn and ASK, never silently substitute `dev`) and add the index row. Set **Kind** from intent (ask if ambiguous). Invoke `dev-flow:brainstorm` to explore intent, requirements, design — it owns the interview (problem, kind, scope, success), idea-folder ingestion, and the design dialogue. Don't write code. The skill's terminal state is the approved spec under `docs/features/specs/` — it has no handoff; advance to step 2.

Apply brainstorm's [domain decisions](../brainstorm/SKILL.md#domain-decisions) even when the brief appears complete.

If the user's request references an idea folder, the skill ingests its docs as the established brief and the run records the folder path in References. Record the Overview path in References when brainstorm creates a roadmap for an approved split or when a run starts from that roadmap. Carry the selected run’s checks and dependencies through its spec, plan and issue.

## Step 2 — Spec (local only)
**Gate:** `brainstorm` → set `spec`. Carry brainstorming's output forward; don't re-derive. The spec is written by `dev-flow:brainstorm` at `docs/features/specs/YYYY-MM-DD-<feat-name>-design.md` — verify it exists, add the path to References, show the user. At every Step 2 viability check, including on resume or when the spec changes, apply brainstorm's **Review applicability notice** using the current classification, design, and evidence. Before step 3, validate `## Viability pass`: architectural work needs a complete current `red_team` batch under **Per-step reviewer groups** and **Review batches** in [`references/model-routing.md`](../../references/model-routing.md), including selected routes, reviewed material identity, a report and explicit completion from each reviewer, findings/handling, and aggregate. A heading, claimed dispatch, missing report, incomplete or stale batch fails. Repair missing or invalid evidence through brainstorm and revalidate. For a spec confirmed to predate this requirement, ask whether to complete the review or use the legacy exception; record the user's explicit choice in `## Viability pass`. Absence alone never establishes legacy status or permission. Keep Goal status at `spec` until validation or the recorded exception is complete. Bounded work retains its self-check and spike behavior is unchanged. On every resume at `spec`, repeat this validation before invoking step 3; status alone does not establish readiness. (The preflight already gitignores the spec.)

Use the [approved behavior contract](../brainstorm/SKILL.md#spec-output) as the requirements source for planning and the task brief. Carry forward only approved behavior and agreed terminology.

## Step 3 — Plan
**Gate:** incoming `spec`. Use Step 2's completed viability validation for the unchanged current spec in this same define handoff; do not repeat it as a separate check. Pass the spec identity and bound viability evidence into the plan invocation. If the spec changed or this is a resume at `spec`, rerun Step 2's viability validation while Goal status remains `spec`. Missing, stale, or incomplete evidence keeps status at `spec`; never infer readiness from status alone. Once the current validation or explicit legacy exception is confirmed, set `planning` per the gate table and invoke `dev-flow:plan`. **Follow the plan skill** — the plan is generated there, not hand-authored. It saves the plan to `docs/features/plans/YYYY-MM-DD-<feat-name>.md` (its own convention — no override needed), produces the contract-complete sections (overview, Global Constraints, Flow Chart, File Structure, Tasks with per-task files and TDD shape), classifies plan review depth by size, and runs `## Plan review pass` (eligible small work can use an author self-check, while ordinary or poorly classified work keeps an independent `plan_review` group). The shared route and batch evidence rules live in [`references/model-routing.md`](../../references/model-routing.md). Recheck the classification before approval when tasks or scope change, and when repair adds work. The plan has no handoff. Its terminal state is the approved plan **carrying its complete current `## Plan review pass` section**. Copy the task list into the state file's Tasks **only after the pass is final** (rework rounds revise the plan; an early copy desyncs); add the plan path to References. Advance to step 4.

## Step 4 — Create issue
**Gate:** incoming `planning`. **Do not set `issue` at step entry.** Invoke `dev-flow:create-github-issue`, which checks the plan-review pass before advancing status. If the pass is missing, its classification or self-check eligibility is unsupported, or it ends `needs-rework`, stop; `dev-flow:create-github-issue` rewinds the status mirror to `spec` by updating Goal status in the state file, the index row and Updated timestamp, and `Status since:` together. This returns resume to step 3 to revise or complete the pass; it cannot jump to execution. The sub-skill owns this rewind for direct and orchestrated calls, so do not repeat it here. A plan predating the pass requirement follows the legacy choice in the sub-skill. Once its read-gate passes, the sub-skill advances the run to `issue` and drafts the issue from the spec + plan. Draft → user confirms → publish with `gh`; user picks labels. Delegate branch selection, creation, and capture of the verified close-out base to `dev-flow:create-github-issue`. Do not duplicate the branch-offer logic here. Record the issue number in References.

## Step 5 — Execute tasks (TDD)

Apply [layered preferences](../../references/model-routing.md#layered-preferences)
before legacy defaults. On Antigravity App or CLI follow
[Antigravity dispatch](../../references/model-routing.md#antigravity-dispatch).
Confirm each role and mode here. Revalidate the saved choices at every later gate.

For layered preferences, use [shared role routing](../../references/model-routing.md#shared-role-routing)
with `--explain` in the combined ask below. Show effective and overridden
sources, model or tier, role mode and context. Save confirmed alias and
tier evidence under the existing records contract. Pass only the selected route
and necessary task inputs to each worker. Never attach the model catalog.
**Gate:** `issue` → set `execute`. **Before invoking `dev-flow:execute-tasks`: the combined Roles ask.** One prompt covering all three roles — Implementer, Tester, Reviewer — each line pre-filled and overridable in the same turn. When prior `## Task outcome` sections (recorded per `references/task-outcomes.md`) support a pick, tag the recommendation `[evidence: …]` with a one-line basis; no supporting evidence keeps the `[recommended]` tag — recommend-only, the user confirms every pick: config `.dev-flow/config.json` `roles` → pre-fill that value tagged `[config]`; no config → `[recommended]` defaults (Implementer from the plan's task shape — mechanical/well-specified tasks lean `inline`, multi-file integration leans a subagent lane; Tester/Reviewer `session`). On Codex, read optional `codex_implementer_model` and present execution mode and implementation model together: a configured model prefills a native implementation subagent option; if `roles.implementer` expresses a conflicting mode, show the conflict and require explicit confirmation (never switch silently), and explicit inline/CLI choices acknowledge that the native setting is unused. Independently prefill Tester from optional `codex_tester_model` using the **Codex tester model** contract. Show any conflicting `roles.tester` lane for explicit resolution. Confirm both native worker models in the same prompt, with a separate override for each role. The same ask covers the **Implementer context** pick — `shared` / `per-task` / `not-used` — confirmed together with lane and model: recommend from the plan signal with trade-offs explained (a pinned lightweight model with related tasks leans `shared`; no model difference with tightly-coupled tasks leans `inline`; isolation needs lean `per-task`), but the user chooses — never pick or switch the model/execution shape silently for them. Persist the confirmed model, session default, or unused marker with the Roles picks, and the confirmed context pick next to them. Write them to the state file's **Roles block**, **Codex implementer model** field, and **Implementer context** field, and save the confirmed Tester selection in **Codex tester model** on Codex (lane/value grammar per [`references/model-routing.md`](../../references/model-routing.md)), then resolve that run choice through the shared validation contracts (**Codex implementer model**, **Implementer context**) before task work. Roles block not written → do not invoke execute-tasks; the ask happens once here — execute-tasks, test, and review read the block from the state file and do not re-ask (dev-flow mode). Then invoke `dev-flow:execute-tasks` to work the plan task by task with TDD (its RED step follows `dev-flow:tdd`), dispatching each per the Implementer line's lane and the Implementer context pick, committing each task through the selected route’s procedure and updating the state file on every subtask start/complete and every test run. Either way, all artifacts stay under `docs/features/` (no `.superpowers/` workspace). Include known documentation in the task files and verification. If implementation reveals a required documentation edit, call `dev-flow:doc-fix` from execute-tasks with explicit in-flow context: the state file, `Goal status: execute`, task authorization, affected docs, and relevant diff. Preserve its proposal-and-confirmation rule. Apply edits only after confirmation and any required custom adapter documentation authorization. Verify them with task checks and include them in that task's commit. This call does not change status or use standalone mode. Finish known documentation during build. When all tasks are `[x]`, every required task check, integration check, known documentation check, and project-mandated check has a `PASS` result, and no task is left unchecked, advance to step 6. If the project mandates the full suite + lint in Step 5, execute-tasks runs it there and records the result; Step 6 still runs the full suite, lint, and honesty scan with a fresh tester. A `FAIL` or `NOT RUN` required check stays in execute. Do not use implementer task checks as tester evidence.

At that confirmation, display each role's requested value and resolved tool, active host, host mode, resolved ID or applicable marker, overridden defaults, applicable per-step reviewer groups, and Implementer context. Allow independent changes in one confirmation. Save the confirmed **Saved role record list** and one **Saved role records** entry per listed role together with the Roles block and existing model/context fields, including shared selections and explicit overrides away from shared defaults. For an inline record, write `_(not used — inline)_` as its Resolved ID and `not-used` in Implementer context. Follow [Saved role records](../../references/model-routing.md#saved-role-records) for record grammar and validation before dispatch, retry, or repair.

For an explicitly selected custom implementer or tester route, preserve the exact saved lane. Load [Custom CLI dispatch](../../references/custom-cli-adapters.md#custom-cli-dispatch) before the first identity or permission check and follow it exactly; if it is missing or unreadable, stop and keep the saved route. Confirm `per-task` for a custom implementer. On resume, a saved `shared` context blocks before probe and keeps the user's choices for correction.

For an explicitly confirmed local implementer such as Ollama, apply [Local implementer verification](../execute-tasks/SKILL.md#local-implementer-verification) within the selected route's existing task attempt. Its results are implementation evidence for the handoff to Step 6.

## Step 6 — Test (fresh subagent)
**Gate:** `execute` → set `test` before invoking `dev-flow:test`. **No model ask here** — the Tester's lane and native model choice were settled by the step-5 combined Roles ask. Roles block missing/empty → stop: return to step 5 to complete the ask (the entry read-gate in `dev-flow:test` also stops on it). Then invoke `dev-flow:test`: it reads the Roles block silently, resolves the Tester route through **Shared role routing**, **Host capabilities**, and **Saved role records** at every dispatch and retry, and dispatches a fresh tester subagent on the Tester lane — the tester runs the full test suite + lint (hard gate) and a test-honesty scan (per the test skill's pattern list), writes a color-coded report to `docs/features/.test/<feat-name>/test-report.md`, and returns **green / red**:
- **Green** → update the state file's **Last verification** from the tester's result; advance to step 7.
- **Red** → do not advance; red-loop rewind (per *The hard gate*) back to step 5 with the findings.

## Step 7 — Review (fresh subagent)
**Gate:** `test` → set `review` before invoking `dev-flow:review`. **Before invoking `dev-flow:review`, run the risk recheck** — (a) read the plan's per-task `Risk:` lines; (b) probe the executed `git diff <base>...HEAD` against the four category bars (illustrative greps as hints, not gates: destructive command strings like `push --force`/`reset --hard`/`DROP`-shaped SQL, CI/workflow file changes, schema migrations, auth-path files; categories, not a list). **Signal combination is escalation-only:** a plan tag `high` → high; a probe hits a category bar → high; both silent → low — the recheck never downgrades a plan high to low. Write the result to the state file's **Risk tier** field (`low` or `high — <categories>`); on a `high` tier, write **Focused verdict** `_(pending — run in this gate round)_` in the same breath (waived-high writes `_(not required)_`). **Show the tier to the user with a waiver hook**: on a high tier, they may waive the focused review — record `high — waived by user, YYYY-MM-DD` in the field and proceed without the focused reviewer; a waiver is honest state, not a bypass of the field. **Risk tier not written → do not invoke `dev-flow:review` — do not dispatch the reviewer before the tier is in the state file.** Then invoke `dev-flow:review`. **No model ask here** — the Roles block was settled at step 5. The review skill resolves `main_review` independently from `focused_review` through **Shared role routing**, **Host capabilities**, and **Saved role records**. Follow the [review routing rules](../review/SKILL.md#model-routing) for unlisted roles and legacy runs on resume. The main group's members receive identical materials in fresh isolated contexts and unique report paths; every member must return a current valid report before its R5 aggregate can act. Per the state's **Risk tier**, the focused group runs only on high (not waived) tiers, after main R5 handling clears (green or blue clears directly; yellow only after the user chooses note-in-PR; red and either fix-now choice rewind before focused dispatch). It uses the same combined risk-category brief and R5 contract, with every member's report aggregated into `review-report-focused.md` and the aggregate written to **Focused verdict**. Step 7's pending focused value is current to this gate round only. Verdict handling follows the review skill's R5 contract — green advances to step 8; blue findings are recorded for the PR and advance to step 8 unless the user explicitly asks to fix them; yellow surfaces the fix-now/note-in-PR choice, with note-in-PR advancing and fix-now rewinding; red rewinds to step 5.

Use the [review handoff](../review/SKILL.md#dispatch-the-reviewer-subagent) to pass matching test evidence and the full review scope by reference. On first entry and resume, missing or stale Step 6 evidence on a verified clean review scope rewinds through `execute` and `test` using the mirrored status writes. Preserve saved roles and completed tasks, and rerun Step 7 on the verified version after Step 6 passes. Keep the chat summary short and preserve every finding needed for R5 decisions. The orchestrator acts on the reviewer's verdict; it does not re-do the review inline.

## Step 8 — Documentation consistency checkpoint
**Gate:** First entry is `review` → set `doc-fix`, as in the gate table. **Resume exception:** accept incoming `doc-fix` and revalidate the evidence until Step 9 takes ownership, including after a prior pass. Resume without changing Goal status, the index row, Updated, or Status since. No prior verdict or recorded failure is required. **Verified first-publication recovery exception:** after a successful all-state lookup proves no prior PR exists, if the full current test/review tuple matches and the clean relevant worktree is missing only the independent documentation judgment, the orchestrator may transition `pr-review` → `doc-fix` with all three mirrored writes, then run this same Step 8 supplement. Preserve repository, HEAD, base ref/SHA, issue identity, and any PR fields; after a passing decision, use Step 9's normal `doc-fix` → `pr-review` transition. This exception does not authorize Step 9 itself. Step 8 is an evidence checkpoint; it does not automatically invoke `dev-flow:doc-fix`. First match the current repository, HEAD, base ref and base SHA across the Test and Review evidence. Missing or stale identity or changed verification material explicitly rewinds to `execute`, adds current-head verification work, and requires fresh test and review before returning. Relevant uncommitted changes block the checkpoint and any supplement; preserve them, stay pending at `doc-fix`, and resolve them without attributing them to a commit. With a matching tuple and clean relevant worktree, read the complete independent final documentation-consistency result. Only a complete `consistent` result or a justified `N/A` advances to Step 9. A complete `drift` result takes the confirmed repair path below; an unreadable, incomplete, or unresolved result stays pending at `doc-fix` and blocks Step 9.

**Missing documentation judgment only:** do not assume an older Step 7 report checked final documentation. If the complete current Test and Review identity tuple matches, the relevant worktree is clean, and the report lacks only this judgment, use `dev-flow:review`'s explicit Step 8 documentation-evidence supplement. It resolves each dispatch and retry through **Shared role routing**, **Host capabilities**, and **Saved role records**, checks current known and changed docs against the approved spec and plan, preserves `doc-fix` and all status mirrors, and records a report tied to the same tuple. It does not rerun the test gate or rewrite the run's requirements. This supplement cannot repair stale/missing identity or full test/review evidence.

**New drift or a repair needed:** do not edit from this checkpoint. Show the proposed change and obtain the same user confirmation required by doc-fix. Then rewind to `execute` using the three-write protocol, preserve the issue/PR identity, Roles, model/context choices, and completed Tasks, and append the concrete documentation repair. Step 5 calls doc-fix with explicit in-flow context; the repair returns through test and review before this checkpoint runs again. Scope changes need separate user approval. An unreadable report or unresolved evidence stays at `doc-fix`; this checkpoint cannot jump to the PR.

## Step 9 — Open or update PR
**Gate:** require incoming `doc-fix` and verified documentation-consistency evidence. After verifying that entry context, set `pr-review` and update the state file, index row, **Updated**, and **Status since** together; pass the verified `pr-review` context to `dev-flow:open-pr`. The Resume procedure also permits verified first-publication re-entry at `pr-review` without another status change. Invoke it, then run Step 10 automatically once PR identity is recorded. An issue-sync error does not postpone Step 10 for a verified open PR. An interrupted or prohibited publication remains pending for recovery. The skill never merges.

For a new PR, `dev-flow:open-pr` keeps its guided title/body confirmation, then creates a Draft PR targeting the state file's Target branch. It must persist the verified PR identity before issue-body synchronization, then attempt issue-body sync without allowing a sync error to block Step 10. For a repair loop with an existing recorded PR, update that same PR, preserve its issue identity, and preserve its current Draft or ready status; do not create another issue or PR and never mark a Draft PR ready as part of the update. Keep the existing guided checkpoint before publishing an update. A push/update requires authorization in the target repository; if it is not authorized, keep the local fix and return to `pr-review` pending for the user's push.

## Step 10 — PR check and manual merge
**Gate:** require `pr-review`; keep that status until the remote outcome is known. After the gate passes, read [`references/pr-readiness.md`](references/pr-readiness.md) and follow it exactly. Any review dispatch or recheck in Step 10 resolves through **Shared role routing**, **Host capabilities**, and **Saved role records**, revalidating before every attempt. If that file is missing or unreadable, stop and keep `pr-review`.

## Step 11 — Close-out
**Gate:** require `merged`; keep `merged` until all required close-out work is complete. After the gate passes, read [`references/close-out.md`](references/close-out.md) and follow it exactly. If that file is missing or unreadable, stop and keep `merged`.

## Notes
- No configured target branch → delegate to `dev-flow:create-github-issue`’s **Branches** missing-target procedure: read runtime restrictions before offering any creation or publication action, hand off prohibited operations without re-asking, and ask only among permitted branch choices. Don’t silently pick.
- Keep the user in the loop at each checkpoint; this is guided, not fire-and-forget.
- The state files are the source of truth for resuming — keep them honest. A stale state file is worse than none.
- The hard gate is the backbone. If you're doing step N's work while the state file is at a different status, stop and fix the state file first.
