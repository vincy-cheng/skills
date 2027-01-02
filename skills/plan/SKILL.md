---
name: plan
description: Use when turning an approved spec or settled requirements into an implementation plan — bite-sized ordered tasks with files, TDD shape, and a flow chart. Runs standalone in any repo, or as the engine of dev-flow step 3 (invoked by the new-feature command).
---

# Planning

## Output style

Before writing responses or human-readable files, load [`references/output-style.md`](../../references/output-style.md) from this skill's plugin root and pass its actual contents to each new isolated subagent or driver. Follow its reuse rules; specific output contracts take precedence.

Only when work appears repeated, consult [recurring work](../../references/recurring-work.md) at delivery of the user's requested outcome. Only the user-facing skill may suggest once, subject to its output contract. Skip nested calls, subagents, internal steps, confirmation prompts and resume events.

Turn an approved design into a complete implementation plan — bite-sized tasks a fresh implementer could execute one by one with TDD.

**Core principle:** The plan is complete only when every downstream consumer can run from it alone. In a dev-flow run those consumers are steps 4–11; standalone, they're whoever executes next. **No implementation action** — the plan is written, presented, and approved; building starts after approval. The terminal state is the approved plan **carrying its `## Plan review pass` section** — see below; a plan without one is not approvable.

**Precondition:** an approved spec or settled requirements. If neither exists, do not write the plan — say so and ask for the design to be settled first (in a dev-flow run, that means back to step 1 / `dev-flow:brainstorm`; never invent requirements to fill the gap).

## The contract

A plan serves these consumers; every one must be satisfiable from the plan document alone:

| Consumer | What it needs from the plan |
|----------|------------------------------|
| Issue draft | Overview text, scope, acceptance-criteria fragments per task including each unverified acceptance path and its blocker |
| Task execution (TDD) | Ordered bite-sized tasks; per-task Files block; test-first shape via `dev-flow:tdd` |
| State file | The task list, copyable verbatim as `- [ ]` items |
| Coverage checks (test/review) | Plan tasks to check spec/plan coverage against |
| The reader | The flow chart — task order plus per-task blast radius at a glance |

If a consumer's need is unmet, the plan is incomplete — fix the plan, not the consumer.

## Mandatory plan sections

Write the plan to:

```
docs/features/plans/YYYY-MM-DD-<feat-name>.md
```

(dev-flow conventions: always under `docs/features/` — never `docs/superpowers/`; the plan is never committed.)

In this order:

1. **Overview** — one paragraph; what changes end-to-end; links the spec (a `docs/features/specs/YYYY-MM-DD-<feat-name>-design.md` path — never linked from committed files). For a split feature, include the current run's outcome, verification method, expected result, and `Dependencies` line (including explicit "None").
2. **Global Constraints** — rules every task inherits: conventions, never-commit rules, commit style, suite-green requirement, and confirmed repository verification commands. Resolve spec paths and interfaces marked for verification against the repository before assigning them to tasks. Flag any required command that still needs confirmation.
   - **Acceptance preflight:** Apply only to a critical check that depends on an unconfirmed environment.
   - Reuse current evidence; do not rerun it.
   - Try the smallest authorized, read-only representative path before approval; never mutate unapproved or production data.
   - Example: the test account can sign in, the fixture is available, and the browser can inspect the state.
   - The proposed feature may still be absent.
   - Record setup, entry point, observation, expected evidence, and blocker.
   - An environment failure leaves that path as an unverified acceptance path.
   - Approval needs explicit user confirmation of each such path before approval.
   - Reusable setup stays in the repository's verification skill or testing documentation; the plan links to it and never copies it.
3. **Flow Chart** — mandatory (see below).
4. **File Structure** — the files created/modified, as a tree keyed to tasks.
5. **Tasks** — the task list (rules below).

## Flow Chart

The plan must include a `## Flow Chart` section, right after Global Constraints and before File Structure. A Mermaid `flowchart` showing what to do and what changes:

- Each task is a node labeled `Task N: <name>`, connected in execution order with `-->`.
- Draw a dependency edge (`-.->` labeled `blocks`) where a later task depends on an earlier task's exact output — surfaces the critical path.
- State each task's files **inside its node label** — e.g. `T1["Task 1: name<br/>changes: file_a, file_b"]`. A bare `Task N changes:` line outside a node label is invalid Mermaid and breaks the chart — never omit the "what changes".

Keep it honest: every task node matches a `### Task N` heading; every file under a node appears in that task's **Files:** block. Update the chart in the same edit if tasks change — a stale flow chart is worse than none.

## Task rules

