---
name: brainstorm
description: Use when designing or exploring a feature or fix before building it — turn an idea into a validated design and spec through collaborative dialogue. Runs standalone in any repo, or as the engine of dev-flow step 1 (invoked by the new-feature command).
---

# Brainstorming

## Output style

Before writing responses or human-readable files, load [`references/output-style.md`](../../references/output-style.md) from this skill's plugin root and pass its actual contents to each new isolated subagent or driver. Follow its reuse rules; specific output contracts take precedence.

Only when work appears repeated, consult [recurring work](../../references/recurring-work.md) at delivery of the user's requested outcome. Only the user-facing skill may suggest once, subject to its output contract. Skip nested calls, subagents, internal steps, confirmation prompts and resume events.

Turn an idea into a validated design and a written spec — through collaborative dialogue, never implementation.

**Core principle:** No implementation action until your human partner approves the design.

Run standalone in any repo, or invoked by `dev-flow:new-feature` (step 1) inside a dev-flow run. Either way the dialogue is the same.

## The Iron Law

```
NO IMPLEMENTATION ACTION BEFORE EXPLICIT DESIGN APPROVAL
```

No code, no scaffolding, no project setup, no "small start" — nothing that changes the system until your human partner says yes to the design.

**What scales with the task is the artifact — never the approval.** A todo list or a config change still gets a design presented and approved; it may be two sentences in chat, but the gate never drops.

## Three paths

Classify the request before your first question and say the classification out loud, so your human partner can override it:

- **Spike** — a feasibility question whose output is an answer, not code you keep. Present the question and probe plan in 2-3 sentences, get a nod, investigate cheaply, report a recommendation. Anything built stays labeled throwaway.
- **Bounded** — a well-scoped change to a flow that already exists in this repo (a new flag, a small endpoint, a one-file fix). Ask the clarifying questions that matter, present a short design in chat, get explicit approval.
- **Architectural** — new projects, new subsystems, changes that restructure how components fit together. Full process: questions, approaches, sectioned design, written spec.

When in doubt between two paths, take the heavier one. **The ratchet is one-way:** hidden complexity discovered mid-task upgrades the path — stop, say so, step up. Nothing downgrades.

**In dev-flow, every path still writes the spec doc** (see Spec output below) so the next step has its artifact — the path scales how much dialogue precedes it. Standalone, a spike's terminal state is a reported recommendation and a bounded task's is the approved in-chat design; a user asking to keep spike output is a new request — classify it.

In dev-flow, write the path and reason to **Design classification** in the run state on first classification and on every upgrade. On resume, read the record before classifying. Preserve the highest recorded path and confirm the prior path with the user if a legacy run lacks sufficient evidence.

**Review applicability notice.** When you classify the task, resume design work, upgrade its classification, or report design review progress before approval, tell the user the current path, which design review applies, and why that path fits this task. Include an explicit invitation to request deeper review in every notice, including when review is pending or the prior reports are stale. On upgrade, explicitly replace the earlier decision before continuing toward approval.

- **Bounded:** an author self-check applies. Independent red-team review is not required.
- **Architectural:** independent red-team review is required before design approval.
- **Spike:** this is a feasibility investigation. The design approval red-team gate does not apply to the spike.

Use the current design and evidence when reporting review progress. Label an author self-check as such. A planned or dispatched independent review is pending. Report a completed independent pass only after verifying the current material, reports, and outcome under the viability rules below. If the design changed, report that current evidence is still needed. A verified review pass still requires the user to approve the design.

## Interview

Anchor the dialogue before design work. Ask directly, one at a time, multiple-choice when possible:

