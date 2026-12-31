---
name: review
description: Use to review a feat or fix branch before opening a PR — a judgment review gate checking spec coverage, plan coverage, obvious issues (bugs, security smells, leftover, naming), and maintainability with a clean-code pass (structure, coupling, naming, complexity, duplication, functions, conditionals, comments, code smells) against the spec and plan. This is dev-flow step 7 (after the step 6 test gate, before doc-fix). Dispatches a fresh independent main reviewer group (no author bias); on a high risk tier (state file's Risk tier is `high` and not waived), it also dispatches a focused reviewer group after the main group's R5 handling clears. Also runs standalone on any branch ("review this", "review the branch", "review my work") — standalone runs have no risk tier. Doesn't run the test suite (that's dev-flow:test), doesn't replace human PR review, and is not a line-by-line correctness scan (use a code-review tool for that) — it judges the branch against its spec and plan.
---

# Review

## Output style

Before writing responses or human-readable files, load [`references/output-style.md`](../../references/output-style.md) from this skill's plugin root and pass its actual contents to each new isolated subagent or driver. Follow its reuse rules; specific output contracts take precedence.

Only when work appears repeated, consult [recurring work](../../references/recurring-work.md) at delivery of the user's requested outcome. Only the user-facing skill may suggest once, subject to its output contract. Skip nested calls, subagents, internal steps, confirmation prompts and resume events.

A pre-PR judgment review gate: does the branch do what the spec said, is anything obviously wrong, is it maintainable? It does **not** run the test suite — that's `dev-flow:test` (step 6) — and does **not** replace human review at the PR. Runs against the diff between the branch and its base.

**Read the report before deciding.** The orchestrator reads the review report and presents every decision-relevant finding. A concise transport return is not a substitute for the findings needed to act.

**Fresh eyes, not self-review.** The session that wrote the code never reviews it — author bias hides the obvious issues. This skill dispatches a **fresh reviewer subagent** with no prior context: it gets the diff, spec, and plan, and returns a verdict. The orchestrator acts on it (advance to the PR, or return to execute) — the same dispatch isolation principle `execute-tasks` uses for implementation.

## Gate (dev-flow, step 7)

If running inside dev-flow (state file at `docs/features/.feature-states/<feat-name>.state.md` exists), ordinary Step 7 delegation from `new-feature` requires live **Goal status** `review`; Step 7 sets it before invoking this skill. Do not advance status here. Wrong status → stop, tell the user which step to run. Exceptions require explicit orchestrator context: Step 10 `pr-review` validation, or Step 8 documentation-evidence supplement at `doc-fix`; neither changes Goal status or permits ordinary review dispatch. No state file (standalone) → see *Standalone mode*.

## Post-PR validation (explicit Step 10 delegation only)

For explicit Step 10 delegation, read and follow [Post-PR validation](references/post-pr.md). Stop if unavailable.

## Before starting

Dev-flow mode — verify the state file's **Roles block** (the Reviewer line) before dispatching either group, then select the host:

