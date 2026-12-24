---
name: review
description: Use to review a feat or fix branch before opening a PR — a judgment review gate checking spec coverage, plan coverage, obvious issues (bugs, security smells, leftover, naming), and maintainability with a clean-code pass (structure, coupling, naming, complexity, duplication, functions, conditionals, comments, code smells) against the spec and plan. This is dev-flow step 7 (after the step 6 test gate, before doc-fix). Dispatches a fresh independent main reviewer group (no author bias); on a high risk tier (state file's Risk tier is `high` and not waived), it also dispatches a focused reviewer group after the main group's R5 handling clears. Also runs standalone on any branch ("review this", "review the branch", "review my work") — standalone runs have no risk tier. Doesn't run the test suite (that's dev-flow:test), doesn't replace human PR review, and is not a line-by-line correctness scan (use a code-review tool for that) — it judges the branch against its spec and plan.
---

# Review

## Output style

Before writing responses or human-readable files, load [`references/output-style.md`](../../references/output-style.md) from this skill's plugin root and pass its actual contents to each new isolated subagent or driver. Follow its reuse rules; specific output contracts take precedence.

A pre-PR judgment review gate: does the branch do what the spec said, is anything obviously wrong, is it maintainable? It does **not** run the test suite — that's `dev-flow:test` (step 6) — and does **not** replace human review at the PR. Runs against the diff between the branch and its base.

**Read the report before deciding.** The orchestrator reads the review report and presents every decision-relevant finding. A concise transport return is not a substitute for the findings needed to act.

**Fresh eyes, not self-review.** The session that wrote the code never reviews it — author bias hides the obvious issues. This skill dispatches a **fresh reviewer subagent** with no prior context: it gets the diff, spec, and plan, and returns a verdict. The orchestrator acts on it (advance to the PR, or return to execute) — the same dispatch isolation principle `execute-tasks` uses for implementation.

## Gate (dev-flow, step 7)

If running inside dev-flow (state file at `docs/features/.feature-states/<feat-name>.state.md` exists), ordinary Step 7 delegation from `new-feature` requires live **Goal status** `review`; Step 7 sets it before invoking this skill. Do not advance status here. Wrong status → stop, tell the user which step to run. Exceptions require explicit orchestrator context: Step 10 `pr-review` validation, or Step 8 documentation-evidence supplement at `doc-fix`; neither changes Goal status or permits ordinary review dispatch. No state file (standalone) → see *Standalone mode*.

## Post-PR validation (explicit Step 10 delegation only)

