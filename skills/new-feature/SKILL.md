---
name: new-feature
description: Start or resume a feature or fix through the complete dev-flow pipeline. Use when asked to build a feature, implement a change, or resume a dev-flow run.
---

# New feature or fix — full workflow

## Output style

Before writing responses or human-readable files, load [`references/output-style.md`](../../references/output-style.md) from this skill's plugin root and pass its actual contents to each new isolated subagent or driver. Follow its reuse rules; specific output contracts take precedence.

Only when work appears repeated, consult [recurring work](../../references/recurring-work.md) at delivery of the user's requested outcome. Only the user-facing skill may suggest once, subject to its output contract. Skip nested calls, subagents, internal steps, confirmation prompts and resume events.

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

- Implementer: <inline | session | claude:<name> | cli:<tool>/<model> | codex:<model> | native:<tier> | antigravity:<exact-model>>
- Tester: <session | claude:<name> | cli:<tool>/<model> | codex:<model> | native:<tier> | antigravity:<exact-model>>
- Reviewer: <session | claude:<name> | cli:<tool>/<model> | codex:<model> | native:<tier> | antigravity:<exact-model>>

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

## Execution & verification history
_(optional — append Step 5 execution notes and ordered verification attempts here so header fields stay at the top of the file)_
```


Before reading or changing run state, read and follow [State and index rules](references/state-fields.md). Stop if unavailable.

## Resume

When resuming or selecting an existing run, read and follow [Resume and recovery](references/resume.md). Stop if unavailable.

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
**Gate:** `brainstorm` → set `spec`.
After the gate passes, read and follow [Spec validation](references/define.md#step-2-spec-validation). Stop if unavailable.

## Step 3 — Plan
**Gate:** incoming `spec`.
After the gate passes, read and follow [Planning gate](references/define.md#step-3-planning-gate). Stop if unavailable.

## Step 4 — Create issue
**Gate:** incoming `planning`.
After the gate passes, read and follow [Issue gate](references/define.md#step-4-issue-gate). Stop if unavailable.

## Step 5 — Execute tasks (TDD)

Before Step 5, read and follow [Execution and roles](references/execution.md). Stop if unavailable.

Step 5 keeps an ordered verification history in the existing run state. Record the command and source once; each attempt references them and records its result and key reason. Use `PASS`, `FAIL`, and `NOT RUN`, add a separate `BLOCKED` reason for environment, data, or permission gaps, and label expected TDD red `FAIL (expected RED)`. Redact sensitive values in all chat, including follow-up replies, reports, and stored evidence. A latest PASS never overwrites earlier failures or the expected RED. Expected RED does not count toward the local implementer's two repair rounds. Preserve existing authorized test exemptions, including pure documentation or other no-test work, and keep applicable project checks. Every required Step 5 check must be `PASS` before handing off to the independent Step 6 full suite, lint, and honesty scan, except a user-confirmed unverified acceptance preflight path from the plan, which remains recorded as `BLOCKED (approved preflight path)` and carries forward to Steps 6–11. The automatic rerun result is the GREEN evidence; do not invoke the test again just to verify it.

## Step 6 — Test (fresh subagent)
**Gate:** `execute` → set `test` before invoking `dev-flow:test`. **No model ask here** — the Tester's lane and native model choice were settled by the step-5 combined Roles ask. Roles block missing/empty → stop: return to step 5 to complete the ask (the entry read-gate in `dev-flow:test` also stops on it). Then invoke `dev-flow:test`: it reads the Roles block silently, resolves the Tester route through **Shared role routing**, **Host capabilities**, and **Saved role records** at every dispatch and retry, and dispatches a fresh tester subagent on the Tester lane — the tester runs the full test suite + lint (hard gate) and a test-honesty scan (per the test skill's pattern list), writes a color-coded report to `docs/features/.test/<feat-name>/test-report.md`, and returns **green / red**:
- **Green** → update the state file's **Last verification** from the tester's result; advance to step 7.
- **Red** → do not advance; red-loop rewind (per *The hard gate*) back to step 5 with the findings.

## Step 7 — Review (fresh subagent)
**Gate:** `test` → set `review` before invoking `dev-flow:review`.
After the gate passes, read and follow [Risk and review](references/verify.md#step-7-risk-and-review). Stop if unavailable.

## Step 8 — Documentation consistency checkpoint
**Gate:** First entry is `review` → set `doc-fix`, as in the gate table.
After the gate passes, read and follow [Documentation checkpoint](references/verify.md#step-8-documentation-checkpoint). Stop if unavailable.

## Step 9 — Open or update PR

Before Step 9, read and follow [PR publication](references/publication.md). Stop if unavailable.

## Step 10 — PR check and manual merge
**Gate:** require `pr-review`; keep that status until the remote outcome is known. After the gate passes, read [`references/pr-readiness.md`](references/pr-readiness.md) and follow it exactly. Any review dispatch or recheck in Step 10 resolves through **Shared role routing**, **Host capabilities**, and **Saved role records**, revalidating before every attempt. If that file is missing or unreadable, stop and keep `pr-review`.

## Step 11 — Close-out
**Gate:** require `merged`; keep `merged` until all required close-out work is complete. After the gate passes, read [`references/close-out.md`](references/close-out.md) and follow it exactly. If that file is missing or unreadable, stop and keep `merged`.

## Notes
- No configured target branch → delegate to `dev-flow:create-github-issue`’s **Branches** missing-target procedure: read runtime restrictions before offering any creation or publication action, hand off prohibited operations without re-asking, and ask only among permitted branch choices. Don’t silently pick.
- Keep the user in the loop at each checkpoint; this is guided, not fire-and-forget.
- The state files are the source of truth for resuming — keep them honest. A stale state file is worse than none.
- The hard gate is the backbone. If you're doing step N's work while the state file is at a different status, stop and fix the state file first.