- Block missing, empty, or the Reviewer line absent → **stop; report "step 5's combined Roles ask was skipped"** — do not dispatch the reviewer, do not re-ask from this skill. Return to new-feature step 5 (the orchestrator asks and writes the picks, then re-invokes). A stop here is a visible gate failure, the same form as the Goal-status gate.
- On Antigravity only, accept `native:<tier>` or `antigravity:<exact-model>` with a matching [saved role record](../../references/model-routing.md#saved-role-records). Validate before dispatch and follow [Antigravity dispatch](../../references/model-routing.md#antigravity-dispatch).
- **Codex:** once the Reviewer line is present, ignore unprefixed Claude lane values for model selection, including `cli:codex/<model>`. Only a literal shared `codex:<model>` request uses **Shared role routing**. Follow `## Model routing` and validate the Codex config rather than legacy lane syntax or Claude model availability.
- **Claude Code:** a Reviewer lane value (`session`, `claude:<name>`, `cli:<tool>/<model>`, or literal shared `codex:<model>`) dispatches per `## Model routing`. A malformed lane value → BLOCKED stop-and-ask per [`references/model-routing.md`](../../references/model-routing.md)'s error contract — never treated as unset.
- Missing-block recovery paths (user-confirmed crash-recovery, pre-Roles upgrade mapping) → follow [`references/model-routing.md`](../../references/model-routing.md)'s *Before-starting procedures* section — the only ask-from-here path is a user-confirmed crash recovery; every other missing-block shape stays a stop.

Then read the state file's **Risk tier**:

- Field `low`, `high — <categories>`, or `high — waived by user, <date>` → proceed per the tier: `high` (not waived) requires the focused group below; `low` and waived-high run the main group only.
- Field absent or `_(not asked — step-7 recheck pending)_` → **stop; report "step 7's risk recheck was skipped"** — do not dispatch any reviewer, do not re-run the recheck from this skill. Return to new-feature step 7 (the orchestrator runs the recheck, writes the tier, then re-invokes). Fail-closed: a missing tier is a skipped recheck, never a low.
- Tier `high` (not waived) and **Focused verdict** `_(skipped)_` → stop; report "the focused review was skipped" — the field only ever gets `_(skipped)_` out-of-band (a user dropping the requirement after the fact); a fresh or reset gate round carries `_(pending — run in this gate round)_` and dispatches the focused review as usual after the main reviewer clears green/blue. Absent field on a live high tier → treat as `_(pending — run in this gate round)_` — never as "already covered", and never as `_(not required)_`.

Standalone mode (no state file) → there is no step 5 ask and no risk tier. Codex resolves the optional config directly; Claude Code asks the Reviewer lane (see *Standalone mode* below).

## What you need

- The **spec** at `docs/features/specs/YYYY-MM-DD-<feat-name>-design.md` — source of truth.
- The **plan** at `docs/features/plans/YYYY-MM-DD-<feat-name>.md` — task breakdown.
- The **base branch** — usually the state file's Base branch (`dev` by default, or `.dev-flow/config.json`'s `dev_branch`); standalone mode: ask if unclear — reviewing against the wrong base makes the diff meaningless.

## Dispatch the reviewer subagent