- **Bite-sized and ordered** — each task is one concern, independently verifiable, executable in order without jumping ahead.
- **Test-first shape** — each task states its test (what failing check proves it) and its verification command; follow `dev-flow:tdd` for the red-green loop. For docs-only work, the test is the repo's consistency suite or an explicit grep check — state it.
- **Files block** — every task lists the files it creates/modifies.
- **Risk line** — every task carries a `Risk:` line beside its `**Files:**` block: `Risk: low` or `Risk: high — <category>`. Low must be written explicitly — **unmarked ≠ low** (fail-closed; a task with no Risk line is a defect, not a default-low). High names one of four categories — the bars, not a list: **executable-code** (newly introduced privileged/triggered execution paths, not file-type presence), **destructive-operations** (commands that delete or force-rewrite), **auth-permissions** (auth spine, middleware, permission checks, session handling), **blast-radius** (diff breadth out of proportion to the task's stated scope). The human sees the full risk surface at plan approval. The `Risk:` line rides in the plan's task body only — the state file's Tasks copy stays clean `- [ ]` main text; tier info lands in the state's Risk tier field via the step-7 recheck, not in the copied lines (the verbatim-copyable contract is preserved).
- **Size classification** — classify review depth before the plan is presented. A plan is **small** only when it has ≤3 tasks, one existing behavior, shared context, no unresolved architecture or cross-system dependency, and every `Risk:` line `low`. Missing or unproven evidence is not small. Otherwise, the plan is ordinary; the four high-risk categories cover any size.
- **Verbatim-copyable** — the task list is what the state file's Tasks block copies; write them as clean `- [ ]` lines.
- **Issue material** — each task carries an acceptance fragment the issue can lift directly. Check each acceptance fragment against the spec. Keep the approved domain term verbatim alongside its observable result and preserve scope. For a split feature, include the current run’s outcome, verification method, expected result and dependencies in the overview. Copy the spec’s Dependencies line, including an explicit “None”. Repeat the concrete input, action and expected result in the plan’s acceptance text so the check can run from the plan alone. Distinguish issue prerequisites from task order.
- **Verification per task** — name the command that proves the task done (the repo's suite, a grep, a lint run).
- **Trace agreed acceptance** — link each task to the source requirement and preserve its boundary. Name the verification method and expected evidence. Do not create a reviewer-authored requirement set; reviewers assess the spec's criteria. If a legacy spec lacks acceptance detail, ask the user to fill the gap and record the answer without guessing approval.

## Prose quality (plan text)

Plans are read by humans at every checkpoint. Write them under the brainstorm skill's prose-quality rules (one term per concept, frozen modals — shall, must, will, may never swap force — sentences ≲ 20 words, no vague quantifiers, active voice); those rules live once in `skills/brainstorm/SKILL.md` *Spec output*.

- Separate Markdown blocks with one blank line. Put each task label (`RED`, `GREEN`, `Verify`, `Acceptance`) on its own line, with a blank line before its content.
- Use numbered lists for ordered actions and bullets for independent checks or acceptance conditions. Put one action or condition in each item.
- Keep background and rationale in short paragraphs of one or two sentences.
- Keep task checklist lines verbatim-copyable. Preserve the `Risk:` lines and `**Files:**` blocks during style edits.

## Self-review

Before presenting the plan, check it with fresh eyes and fix inline: every task has a `Risk:` line (a task missing one is a fail-closed defect, not a default-low — fix it before the plan is presented); no placeholders ("TBD", "TODO"); the Flow Chart's nodes match the `### Task N` headings and their files match the `**Files:**` blocks; the task list is clean `- [ ]` lines, copyable verbatim. Check the Markdown layout against the prose-quality rules above.

## Plan review pass

Apply [layered preferences](../../references/model-routing.md#layered-preferences)
before legacy defaults. On Antigravity App or CLI follow
[Antigravity dispatch](../../references/model-routing.md#antigravity-dispatch).
Use the plan_review group for independent passes.

After generation and self-review, use the size classification.

- **Eligible small plan:** the author may run a self-check instead of dispatching a plan reviewer. Show this choice to the user; the user may require the independent pass.
- **Ordinary:** an ordinary or high-risk plan keeps an independent reviewer. It checks task coverage, order, and dependencies. Standalone work uses the same classification; insufficient classification evidence keeps the independent review.

For independent review, resolve `plan_review` through **Shared role routing** and **Host capabilities** in `references/model-routing.md`, using the active-host **Per-step reviewer groups** and **Review batches** rules before every dispatch and retry; block on failure without substitution. Plan-review routing is config-only: announce the resolved route before dispatch without a new prompt and create no saved role records. Keep review batches in fresh independent contexts with full membership, frozen input and report identity. Never mix batches across group or route changes. Every member receives the same current spec and plan and checks both dimensions in one review: (1) coverage, order, and dependencies; (2) adversarial quality — failure modes, over-building, simpler alternatives, domain constraints, and whether the plan solves the right problem. This remains one plan-review stage. A revised plan invalidates the complete prior group; rerun all selected reviewers, counting each batch as one dispatch round within the existing two-rework-round limit.

**Dispatch.** Fresh subagent, read-only critique. Resolve the host before choosing a model. Semantics live in `references/model-routing.md` — the single source.

- **Codex:** resolve the active-host `codex_reviewers.plan_review` group first, then a literal shared `codex:<model>` request from config `roles.reviewer`, then `codex_reviewer_model` per **Codex reviewer model** in that reference, then the session default. Ignore unprefixed Claude lanes, including `cli:codex/<model>`. Validate each native model before dispatch. Invalid or unavailable routes → BLOCKED without fallback. Standalone mode reads the target repo's config without a lane ask.
- **Claude Code:** resolve the active-host `reviewers.plan_review` group first; when absent, preserve config `roles.reviewer` (`session` when unset) and the existing standalone ask, with a literal `codex:<model>` request resolved through **Shared role routing**. A configured external reviewer follows [Custom CLI dispatch](../../references/custom-cli-adapters.md#custom-cli-dispatch) with read-only permissions and the same independent review report. Invalid or unavailable routes → BLOCKED stop-and-ask, never a silent downgrade.
- **Antigravity:** resolve the active-host `hosts.antigravity.reviewers.plan_review` or `shared_reviewers.plan_review` group first, then `hosts.antigravity.roles.reviewer`, then a shared `codex:<model>` or alias default under **Antigravity dispatch** (config-only, no saved role records). Require enforced read-only review; invalid or unsupported routes → BLOCKED without fallback.

**Checklist — judgment only.** Each reviewer reports separate coverage/order and adversarial outcomes against the same spec and plan. Coverage checks whether the task list covers the spec, whether order and dependencies are sound, and whether work is missing or out of scope. Adversarial quality checks failure modes, unnecessary complexity, simpler alternatives, domain constraints, and whether the plan solves the right problem. The reviewer does **not** re-run the contract-shaped checks above — `## Self-review` owns Risk-line, Flow-chart, and verbatim-copyable presence.

**Verdict — binary.** Each independent reviewer returns `pass` or `needs-rework` for both dimensions; the group passes only when every reviewer clears both. A FUNDAMENTAL finding requires rework; keep MINOR findings and their handling visible. An explicit user adjudication may record a finding as false positive with the user's reason, but must remain visible and cannot be described as unanimous clearance. On any rework, revise the plan and rerun the complete group — maximum 2 rework rounds (3 dispatch batches total). Still `needs-rework` after round 2 → stop and present findings. Recheck size classification before approval, when tasks or scope change, and when repair adds work. If the self-check is no longer valid, add the independent review and any required human re-approval before affected work continues.

**Recording.** `## Plan review pass` records the size classification and classification basis, applicability, self-check or independent route, exact reviewed-material identity, and for each reviewer: route, report evidence, explicit completion, coverage/order verdict, adversarial verdict, findings, and handling. Record the final aggregate and round. A heading, claimed dispatch, empty response, missing report, stale material, or one member's pass is incomplete evidence. Preserve explicit eligible trivial-plan self-checks honestly; they are not independent reviews. Before approval, verify the complete evidence matches the current spec and plan. Existing passes remain valid only for the rule and material they explicitly document; a legacy plan with missing evidence requires the issue-gate's explicit legacy choice or a completed review. A plan without a complete applicable pass is **not approvable**.

**Blocked pass and approval boundary.** A required review that is missing, incomplete, stale, `BLOCKED`, or `needs-rework` leaves the plan as a draft; report the specific prerequisite. User approval of an incomplete pass does not clear or satisfy the missing review. Preserve the narrow legacy exception already defined here: a pre-existing plan with missing evidence may proceed only through the issue-gate's explicitly recorded legacy choice or a completed review. A user may adjudicate an individual reviewer finding with a recorded reason, but the finding remains visible and adjudication does not turn an incomplete group into a pass. In-flow handoff to issue creation requires both a complete applicable pass and separate user approval; this skill does not advance the workflow.

When a dev-flow spec is supplied or referenced, verify its `## Viability pass` before generating the plan. In an orchestrated Step 2→3 handoff, the plan engine may consume Step 2's completed validation only when the handoff explicitly supplies the spec identity and bound viability evidence and the current spec is unchanged. Otherwise validate it here. Architectural work requires completed current `red_team` evidence per the brainstorm contract; a heading or claimed dispatch alone does not count. A spec confirmed to predate this requirement may proceed only with the user's explicit legacy choice recorded in that section; absence alone never counts as the choice or as review completion. Bounded self-checks and spike behavior keep their existing treatment. If evidence is missing or stale, stop and return to the spec step for repair.

## Standalone mode

In any repo, without dev-flow: standalone work uses the same sections, contract, size classification, and review-depth rule. With insufficient classification evidence, it keeps the independent plan review. The consumers are whoever executes next (a human, an agent session, a team). Save the plan wherever the repo's convention puts planning docs; if none, use `docs/plans/`. Standalone mode ends by presenting the plan and its pass for explicit user approval, then stopping; approval does not automatically start implementation.

## dev-flow integration

**In-flow mode:** invoked by `dev-flow:new-feature` step 3.

- **No handoff.** This skill never advances, skips, or reorders dev-flow steps, and never invokes other skills. Its terminal state is the approved plan carrying its `## Plan review pass` section — see above; control returns to the orchestrator; step order is governed solely by the hard gate in `skills/new-feature/SKILL.md`.
- Plans are never committed. Artifacts stay under `docs/features/` — never `.superpowers/`.
