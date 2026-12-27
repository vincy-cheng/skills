---
name: execute-tasks
description: "Use to execute a dev-flow plan task by task. This is step 5 of the dev-flow workflow — work the plan's tasks with TDD (failing test → implement → green → commit per task), updating the state file as you go. The Implementer dispatches per the state file's Roles block lane: inline (runs in this session), session, claude:<name>, or cli:<tool>/<model> (external CLI via thin-driver). Can be invoked standalone if a plan and state file already exist."
---

# Execute tasks

## Output style

Before writing responses or human-readable files, load [`references/output-style.md`](../../references/output-style.md) from this skill's plugin root and pass its actual contents to each new isolated subagent or driver. Follow its reuse rules; specific output contracts take precedence.

Run the plan's tasks one by one, with TDD. Commit per task. Keep the state file honest. All artifacts stay under `docs/features/`; no `.superpowers/` workspace.

## Gate (dev-flow step 5)

If running inside dev-flow (state file at `docs/features/.feature-states/<feat-name>.state.md` exists), verify **Goal status** is `issue` — or is already `execute` for resume, a red-loop, or an authorized post-PR repair re-entry — before starting. On `issue`, set `execute` before work, with the `Status since:` timestamp (third write of the status-transition protocol). For a repair re-entry, preserve the existing Roles block and completed Tasks; the orchestrator appends the finding's fix as new task work. If neither `issue` nor valid `execute` re-entry applies, stop — a step was skipped — and tell the user which step to run.

Then **verify the branch before any work**: the current branch (`git branch --show-current`) must equal the state file's **Base branch** (the `feat/<n>-<name>` / `fix/<n>-<name>` branch step 4 created). Mismatch → stop and ask — don't switch or commit anything yourself; the user may have uncommitted work where they are. Executing on the wrong branch commits another branch's history into the run — this check is cheap and prevents the most damaging silent mistake in the flow. No state file (standalone) → require a plan path from the user; proceed without the gate.

## Before starting

Dev-flow mode — read the state file's **Roles block** (the Implementer line) before any task work:

- Block has an Implementer lane value (`inline`, `session`, `claude:<name>`, `cli:<tool>/<model>`, `codex:<model>`) → dispatch per `## Model routing`.
- A literal `codex:<model>` Implementer request follows **Shared role routing**, **Host capabilities**, and **Saved role records**, overriding a conflicting Implementer legacy default only.
- Block missing, empty, or the Implementer line absent → **stop; report "step 5's combined Roles ask was skipped"** — do not do any task work, do not re-ask from this skill. Return to new-feature step 5 (the orchestrator asks and writes the picks, then re-invokes). A stop here is a visible gate failure, the same form as the Goal-status gate.
- Malformed lane value (unknown syntax) → BLOCKED stop-and-ask per `references/model-routing.md`'s error contract — never treated as unset.
- Pre-Roles state file (no `## Roles` block): apply the upgrade mapping in new-feature's field rules (old `Implementer mode: inline` → `inline`; old `subagent` no-model → `session`; old `subagent` + model → `claude:<name>`) — read-only, never migrated on disk.
- On Claude Code, ignore the optional **Codex implementer model** state field and the `codex_implementer_model` config key entirely—including malformed values—and apply the existing Claude/CLI lane and model rules, subject to the shared bounded diagnostic-recovery rules below. Do not add a Codex-field legacy ask or state-validation step.
- On Codex, read the optional **Codex implementer model** field as the confirmed run choice: do not re-ask it or unrelated roles. On legacy state with the field missing, keep the stored mode; if configuration has no implementer key, preserve the existing default; if it has a configured model, ask for explicit confirmation before changing mode or claiming that saved model. Missing or malformed required Codex implementation state blocks before task work.

Standalone mode (no state file) → there is no step 5 to return to; this skill asks the Implementer lane itself in `## Choose a mode` below.

## What you need before starting