Apply [layered preferences](../../references/model-routing.md#layered-preferences)
before legacy defaults. On Antigravity App or CLI follow
[Antigravity dispatch](../../references/model-routing.md#antigravity-dispatch).
Require independent read-only members for both main_review and focused_review.

Dev-flow mode: check the Reviewer line per `## Before starting` — never ask. Standalone: choose the host-specific route below.

Resolve `main_review` through [Model routing](#model-routing). Validate all selected routes before dispatch and revalidate before every retry.

Apply the **Review batches** recovery rule before dispatching on resume. For a new batch, dispatch every main-group member in a fresh isolated context, concurrently within host limits, with identical frozen review materials and a unique numeric report destination. Queue remaining members without reducing the group. Each member follows the same brief and contracts below; reviewers do not see peer findings before returning. Use the routing reference's isolated-worker brief boundary. A failed dispatch, missing or invalid report, or changed frozen input blocks the whole round. Keep the existing aggregate destination and archive rules for single-reviewer runs; multi-reviewer reports feed that same aggregate destination. When a fix changes reviewed material, rewind through execute and test, then rerun every selected reviewer for each affected review stage against the final changed diff; prior approvals never carry across the fix.

1. **Framing** — "You are a pre-PR reviewer. You have never seen this code before. Review the diff against the spec and plan and return a verdict; do not fix anything."
2. **Base branch + diff command** — `git diff <base>...HEAD` (plus `git log <base>..HEAD --oneline` for commit shape). Bind the diff to the captured base and head SHAs and make the complete scoped diff and relevant source available to every reviewer. Use `git diff --stat <base>...HEAD` for the handoff summary. A stat or selected hunks alone leave the round pending.
3. **Spec and plan paths** — under `docs/features/`; the subagent reads them itself.
4. **The methodology** (R1–R4) — give the subagent the **absolute paths** to both `references/clean-code.md` and `references/architecture.md`, resolved from this skill's host-provided base directory, not the target repository. Require it to read both before R4. These references carry R4 only. Paste **R1–R2's and R3's section bodies** (spec coverage / plan coverage / obvious-issue scan) and the **verdict contract** (R5) into the dispatch too.
5. **Report contract** — apply [Review batches](../../references/model-routing.md#review-batches) to every report below. Read-only native reviewers return the complete report for the coordinator to save verbatim. Full findings go to each member's unique report destination under `docs/features/.review/<feat-name>/batches/main_review/round-<N>/reviewer-<I>.md` for a multi-member group (gitignored); a single reviewer keeps the existing `review-report.md` path and output contract. After saving the report, the compact handoff holds the verdict (`green`/`blue`/`yellow`/`red`), a one-line summary, counts, required evidence, and the report path. Detail stays in the report. The orchestrator reads the report before aggregating, validates every member report and frozen input, then writes the aggregate to `docs/features/.review/<feat-name>/review-report.md`; preserve individual verdicts, author attribution, and dissent while deduplicating displayed findings.

**Re-review: archive, never overwrite.** If `review-report.md` exists from a prior round, rename it to `review-report-<n>.md` (`-1`, `-2`, …) before dispatching. `review-report.md` is always the latest; each round keeps its record.

Before dispatch, capture the repository root, `git rev-parse HEAD`, the configured base ref, and `git rev-parse <base-ref>`, then inspect uncommitted paths for relevance. If any uncommitted path may affect the review, stop; allow a path only when inspected and proven irrelevant, and record the excluded path and rationale in the report. Never attribute dirty code to a commit. Include the exact repository/head/base values in the brief and report, labeled **Repository**, **Head SHA**, **Base ref**, and **Base SHA**. The report must identify its report path, verdict, and completion time alongside those values; also record whether the review was full or incremental and the prior report path, if any. Record a focused report path or explicit waiver when applicable. At report completion, recheck `HEAD`, base ref/SHA, and relevant working-tree changes; if they changed during the run, invalidate the attempt and rerun. Only after the report exists and the reviewer returns its verdict, write **Review evidence** in the state file with these values and the actual verdict. A dispatch/report failure creates no new evidence and cannot make old clear evidence applicable to the current attempt. A missing field in an older state file means evidence is absent and the gate must be rerun, not assumed clear. A clean local HEAD may be recorded before a PR exists or before a local fix is pushed; this alone says nothing about a later PR's head.

For the worktree preflight, use `git status --short --untracked-files=all` to enumerate untracked paths as well as tracked changes. Use `git diff HEAD` to inspect staged and unstaged tracked changes and inspect relevant untracked files directly. Keep a round pending if its scope cannot be verified. In Step 7, include the matching Step 6 test report path and verdict in the handoff. If the independent test evidence is absent or stale, return control to the orchestrator for validation before proceeding.

Each reviewer runs R1–R4 and the verdict contract (R5), then returns the verdict. The orchestrator aggregates only after every member completes with a current valid report: any red blocks; otherwise yellow, then blue, then green, preserving all findings and dissent. A passing majority never suppresses a blocker. The orchestrator does **not** re-do the review — it acts on the accepted aggregate.

**Shared and host lane shapes:**

- **Shared `codex:<model>`** → follow **Shared role routing**, **Host capabilities**, and **Saved role records**; on Claude Code pass the exact ID as one literal argument without shell expansion.
- **`session` / `claude:<name>`** → Agent-tool dispatch, shape per `## Model routing`'s resolution rule.
- **Built-in `cli:codex/<model>`** → thin-driver flow per [`references/model-routing.md`](../../references/model-routing.md): the driver composes the brief + report contract (copied **verbatim at runtime** from this skill's brief/report sections above) into `docs/features/.routing/<feat>/`, runs the CLI (`--sandbox read-only` per the routing doc's sandbox map). The read-only reviewer returns its complete report through output; its driver saves that report verbatim to the member's unique report destination, without editorial judgment. **The relayed payload carries the verdict, one-line summary, counts, required evidence, and the report path** — the orchestrator reads the report and presents every decision-relevant finding, including the R5 yellow choice (fix-now vs note-in-PR). Availability failures → BLOCKED stop-and-ask, never a silent downgrade.
- **Configured `cli:<tool>/<model>`** → [Custom CLI dispatch](../../references/custom-cli-adapters.md#custom-cli-dispatch) for the reviewer. The controller saves stdout verbatim. Each member retains its unique report destination and verdict contract.

## Model routing

Resolve `main_review` and `focused_review` independently. On resume, follow [Saved role records](../../references/model-routing.md#saved-role-records) for unlisted roles and legacy runs so later config edits cannot opt them into shared routing. Only when a step group is absent, resolve its fallback route under the central rules. For the Codex legacy fallback, use [Codex reviewer model](../../references/model-routing.md#codex-reviewer-model) (`codex_reviewer_model`). Record configured models in member reports. Malformed or unavailable lanes → BLOCKED stop-and-ask. Roles block missing → stop per `## Before starting`.

Apply **[Shared role routing](../../references/model-routing.md#shared-role-routing)**, **[Host capabilities](../../references/model-routing.md#host-capabilities)**, and **[Saved role records](../../references/model-routing.md#saved-role-records)** before every dispatch and retry; block on failure without substitution. Keep **Review batches** in fresh independent contexts with full membership, frozen input and report identity, and never mix batches across group or route changes.

For a Claude Code reviewer group, dispatch configured external members through [Custom CLI dispatch](../../references/custom-cli-adapters.md#custom-cli-dispatch). Codex reviewer selection follows its native route.

## The review (run by the reviewer subagent)

Run these in order. Include all findings in the report, in the color-coded format below. Do not fix anything — review and report; the orchestrator and user decide fixes.

### Report format (color-coded)

Emoji — renders in terminal + GitHub markdown, where ANSI doesn't.

**Verdict header** (one line at the top of the report): 🟢 **GREEN** — clean, ready for PR; 🟦 **BLUE** — trivial findings, not worth a loop; noted for the PR, no prompt; 🟡 **YELLOW** — findings that should be fixed; pause and ask (fix recommended); 🔴 **RED** — blocker, do not open PR.

**Section titles** (distinct color per section): 🟦 **R1. Spec coverage** — requirement → task → code; gaps listed / 🟪 **R2. Plan coverage** — task → matching change; lies flagged / 🟧 **R3. Obvious-issue scan** — bugs / security / leftover / naming / 🟫 **R4. Maintainability & clean code** — structure, coupling, naming, complexity, duplication, clean-code pass / 🟥 **Findings** (only when blue/yellow/red) — numbered: severity, file:line, one-line problem, question-vs-verdict tag.

Example (blue): `# Review report — <feat-name>` / `🟦 BLUE — 2 trivial findings, not worth a loop; noted for the PR`, then one section per row above with the findings numbered under 🟥 (severity, file:line, one-line problem), ending with `(Blue notes the findings for the PR body; no prompt.)`.

### R1. Spec coverage

For each agreed spec acceptance criterion, is there a plan task and branch code implementing it, with evidence that can establish the result? The spec is the requirements source; do not write a competing requirement set. Gaps:

- Spec requirement with no task → under-planned; surface it.
- Task with no matching code → missing work; red.
- Code matching no spec requirement → scope creep; ask keep or cut.
- Evidence that only mentions a term, or a claim unsupported by the required result, does not establish acceptance. If required UI evidence cannot be produced in the available environment, report it as unverified; do not claim UI acceptance.

### R2. Plan coverage

For each `[x]` task, the code it named should exist and do what the task said — check the diff against the plan's `**Files:**` blocks. A done-marked task with no matching change is a lie the state file told itself; flag it.

### R3. Obvious-issue scan

Read the diff with fresh eyes for:

- **Bugs** — wrong logic, off-by-one, unhandled edge case the spec named, swallowed error.
- **Security** — obvious smells only: unvalidated input reaching a query/command, committed secrets, new endpoint without auth, injection-shaped code. Not a deep audit.
- **Leftover** — debug code, commented-out blocks, a file that shouldn't be committed (`docs/features/`, scratch).
- **Naming/consistency** — a symbol named one thing in the plan/tests and another in the code.

Not a deep architectural review — "is anything obviously wrong before a human looks." Unsure whether something is real? Flag it as a question, not a verdict.

**Final documentation consistency evidence:** read the known and changed documentation paths in the plan and diff. Check them against the approved spec and plan, including examples, boundaries, and observed behavior. The report records the paths checked, repository/head/base identity, and either a clear no-drift result or concrete findings. If no project documentation is relevant, record `N/A` and why. A mention of docs without paths and a result is not evidence for Step 8. Reviewers do not add or relax acceptance criteria.

### R4. Maintainability & clean code

Read the changed code in place (open the files, not just the diff hunks). Before R4, read both `references/clean-code.md` and `references/architecture.md` from this skill’s base directory. Apply architecture checks to affected boundaries using project intent and concrete trade-offs; follow each checklist’s applicability rules.

### R5. Verdict

Include one verdict and all supporting details in the report:

- **Green** — step 6's test gate already green; spec covered, no obvious issues. Ready for step 8.
- **Blue** — trivial findings, not worth a loop. List them in the report, record them for the PR body, and advance to step 8 without asking. If the user explicitly asks to fix a blue finding, treat that request as yellow's fix-now path (red-loop rewind with the findings).
- **Yellow** — findings that should be fixed. Surface **all** of them and ask the user: fix now (recommended) vs. note-in-PR.
  - **Fix now** → orchestrator re-sets the status to `execute` (red-loop rewind); return to step 5 with the findings; fix, then re-run test (step 6) and review (step 7) with fresh subagents.
  - **Note in PR** → note the findings for the PR body; advance to step 8.
- **Red** — a blocker (spec gap, missing task, real bug). Do **not** open the PR. Return to step 5 with the findings; fix and re-run review.

## Act on the verdict (orchestrator)

The orchestrator acts on the verdict per contract R5 above — it does not re-run the review and does not restate the handling inline. Keep the report at `docs/features/.review/<feat-name>/review-report.md` — the run's review record (gitignored, like the spec and plan). Never delete or overwrite; the next round archives it per the re-review rule. A focused review's report lives beside it at `review-report-focused.md`, same rules.

On a high (not waived) tier, the act-on-verdict step also covers the focused group's aggregate once every member returns: record it in the state's existing **Focused verdict** field (replacing this round's `_(pending — run in this gate round)_`), then apply the same R5 handling — every member of both required groups must complete, and both aggregates must clear. Never reuse an earlier round's focused value.

## Step 8 documentation-evidence supplement

When Step 8 requests a supplement, read and follow [Documentation supplement](references/docs-supplement.md). Stop if unavailable.

## Focused review (high risk tier only)

For a high-risk review without a waiver, read and follow [Focused review](references/focused.md). Stop if unavailable.

## Standalone mode (outside dev-flow)

No state file: ask for the base branch (or infer from `git merge-base`), read the spec/plan if the user points to them, and resolve only the `main_review` group. Apply **Shared role routing** before asking, with no **Saved role records**. If no group applies, resolve `roles.reviewer`. Prefill any existing ask with the winning `codex:<model>` request and show its source and any overridden legacy default. Otherwise keep the host fallback (Codex config or Claude Code lane ask with `session` default). Revalidate through **Host capabilities** before dispatch. Skip the gate. Aggregate every member's report and verdict; the user decides next steps. Risk-tier is a dev-flow gate feature (state file + plan Risk lines) — standalone review has no focused group, no focused risk tier, and the user owns their review depth.

Report home without a feat-name: the **branch name** — `docs/features/.review/<branch-name>/review-report.md` (slashes flattened to dashes: `feat/9-fix-crash` → `.review/feat-9-fix-crash/`). Archive existing reports per the re-review rule.

## What not to do

- **Don't re-do the review after the verdict** — trust it and act.
- **Don't let the reviewer fix things** — a reviewer that starts editing has stopped reviewing.
- **Don't open the PR** — that's step 9, and step 10's merge is manual.
- **Don't run the test suite** — that's `dev-flow:test`'s job (step 6); review trusts step 6's green.
- **Don't pre-judge** — flag a question as a question, not a verdict — and don't review against the wrong base.