1. **What problem are we solving?**
2. **Feature or fix?** (in dev-flow this confirms the run's **Kind** — the orchestrator sets it at state-file creation and passes it in the brief; standalone with no brief, this question asks and carries it forward itself)
3. **Scope boundaries** — what's in, what's out?
4. **What does success look like?**

The answers become the brief for the design dialogue.

**A brief may already exist** — passed in by the caller, or established in an earlier conversation. Confirm it, don't re-derive it: restate problem/kind/scope/success as received and ask only what's genuinely open.

## Idea-folder ingestion

If the arguments reference an idea folder (`ideas/[<project>/]<slug>/`, the output of `dev-flow:new-idea`) and it exists, read its docs **before** anything else and treat them as the established brief — don't re-derive what's settled:

- `README.md` → problem/goal — the starting brief, carried forward.
- `design.md` → proposed approach — the starting point for design decisions; settled choices aren't re-litigated.
- `cost.md` → constraints — a decided tier/price is a spec constraint, not an open question (may be absent; proceed without it).
- `plan.md` → milestone shape — seeds the approach discussion; still refined here, not copied.
- `research.md`, `tl-dr.md` → background; load on demand.

Record the folder path in the state file's References (in a dev-flow run). The interview trims to confirmation: restate problem/kind/scope/success as read from the folder and ask only "did I read this right?" plus anything genuinely open. The folder docs don't close the design dialogue — they open it further along.

If the path doesn't exist, say so and proceed as a normal fresh start.

## Overview-spec ingestion

If the arguments reference an overview spec (`docs/features/specs/YYYY-MM-DD-<feat-name>-overview.md`, written by a decomposed roadmap's first run) and it exists, read it **before** anything else. The named run's entry is the established brief — its problem, scope, checks, expected results, dependencies and deferred checklist are settled where recorded; don't re-derive them. Later-run entries are context, not commitments. Record the path in the state file's References (the `Overview:` line, in a dev-flow run). The interview trims to confirmation: restate the run's entry as read and ask only "did I read this right?" plus anything genuinely open.

If the path doesn't exist, say so and proceed as a normal fresh start.

## Explore before asking

Facts are your job, never your human partner's. Before asking design questions, check the current project state: files, docs, recent commits. Anything you could look up yourself, look up — bring findings to the dialogue, don't ask the user for them. Where existing code has problems that affect the work (a file grown too large, unclear boundaries), include targeted improvements as part of the design — but no unrelated refactoring.

Search and research are **read-only**: when the surface is large (many directories, multi-source web research), fan out parallel Explore/research subagents freely. This is the free counterpart to execute-tasks' serial rule — one-at-a-time applies only to tree-mutating implementers, never to reading.

## Domain decisions

Even a clear brief can hide a choice. Check constraints, failure modes, source data and ways to verify the result. Select concepts by their effect on the design or acceptance, with no fixed count. Give a short overview before asking about the first open decision. For each relevant concept, name it, explain it in plain language and show what changes. When two behaviors are independent, let the user choose either alone or both. Ask an open question if the options would assume an unconfirmed behavior. Skip settled questions.

For example, idempotency means retrying one payment request has one effect. Duplicate detection flags separate payments that look alike. Explain the risk to the user before asking for a decision. For example, a legitimate second purchase for the same amount could be flagged by mistake. Ask how a retry and a second same-amount purchase should behave. Only include behavior the user approves.

Use a technical term directly when it preserves the user's meaning. If it implies a particular solution or interpretation, explain the alternatives and ask first. In Chinese, prefer familiar wording. Keep the English term when the translation is uncommon or the team uses English. Explain it in plain Chinese on first use. Keep the chosen term consistent through the spec, plan and issue.

Resolve vague goals with examples or measurable conditions, one question at a time. For “make search faster,” establish the operation, representative workload, baseline or measurement method, and agreed target. Ask for missing evidence or agreement before recording a target.

## The design tree

Map the design as a **tree**: every decision branches into the decisions that hang off it. Work the tree **one question per message**.

The **frontier** is every decision whose prerequisites are already settled — the questions you can ask *now* without guessing at answers you haven't heard. Track the frontier internally: compute it before each question, and recompute it after each answer (settled decisions push it outward and unblock the decisions that hung off them). A question whose prerequisites aren't settled belongs *later* — never ask it now.

Ask one frontier question per message, then stop and wait for the answer:

```
❓ **<question>**

- **<option A>** — <one line>
- **<option B>** — <one line>
- **<option C>** — <one line>

➡️ <your recommendation — one short line, or only when asked>
```

Max 2-3 options per question, one line each — no long per-option explanations. Give your recommendation either as one short inline line or only when asked; never a paragraph of advocacy. Some questions have no options — an open question is fine too.

The session is done when the frontier is empty: every branch visited, nothing left silently assumed.

**Flag decomposition early.** Before detailed questions, look for independently verifiable outcomes across subsystems or within one subsystem. For each proposed slice, show how to demonstrate it and what must be available first. Ask whether to split. If the user declines the split, keep one run and one issue. Do not write an overview for a single run.

Before drafting the roadmap, clarify how the outcomes interact. When one run builds on another, include a combined check in the initial roadmap that distinguishes the later result from either behavior alone.

For an approved split, write `docs/features/specs/YYYY-MM-DD-<feat-name>-overview.md`. List the runs in order. For each run, record the outcome, verification method, expected result and dependencies, plus its deferred checklist. Write “None” for no dependencies. Refer to a prerequisite by work name until an issue exists. Each run has its own spec, plan and implementation cycle. Start with the first run. Carry its approved scope, checks, expected results and dependencies into its spec. Clarify gaps in older roadmaps before relying on them. Repeat for each later run when selected.

**Re-anchor on drift.** A question can be locally reasonable and still drift off the brief. **Before each frontier question**, run one internal check: does answering this move the design within the problem and scope stated in the interview? If you notice the current thread has drifted (interesting, but outside the stated problem or scope), stop and say so out loud — do not silently change direction: (1) name the drift, (2) restate the problem in one line to re-anchor, (3) make the capture-or-drop decision on the drifted thread out loud: if it is worth keeping, propose filing it as a GitHub issue (a new one, or folded into a related existing issue) and create it only after the user confirms — issue creation is outward-facing and never fires silently mid-dialogue; if it is not worth keeping, say you are consciously dropping it. Never silently discard a drifted thread.

## Approaches

Once you understand what you're building, propose **2-3 approaches** with trade-offs. Present them conversationally, lead with your recommendation and reasoning. **YAGNI ruthlessly** — remove unnecessary features from every approach before presenting.

## Presenting the design

Present the design in sections scaled to their complexity — a few sentences if straightforward, a couple of paragraphs if nuanced. Ask after each section whether it looks right so far. Cover: architecture, components, data flow, error handling, testing.

**Design for isolation:** break the system into units that each have one clear purpose, communicate through well-defined interfaces, and can be understood and tested independently. For each unit you should be able to answer: what does it do, how do you use it, what does it depend on? If you can't change the internals without breaking consumers, the boundaries need work.

**Viability pass — pressure-test before approval.** Before approval, architectural designs resolve `red_team` per `references/model-routing.md` (**Per-step reviewer groups** and **Review batches**). Give every reviewer the same design proposal, problem statement, and adversarial checklist: what breaks, what is over-built, better alternatives, the domain quality bar, whether this solves the right problem, whether the requirement boundary is complete, and decomposition feasibility. A FUNDAMENTAL finding blocks; revise the design and rerun the complete selected group on the revised material — **maximum 2 rework rounds (3 dispatch batches total)**. If any reviewer still raises a FUNDAMENTAL finding after round 2, stop automatically rerunning and present all findings and dissent to the user to revise scope or adjudicate. An explicit user adjudication may record an individual FUNDAMENTAL finding as a false positive or accepted trade-off with the user's reason, clearing that finding without another rerun; it must remain visible and cannot be described as unanimous clearance. MINOR findings remain visible for the user's decision. Bounded paths keep the one-line self-check; spike behavior is unchanged.

**The viability pass leaves a verifiable artifact in the spec.** Every architectural and bounded spec carries `## Viability pass`. For an architectural group, record the selected `red_team` routes, exact reviewed-material identity, round, each report path/evidence, explicit completion, each reviewer's findings and handling (including any user adjudication and reason), and the aggregate. A no-findings result counts only when each reviewer completed a report that explicitly says no findings; a heading, dispatch claim, empty output, missing report, or failed dispatch does not. Every reviewer must clear the current material (or have its remaining FUNDAMENTAL finding explicitly adjudicated by the user); any unadjudicated FUNDAMENTAL finding blocks until addressed. Bounded specs retain their one-line self-check. Before approval, verify the evidence is complete and matches the current design. A design change invalidates the whole group. A spec missing its required pass or completed report is not approvable. A bounded self-check remains sufficient for bounded work; spike behavior is unchanged.

## Model routing

Apply [layered preferences](../../references/model-routing.md#layered-preferences)
before legacy defaults. On Antigravity App or CLI follow
[Antigravity dispatch](../../references/model-routing.md#antigravity-dispatch).
Use the red_team group in a fresh independent context.

Host selection, lane semantics, availability checks, and dispatch rules live in `references/model-routing.md` — the single source.

Apply **[Shared role routing](../../references/model-routing.md#shared-role-routing)** and **[Host capabilities](../../references/model-routing.md#host-capabilities)** before every dispatch and retry; block on failure without substitution. Red-team routing is config-only: announce the resolved route before dispatch without a new prompt and create no saved role records.

For architectural red-team batches, use the `red_team` step key and the shared **Review batches** contract in `references/model-routing.md`. Keep **Review batches** in fresh independent contexts with full membership, frozen input and report identity. Never mix batches across group or route changes.

- **Codex:** resolve the active-host `codex_reviewers.red_team` group first, then a literal shared `codex:<model>` request from config `roles.reviewer`, then `codex_reviewer_model` per **Codex reviewer model** in that reference, then the session default. Ignore unprefixed Claude lanes, including `cli:codex/<model>`. Invalid or unavailable selected routes → BLOCKED before dispatch. Record every route in the viability pass.
- **Claude Code:** resolve the active-host `reviewers.red_team` group first; when absent, read `roles.reviewer` **silently** (config-only — no state-file line, no ask; unset → `session`). A literal `codex:<model>` request uses **Shared role routing**; `session`/`claude:<name>` use the resolution rule; the built-in `cli:codex/<model>` uses the thin-driver flow. A configured external reviewer uses [Custom CLI dispatch](../../references/custom-cli-adapters.md#custom-cli-dispatch) in read-only mode. Malformed or unavailable selected lanes → BLOCKED stop-and-ask, never a silent downgrade. A blocked red-team is surfaced to the user, not skipped.
- **Antigravity:** resolve the active-host `hosts.antigravity.reviewers.red_team` or `shared_reviewers.red_team` group first, then `hosts.antigravity.roles.reviewer`, then a shared `codex:<model>` or alias default under **Antigravity dispatch** (config-only, no saved role records). Require enforced read-only review; invalid or unsupported routes → BLOCKED without fallback.

## Spec output

Write the approved spec as a concise behavior contract. Capture scope, compatibility obligations, and observable acceptance. List target paths and changed interfaces or signatures where repository evidence confirms them. Mark unresolved paths or interfaces for verification in planning. Keep implementation bodies and duplicate handoff drafts out of the spec. Aim for one page for a small change and use more space when scope, acceptance, or viability evidence needs it.

Each spec defines the agreed outcome with concrete acceptance criteria. For each criterion, include an example or observable result, relevant boundaries, the evidence that can establish it, and any unresolved decision. Preserve user-approved wording and scope. Before presenting the spec, check that each agreed domain term appears verbatim in the relevant acceptance criterion alongside its observable result. Keep rejected suggestions out of requirements. For every split run, include a **Dependencies** line in the current spec itself. Name prerequisites from the roadmap or write **None** when confirmed, including for the first run.

A missing acceptance detail in a legacy spec is an open question: ask the user to complete the record; do not guess that the user approved it or weaken an existing condition. Evidence must match the criterion. If the environment cannot supply required UI evidence, report that limitation and leave the criterion unverified.

Write the validated design to:

```
docs/features/specs/YYYY-MM-DD-<feat-name>-design.md
```

(dev-flow conventions: always under `docs/features/` — never `docs/superpowers/`; the spec is never committed.)

### Prose quality (spec text)

Specs are read by humans at every checkpoint. Write them under these rules:

- Active voice preferred; a deliberate passive with an unspecified agent stays passive — never invent an agent.
- One term per concept — no synonym drift within the spec (a component is never also a module).
- Frozen modals — shall, must, will, may carry distinct force; never swap one for another.
- Sentences ≲ 20 words, one idea per sentence.
- No vague quantifiers ("several", "appropriate") — the concrete number, or the named thing.

Then self-review the spec with fresh eyes, fixing inline:

1. **Placeholder scan:** any "TBD", "TODO", incomplete sections, vague requirements?
2. **Internal consistency:** do sections contradict each other?
3. **Scope check:** focused enough for a single implementation plan, or does it need decomposition?
4. **Ambiguity check:** could any requirement be read two ways? Pick one and make it explicit.

Then ask your human partner to review the spec file. Changes requested → revise, re-run the self-review, re-present. **The spec is approved when they say so — and it carries its `## Viability pass` section — not when it's written.**

## Rationalizations

| Excuse | Reality |
|--------|---------|
| "Too simple to need a design" | Simple means a *short* design, not no design. Two sentences in chat, then approval. |
| "I'll call it bounded and skip the spec" | Reaching for a label to skip work IS the doubt — take the heavier path. |
| "The design is obvious — I'll start while they read it" | The gate is the approval, not the design's length. Present, then stop until you hear yes. |
| "I understand this kind of app, so it's bounded" | Bounded measures the repo, not your familiarity. A new project has no existing flow — it's architectural. |
| "The spike works, so I'll keep the code" | A spike's output is an answer. Keeping the code is a new request — classify it. |
| "It grew, but I'm almost done — no need to re-classify" | Hidden complexity upgrades the path mid-task. Stop and say so. |
| "They approved the spike, so the follow-up change is approved too" | Each task gets its own classification and its own approval. |

## dev-flow integration

**Standalone mode:** any repo, no state file needed — dialogue + spec output apply to the task at hand.

**In-flow mode:** invoked by `dev-flow:new-feature` step 1. In-flow rules:

- **No handoff.** This skill never advances, skips, or reorders dev-flow steps, and never invokes the plan skill or any other skill. Its terminal state is the approved spec; control returns to the orchestrator; step order is governed solely by the hard gate in `skills/new-feature/SKILL.md`.
- Specs are never committed. Artifacts stay under `docs/features/` — never `.superpowers/`.