- The **project index** at `docs/agents/INDEX.md`, when present. Read it once and reuse it while current. Open only task-relevant references and use targeted reads. If the index is absent, continue with the existing project instructions.
- The **plan** at `docs/features/plans/YYYY-MM-DD-<feat-name>.md` — read it once; note its Global Constraints and task list.
- The **state file** — its **Tasks** section mirrors the plan. If it already has `[x]` tasks, resume at the first unchecked one (don't redo done work).
- The repo's test + lint commands (e.g. `flutter test`, `pytest`, `npm test`, `cargo test`). Run the smallest required check per task. In dev-flow, Step 6 runs the full suite + lint; if the project mandates the full suite + lint in Step 5, run it there and record it as a Step 5 project-mandated check, then Step 6 still runs a fresh tester gate. In standalone mode, run the full suite before claiming done.

## Known documentation in build

The plan's task files include documentation affected by the implementation. If a task reveals a needed documentation repair, invoke `dev-flow:doc-fix` with explicit in-flow context: the state-file path, `Goal status: execute`, task authorization, affected docs, and relevant diff. Preserve its proposal-and-user-confirmation rule. Apply confirmed edits before task verification, include their checks, and commit them with the task. The call must not change status or use standalone mode. If docs suggest new scope, stop and ask before changing them.

Implement and verify the requested behavior, keep the code maintainable, and update affected docs in the same task. Replace stale notes, save durable decisions where readers will look for them, and keep progress in the run state or existing tracker. Keep searches, output, and task reports focused.

## Choose a mode

**Dev-flow mode: the Implementer lane is already decided** — the orchestrator asked at step 5 (combined Roles ask) and wrote it to the state file's Roles block; `## Before starting` read it. Do not ask again. This section's recommendation logic ran at step 5 (the orchestrator read the same signal); resume reads the stored pick and proceeds without re-asking.

**Standalone mode (no state file): ask here.** Resolve `roles.implementer` through **Shared role routing** before asking. Prefill the winning `codex:<model>` request and show its source and any overridden legacy default. Only when no shared request wins, use the plan signals below to recommend a lane and apply the host defaults. Ask the dev-flow equivalent for execution mode and implementation model together, explaining the recommendation and offering an override. The same ask confirms the **Implementer context** pick — `shared` / `per-task` / `not-used`, recommended per `references/model-routing.md`'s trade-offs and confirmed by the user in the same turn. For the legacy fallback on Codex, include native-subagent mode and the optional `.dev-flow/config.json` `codex_implementer_model`; retain the confirmed choice throughout the execution loop. On Claude Code, keep the existing lane ask and ignore that Codex-only key. On either host, the standalone ask also accepts a literal shared `codex:<model>` request through **Shared role routing** and **Host capabilities**, revalidated before dispatch; standalone has no **Saved role records**. Don't punt the choice unguided — and don't skip the ask (a small or markdown-only plan is not an exemption). Lead with the recommendation, not a bare "which mode?".

Signal to read: **task count**, **file spread** (how many files the tasks touch), **task coupling** (do later tasks depend on earlier tasks' exact symbols/wording?).

- **`inline`** when ≤3 tasks, docs-only/markdown edits (no test cycle to isolate), or tightly-coupled tasks (subagent isolation *hurts* here); simplest, and you stay in the loop.
- **A subagent lane** (`session`, `claude:<name>`, `cli:<tool>/<model>`, `codex:<model>`) when ≥5 tasks, many files, or genuinely independent tasks (per-task context isolation is a feature). For each task, dispatch a fresh implementer with only that task's brief, then review its work yourself before committing. Independence routes a task to subagent dispatch for **context isolation only** — it is never license for parallel dispatch (one implementer at a time, always).
- **Ambiguous middle** → recommend **`inline`** (staying in the loop wins when the signal is mixed) but name the tradeoff: subagent dispatch buys isolation at the cost of context handoff overhead.

Example: "4 tasks, all in `new-feature.md` (one file, tightly coupled — each edit builds on the prior's wording) → inline. Override to a subagent lane?"

## Model routing

Apply [layered preferences](../../references/model-routing.md#layered-preferences)
before legacy defaults. On Antigravity App or CLI follow
[Antigravity dispatch](../../references/model-routing.md#antigravity-dispatch).
Keep inline explicit. Require a verified worker handle for shared follow-ups.

Lane semantics, the `claude:<name>` resolution rule, availability checks, and the thin-driver flow live in `references/model-routing.md` — the single source; this skill does not re-derive them.

Apply **[Shared role routing](../../references/model-routing.md#shared-role-routing)**, **[Host capabilities](../../references/model-routing.md#host-capabilities)**, and **[Saved role records](../../references/model-routing.md#saved-role-records)** before every dispatch and retry; block on failure without substitution.

- **`inline`** → the shared per-task loop runs in this session; no dispatch.
- **Shared `codex:<model>`** → follow **Shared role routing**, **Host capabilities**, and **Saved role records**; on Claude Code pass the exact ID as one literal argument without shell expansion. This path never falls back to a legacy model default.
- On Claude Code, **`session` / `claude:<name>`** → the "Subagent dispatch" loop below, dispatching via the Agent tool with the resolution rule's model-param / agent-type shape.
- **Built-in `cli:codex/<model>`** → the same loop with the thin-driver flow: the brief + report contract copied verbatim from this skill's own dispatch/report sections into `docs/features/.routing/<feat>/`, the CLI run from the driver subagent, the external model writing the implementer report (containing the RED-phase test output verbatim) to the same `task-N-report.md` path. **The external model never commits** — the driver scopes the diff and commits via `dev-flow:commit`. Sandbox: `workspace-write` per the routing doc's map. Availability checks fail (binary, auth, Bash) → BLOCKED stop-and-ask, never a silent downgrade.
- **Configured `cli:<tool>/<model>`** → [Custom CLI dispatch](../../references/custom-cli-adapters.md#custom-cli-dispatch) on either host. The saved Implementer context must be `per-task`. The coordinator approves the result and exact commit paths before finalization.

- On Codex, native implementation (`session`) uses the saved **Codex implementer model** through the routing doc's shared contract. It is separate from Claude lanes and from the reviewer/tester contracts; `claude:<name>` is not reinterpreted as a native Codex model. Revalidate and keep one implementer at a time. The dispatcher self-reviews and commits via `dev-flow:commit`.
- Across Codex, Claude Code, and CLI, eligible recovery follows the shared one-diagnostic rule below. Keep the confirmed model, context, lane, and backend; no host may automatically upgrade or substitute the implementer.

The rest of this skill has a shared core (state-file updates, bounded recovery, stuck handling, after-all-tasks) plus a per-task loop that differs by mode.

## Shared: state-file updates (both modes)

On every task start and complete, and every test run:
- Flip the task's checkbox (`[ ]` → `[x]` on complete); bump **Updated**.
- Refresh **Last verification** with the latest verified scope and result. Record the exact commands and `PASS/FAIL/NOT RUN` results. In dev-flow, record the task, integration, known documentation, and project-mandated checks run here, without implying the Step 6 lint or tester gate has run. In standalone mode, record the full suite + lint result. A green run clears any `⚠ test failing` annotation on that task.
- If a task's test is currently red, annotate its line `— ⚠ test failing: <one-line reason>`; clear when green. Leave passing/pending un-annotated.
- For inline execution, record execution mode/model provenance in the state's execution note; do not create a separate report subsystem.
- **Bump the index file row** — update the feat's row in `docs/features/.feature-states/.state.md` with the new **Updated** timestamp and re-sort newest-first. Status stays `execute`; just keep the row's timestamp honest so the index's "current/last run" stays accurate during a long execute.

Never stage or commit `docs/features/` (state, spec, plan, briefs). Stage the task's source files explicitly.

## Inline mode — per-task loop

For each unchecked task, in order. Use the smallest targeted RED/GREEN checks that prove the task’s behavior; keep task-completion checks and Step 6’s independent full test + lint gate separate.

1. **Read the task** — its `**Files:**` block names what to create/modify and which test covers it.
2. **RED** — write the failing test for the task's behavior. Follow `dev-flow:tdd`: one behavior, clear name, test at a public seam with real code (no mocks unless unavoidable).
3. **Verify RED** — run the test, confirm it fails for the right reason (feature missing, not a typo). Passes immediately → the test is wrong; fix it before implementing.
4. **GREEN** — implement the minimal code to pass. Don't add behavior the test doesn't require (YAGNI). Keep it clean as you write — small single-purpose functions, descriptive names, no magic numbers; `dev-flow:review`'s clean-code pass (step 7) is the backstop checklist, not a license to defer. Check the task's known docs; if repair is needed, use the explicit in-flow procedure above and wait for user confirmation before applying.
5. **Verify GREEN** — run the test, confirm it passes and no other test broke, including checks for the task's confirmed documentation edits.
6. **Commit** — stage the task's files explicitly, commit via `dev-flow:commit` (Conventional Commits, no AI attribution). Fallback: follow the same rules inline.
7. **Update the state file** (shared rules above).

## Subagent dispatch — per-task loop (`session` / `claude:<name>` / `cli:<tool>/<model>`)

Per-task subagent isolation: the implementer sees only its task, you stay clean for coordination. Use the routing reference’s isolated-worker brief boundary; this skill supplies only the task-specific inputs.
 Artifacts (briefs, reports) go under `docs/features/.sdd/<feat-name>/` — gitignored, same folder as everything else; cleanup at "After all tasks" preserves any report or **brief** still cited by the run's verification evidence, review reports, or open repair findings.

**Context lifecycle (from the state file's Implementer context pick):** `per-task` runs the loop below as-is. Under `shared`, the first dispatch **starts the worker**; each later task is a **follow-up to that same worker** — the conversation carries the tasks' shared context (exact symbols, wording, decisions) instead of being rebuilt per dispatch. The loop shape is otherwise identical: one task at a time, and every task keeps its own brief, its own TDD cycle, its own report, and your coordinator check — shared context never merges task verification or report boundaries.

For a confirmed local route such as Ollama, include **Local implementer verification** in the task brief.

For each unchecked task, in order:

1. **Write the brief** to `docs/features/.sdd/<feat-name>/task-N-brief.md` — the task's full text from the plan plus exact values (signatures, test cases, magic strings) the implementer must use verbatim. The brief is the single source of requirements; the dispatch prompt points to it, not the whole plan. Give fresh workers only the project links or excerpts needed for that task. On a `shared` follow-up, **do not re-send shared guidance already delivered and unchanged** (the worker has it); a follow-up brief carries only what changed since the last dispatch or could not be confirmed as delivered — if delivery of some prior guidance can't be confirmed, reload it rather than assume. This mirrors #107's context-reuse rules: reuse unchanged guidance, reload on change or on losing the ability to establish the version.
2. **Before every dispatch — live recheck**: current branch equals the state's Base branch; note HEAD; check `git status --short` for dirty paths relevant to the task. On a `shared` **follow-up**, also re-confirm the existing worker is reachable (a follow-up to a lost worker is a stop, not a silent restart); the first `shared` dispatch *creates* the worker — host/model capability was verified at the pick, and each `per-task` dispatch creates a fresh worker by definition. Update the brief for what changed; never treat the orchestrator's memory as a substitute for live evidence.
3. **Dispatch the implementer** with: (a) one line on where this task fits; (b) the brief path ("read this first — your requirements"); (c) interfaces/decisions from earlier tasks the brief can't know; (d) a report-file path `docs/features/.sdd/<feat-name>/task-N-report.md` and the report contract (full report written there; the coordinator reads it before acting; returns only status, commits, one-line test summary, concerns, the report path, and an **Execution model** line recording the configured native selection or explicit session default — never an actual backend identifier unless the tool exposes one). Dispatch with the selected lane's existing model rule. For native Codex implementation, use the confirmed choice through `## Model routing` and never choose a different model from task shape. In the dispatch prompt: "Follow clean code as you write — small single-purpose functions, descriptive names, no magic numbers; manage errors where the plan expects failure." Implementers follow `dev-flow:tdd` for their test cycle (watch the test fail first; honest assertions at public seams). **Never dispatch more than one implementer in parallel or while another writer could still act** — serial is a correctness rule (rationale in the "What not to do" entry below), and only one writer exists at any moment (a waiting task must not write or commit).
4. **Handle the report:**
   - **DONE** → review (step 5).
   - **DONE_WITH_CONCERNS** → read concerns; address correctness/scope ones before review, note observations and proceed.
   - For a custom adapter, finalize a valid **NEEDS_CONTEXT** report as `needs_context` or a valid ordinary implementation failure report as `worker_failed` through the [custom attempt interface](../../references/custom-cli-adapters.md#durable-custom-cli-attempt-interface). Record the terminal disposition and stop the task.
   - For other subagent lanes, **NEEDS_CONTEXT** or an ordinary implementation failure → follow `references/model-routing.md`'s one diagnostic recovery for the same issue. Before dispatch, read and update the existing execution note and task report with the stable issue identity, original error, diagnosis, revised bounded brief, recovery-used marker, and result. Confirm diagnostic capability; if unconfirmed, stop and report. The one recovery retry retains the same confirmed model and other routing. The native selection stays unchanged; Claude Code and CLI keep their existing model rules, without automatic escalation. Send the revised handoff to the original worker using unchanged context, lane, and backend. If resume shows this same issue already used its opportunity, or the worker cannot receive the handoff, stop and report. A failed revised handoff also stops; a distinct root cause gets its own identity and is evaluated separately.
   - **BLOCKED** from quota, identity, permissions, model/tool unavailability, or failed dispatch → preserve the original reason and stop immediately; these do not consume recovery. Never substitute a model, context, lane, or backend. Other blocked outcomes (task too large or plan defect) are surfaced or split only as the plan permits; no automatic model escalation or coordinator takeover.
5. **Review the task yourself** — you hold cross-task context the implementer lacks.
   - For a custom adapter, follow [Review a custom implementer result](../../references/custom-cli-adapters.md#review-a-custom-implementer-result) before authorizing finalization. Include the active claim when handing off an in-flow documentation fix.
   - For other subagent lanes, read `git diff <BASE>..HEAD`, where BASE is the commit before the implementer ran.

   Check task compliance, scope, integration with earlier tasks, leftover code, and known documentation. Confirm tests assert real behavior and failed for the expected reason before the fix. Use the explicit in-flow `dev-flow:doc-fix` procedure for required documentation edits. This task check precedes the independent step 7 review. Advance to step 6 after approval. For a rejected custom result, use its one-shot disposition. For other subagent lanes, follow the same bounded diagnostic-recovery rule with the original implementer.
6. **Commit** — for a custom adapter, finalize the approved report and commit intent through the shared helper. Use its terminal record and commit SHA. For other routes, stage the task's files explicitly and commit via `dev-flow:commit`. A compliant implementer commit may be kept.
7. **Update the state file** (shared rules above) — under `shared`, include the worker handle (how to reach it) and the current task scope in the execution note, so a resume or repair can recheck against live state.

Keep your own context clean: everything you paste into a dispatch and everything a subagent prints back stays resident. Hand artifacts over as files (brief, report), not inline dumps.

## Local implementer verification

For a confirmed local implementer such as Ollama through a configured custom adapter, add the instructions below to the existing task brief before dispatch. Reuse the approved task contract and confirmed repository commands. If the selected route cannot run required checks within its execution boundary, mark them `NOT RUN`, report the blocker through the existing role contract, and keep the task unchecked.

> Follow the task's TDD steps and run its required local checks, including lint, typecheck, and tests where the project requires them. If a check fails after implementation, fix the cause within the approved task scope and rerun the exact failed command. Allow at most two fix-and-rerun rounds total in this task attempt. The expected TDD RED result is not a repair round. Once the failed check passes, rerun all required task checks. Stop on a remaining failure after the second round or on a route, permission, tool, or scope blocker.
>
> In the existing report, record changed paths, repair rounds used, each command's `PASS/FAIL/NOT RUN`, test counts if available, and the first actionable error with relevant stack lines for any remaining blocker. Keep full results in the report and return the status and report path under the existing output contract.

These rounds run inside the same worker invocation. Use the existing custom attempt disposition for a terminal failure. No additional dispatch, route change, or sandbox change follows from this check. The coordinator still runs the after-all-tasks task-completion checks and Step 6 still uses a fresh independent tester.

## When a task gets stuck (both modes)

- **Test won't go green after a real attempt**: stop, don't push through. Re-read the task and relevant code. If the plan is wrong (the task as written can't be satisfied), surface it to the user — that's a plan defect, not an implementation problem.
- **`shared` worker problems** — context/conversation grown too long, the worker lost or unreachable, or repeated follow-up failures: **first preserve** the current report, the dirty diff, and the latest verification result (they are evidence the next path needs), then **stop dispatching** and present the user the explicit choices: a new worker on the same model, or one of the run's other existing modes (`per-task`, `inline`). Switch only on the user's explicit confirmation — never silently, and never run the new worker alongside the old one. Tasks interrupted this way stay unchecked; no task is marked complete on the strength of a lost conversation. On resume after such a stop, recheck the execution note against live state and the (possibly recreated) worker before continuing; do not claim the old conversation still lives unless it verifiably does. Any eligible recovery uses one revised brief with the same worker and unchanged routing; a repeated same-issue failure stops. Testing (step 6) and the main review (step 7) stay independent, with evidence bound to the current version.
- **Scope creeps into the task**: if implementing reveals work the plan didn't list, note it and ask whether to add a task or defer. Don't silently expand the commit.
- **A task depends on a later task's symbol**: the plan is mis-ordered. Surface it; reorder in the plan rather than jumping ahead.
- **A review finding asks for a behavior-preserving refactor** (rename, extract — no behavior change): apply it without writing a new failing test. The existing green suite is the guard — `dev-flow:tdd`'s Iron Law exception covers this case.

## After all tasks

- In dev-flow mode, run every required task, integration, known documentation, and project-mandated check. Only hand off when every required check shows `PASS`. A `FAIL` or `NOT RUN` required check blocks here in execute. Do not run the full test + lint suite here unless the project mandates it; if it is mandated, run it and record that result, then Step 6 still runs a fresh tester gate.
- Update **Last verification** with the exact scope and results: the commands run, `PASS/FAIL/NOT RUN` per required check, and the Step 5 evidence scope. In dev-flow, record task, integration, known documentation, and project-mandated checks, then hand off to Step 6 for the full suite, lint, and honesty scan. In standalone mode, run the full test + lint suite yourself before claiming done.
- In subagent-dispatch lanes (`session`/`claude:`/`cli:`): `docs/features/.sdd/<feat-name>/` (and `.routing/<feat>/` on the cli lane) is no longer needed for dispatch — but check before deleting: any **report or brief** still cited by the run's verification evidence, review reports, or open repair findings **stays**, along with the linked artifacts those references need to stay readable (a cited report's requirements brief travels with it). Deleting only safe-to-delete leftovers is a plain `rm` of named leftovers — never a broader cleanup. The git history is the record for committed work, not for these local evidence chains.
- Do **not** open the PR here — that's dev-flow step 9. Do **not** run any branch-finishing skill — this workflow's merge is manual (step 10), not a local merge.
- Hand back to `/new-feature`: it invokes `dev-flow:test` (step 6) next, then `dev-flow:review` (step 7), then advances to step 8.

## What not to do

- **No `git add -A` / `git add .`** — stage the task's files explicitly.
- **No staging or committing `docs/features/`** — state, spec, plan, and subagent briefs/reports are gitignored; if untracked shows, gitignore drifted — fix the ignore, don't commit.
- **No skipping verify-RED** — if you didn't watch the test fail (inline) or the implementer's report doesn't show it failing first (subagent), you don't know it tests the right thing.
- **No committing a red task** — tests must be green before the commit.
- **No pushing** — this skill commits only. Push is step 9.
- **No parallel implementers** (any subagent lane) — one at a time, and that's a correctness rule, not a convenience one. Conflicts are only the symptom of a shared tree; even with git-worktree isolation the three real reasons survive: TDD verify-RED attribution (a red test must be attributable to its task — across worktrees, that judgment breaks), per-task commit ordering (each commit gates on the prior task's green suite), and integration (serial — tasks are rarely independent enough to parallelize, and coordinator-side review+commit is serial anyway, so worktrees buy little wall-clock for much correctness risk).