When Step 10 explicitly delegates `pr-review` validation, require the verified repository, PR number, head SHA, base ref, base SHA, and scope. Check the saved evidence before dispatch. Apply **[Shared role routing](../../references/model-routing.md#shared-role-routing)**, **[Host capabilities](../../references/model-routing.md#host-capabilities)**, and **[Saved role records](../../references/model-routing.md#saved-role-records)** before every dispatch and retry; block on failure without substitution. Readiness results such as denied branch rules do not govern this handoff. A prior review is reusable only when its report exists, its completed R5 outcome is clear to proceed (including any yellow finding's recorded handling and required focused review or recorded waiver), and its repository, head SHA, base ref, and base SHA exactly match the current PR. Any focused review required by the recorded risk tier must also have a clear verdict and report for those same version values, or a recorded user waiver. If all required evidence matches and there is no explicit request for a fresh reviewer, return the verified tuple, accepted reuse decision, and report path to Step 10 without repeating the review. A blue verdict with recorded PR notes is clear to proceed. Missing or stale evidence or an explicit request for a fresh reviewer invalidates prior selection, even when old evidence matches the exact tuple, and requires a fresh subagent, with incremental scope only when the following baseline rules permit it. Return dispatch evidence for the verified PR tuple as soon as the host accepts the fresh dispatch. Use its recoverable handle or equivalent accepted batch evidence. Return a blocker if the handoff cannot be accepted. Never report an accepted dispatch as a completed review; the accepted batch must return a completed R5 outcome that is clear to proceed before Step 10 can treat review evidence as current for readiness. A red or unresolved R5 outcome never clears the gate. For test evidence, Step 10 requires an existing report, a green verdict, and exact repository/head/base matches; missing or stale test evidence is handled by Step 10's delegated test subflow, which records its result and returns to the test gate on failure. These evidence checks never advance or rewrite Goal status.

For a changed head, incremental review is allowed only when the prior review report exists with a green or blue verdict, its R5 outcome is clear to proceed (including any yellow finding's recorded handling), any focused review required by the prior risk tier has a clear verdict and report for that same repository/head/base tuple or a recorded user waiver, the repository matches, the base ref and base SHA are unchanged, and `git merge-base --is-ancestor <reviewed-head> <current-head>` succeeds. This requires the prior complete review gate to have cleared; a green or blue main report alone is not a baseline. Review `<reviewed-head>..<current-head>` plus the previous report and any affected callers or other related changes, including doc-fix commits. Archive the old report before writing the new report and record the prior report path. A failed ancestry check, missing or invalid report/verdict, changed repository, changed base ref/SHA, or unavailable evidence requires a full review of the current PR diff; when eligibility fails, rerun the risk recheck across that full diff so earlier high-risk categories remain covered even when the new delta does not trigger them. Do not infer approval for new scope from a full review.

For either scope, rerun the existing escalation-only risk recheck against the newly reviewed changes. Any newly triggered high-risk category requires the existing fresh focused reviewer after the main reviewer clears green/blue; record the focused report or user waiver under the normal verdict contract. If the spec/design no longer covers the changed scope, stop and get the user's design confirmation before the required full review. A full review alone never approves a design change.

## Before starting

Dev-flow mode — verify the state file's **Roles block** (the Reviewer line) before dispatching either group, then select the host:

- Block missing, empty, or the Reviewer line absent → **stop; report "step 5's combined Roles ask was skipped"** — do not dispatch the reviewer, do not re-ask from this skill. Return to new-feature step 5 (the orchestrator asks and writes the picks, then re-invokes). A stop here is a visible gate failure, the same form as the Goal-status gate.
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

Dev-flow mode: check the Reviewer line per `## Before starting` — never ask. Standalone: choose the host-specific route below.

Resolve the active host first, then resolve `main_review` through **Shared role routing**, **Host capabilities**, and **Saved role records** in [`references/model-routing.md`](../../references/model-routing.md). Keep an applicable per-step group first, then saved selection, a literal shared `codex:<model>` request, and the existing host and step source: **Codex** `codex_reviewer_model` per **Codex reviewer model**, then session default; **Claude Code** the Roles block Reviewer lane (standalone: preserve the ask, default `session`). Validate all selected routes before dispatch and revalidate before every retry.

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

Host selection, availability checks, and dispatch rules live in [`references/model-routing.md`](../../references/model-routing.md) — the single source. Resolve the active host first, then resolve `main_review` and `focused_review` independently through **Shared role routing**, **Host capabilities**, and **Saved role records**. Keep per-step reviewer groups first for their own step, then applicable saved selection, a literal shared `codex:<model>` request, and the existing host source. **Codex:** when those sources are absent, resolve `codex_reviewer_model` per **Codex reviewer model**; record configured models in member reports. **Claude Code:** fall back to the Roles block Reviewer lane (dev-flow) or the standalone ask. Malformed or unavailable lanes → BLOCKED stop-and-ask. Roles block missing → stop per `## Before starting`.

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

Run only when `new-feature` explicitly delegates Step 8 because the current Review evidence lacks the final documentation-consistency result. Require **Goal status** `doc-fix`; preserve it and all mirrors. This is a docs-only evidence supplement, not a new Step 7 review. First capture repository, HEAD, base ref, and base SHA; inspect the worktree. Any relevant uncommitted change, unreadable identity, or mismatch with either current Test or Review evidence → stop and return the blocker to `new-feature`; never claim a docs-only pass for unreviewed material.

Read the approved spec, plan, current review report, and the relevant known/changed documentation paths. Resolve the current `main_review` group under the normal routing contract and apply the **Review batches** resume rules. Apply **[Shared role routing](../../references/model-routing.md#shared-role-routing)**, **[Host capabilities](../../references/model-routing.md#host-capabilities)**, and **[Saved role records](../../references/model-routing.md#saved-role-records)** before every dispatch and retry; block on failure without substitution. Keep review batches in fresh independent contexts with full membership and frozen input and report identity. Never mix batches across group or route changes. Each fresh dispatch uses the exact frozen tuple and docs-only scope. A configured external member on Claude Code follows [Custom CLI dispatch](../../references/custom-cli-adapters.md#custom-cli-dispatch) and returns its full report through stdout. Each report must give paths, a conclusion (`consistent`, `drift`, or justified `N/A` when no documentation applies), evidence, findings, and explicit completion. Do not change acceptance criteria. Save member reports under `docs/features/.review/<feat-name>/batches/documentation_consistency/round-<N>/reviewer-<I>.md` and the aggregate to `docs/features/.review/<feat-name>/documentation-consistency-report.md`; archive prior aggregates before rerunning. Preserve the main and focused reports. Recheck the tuple and worktree after dispatch. A failed dispatch, missing report, changed material, or relevant dirty path leaves Step 8 incomplete. Aggregate only complete current reports. Substantiated drift takes the repair path. If members disagree on applicability or an unresolved drift finding remains, keep the result pending until resolved. A unanimous justified `N/A` or unanimous `consistent` clears the supplement. Return findings to the orchestrator; do not edit or advance status. If docs reveal a design/scope change, require user confirmation and the normal full review after the repair.

## Focused review (high risk tier only)

Triggers when the state's **Risk tier** is `high — <categories>` (not waived), after the main group's R5 handling clears: green or blue clears directly; yellow requires the user's recorded note-in-PR choice before focused dispatch. Either fix-now choice rewinds before focused dispatch. Main red also rewinds. **Serial placement, for its real trade-off:** serial saves the tokens a parallel focused verdict would burn when a main-review yellow/red rewinds to step 5 and invalidates it; parallel saves wall-clock but its verdict gets thrown away on rewind. The focused group always scans the final diff.

**Dispatch** — independently resolve `focused_review` through [Shared role routing](../../references/model-routing.md#shared-role-routing), [Host capabilities](../../references/model-routing.md#host-capabilities), and [Saved role records](../../references/model-routing.md#saved-role-records) in [model routing](../../references/model-routing.md). A configured focused group overrides its prior route. When that step is absent, use the applicable saved selection, then a literal shared `codex:<model>` request, then the existing source (Codex `codex_reviewer_model` per **Codex reviewer model**, then session default; Claude Code the state's Reviewer lane). Re-resolve and validate all members before every dispatch and retry; block on failure without substitution. Bind each focused review batch to the verified repository, head SHA, base ref/SHA, frozen diff, and report identity. Keep **Review batches** in fresh independent contexts with full membership. Never mix batches across group or route changes. On Claude Code, a configured external member uses [Custom CLI dispatch](../../references/custom-cli-adapters.md#custom-cli-dispatch). Dispatch every member in a fresh isolated context with the same current diff, the same combined category brief, and a unique numeric report destination; run concurrently within host limits and queue the rest. Every member uses the same fresh-eyes framing: "You are a focused risk reviewer. You have never seen this code before. Deep-scan the diff for your assigned risk categories and return a verdict; do not fix anything." Give each the base branch + diff command, spec/plan paths, R5 verdict contract, and the **combined brief** — one brief covering all triggered categories:

- **destructive-operations** → blast radius of each destructive command, backup paths, recovery story.
- **auth-permissions** → permission boundaries deeper than R3's obvious-smell scan: auth spine, middleware, permission checks, session handling.
- **executable-code** → each newly introduced privileged/triggered execution path: what triggers it, what it can do, who can reach it.
- **blast-radius** → whether the diff's breadth is justified by the spec, or scope creep wearing a costume.

**Any number of triggered categories → still one focused group** with the combined brief sent identically to each configured reviewer; categories do not multiply the reviewer count. When >2 categories trigger, add a one-line user note (a wide risk surface is worth their attention — it is not a plan defect and there is no bounce). Deep-scan only the triggered categories; do not redo R1–R4 or the independent main review.

**Report + verdict** — same R5 contract and color-coded report format. For a multi-member focused group, each member’s report goes to `docs/features/.review/<feat-name>/batches/focused_review/round-<N>/reviewer-<I>.md`; a single reviewer keeps the existing individual report path. After all reports and frozen inputs validate, aggregate into the existing `docs/features/.review/<feat-name>/review-report-focused.md` (gitignored; same archive rules — never shares the main report's path). After saving the report, the compact handoff holds the verdict, one-line summary, counts, required evidence, and the report path. The orchestrator reads the report before recording the current aggregate in the state's **Focused verdict** field, then acts: **hard gate — every member of both required groups must complete and both aggregates must clear.** Any red → red-loop rewind to step 5; yellow → the same fix-now / note-in-PR prompt; green/blue → advance to step 8.

## Standalone mode (outside dev-flow)

No state file: ask for the base branch (or infer from `git merge-base`), read the spec/plan if the user points to them, and resolve only the `main_review` group. The standalone ask accepts a literal shared `codex:<model>` request through **Shared role routing** and **Host capabilities**, with no **Saved role records**. An absent step keeps the existing standalone fallback: **Codex** resolves the optional config per `## Model routing`; **Claude Code** asks for the Reviewer lane, default `session`. Skip the gate. Aggregate every member's report and verdict; the user decides next steps. Risk-tier is a dev-flow gate feature (state file + plan Risk lines) — standalone review has no focused group, no focused risk tier, and the user owns their review depth.

Report home without a feat-name: the **branch name** — `docs/features/.review/<branch-name>/review-report.md` (slashes flattened to dashes: `feat/9-fix-crash` → `.review/feat-9-fix-crash/`). Archive existing reports per the re-review rule.

## What not to do

- **Don't re-do the review after the verdict** — trust it and act.
- **Don't let the reviewer fix things** — a reviewer that starts editing has stopped reviewing.
- **Don't open the PR** — that's step 9, and step 10's merge is manual.
- **Don't run the test suite** — that's `dev-flow:test`'s job (step 6); review trusts step 6's green.
- **Don't pre-judge** — flag a question as a question, not a verdict — and don't review against the wrong base.
