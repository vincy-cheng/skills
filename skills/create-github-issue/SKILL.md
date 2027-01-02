---
name: create-github-issue
description: Use whenever the user wants to create, open, file, or draft a GitHub issue — "create an issue for X", "file a bug", "open an issue", "track this", "log this", or describes a feature/bug to track. Also when turning a conversation, bug report, or feature idea into a tracked issue. This is step 4 of the dev-flow workflow (brainstorm → spec → plan → **create issue** → execute → PR → merge), so it also triggers at the end of planning once a plan doc exists. Triggers on any mention of creating/filing/opening an issue, even without the word "issue". Works in any repo with the `gh` CLI.
---

# Create a GitHub issue

## Output style

Before writing responses or human-readable files, load [`references/output-style.md`](../../references/output-style.md) from this skill's plugin root and pass its actual contents to each new isolated subagent or driver. Follow its reuse rules; specific output contracts take precedence.

Only when work appears repeated, consult [recurring work](../../references/recurring-work.md) at delivery of the user's requested outcome. Only the user-facing skill may suggest once, subject to its output contract. Skip nested calls, subagents, internal steps, confirmation prompts and resume events.

**Step 4 of dev-flow.** Turns the spec + plan into a tracked GitHub issue, published with `gh`. Steps 1–3 may have produced `docs/features/specs/` and `docs/features/plans/`; this skill translates that material into a self-contained issue. Branch for step 5 is `feat/<n>-<name>` (or `fix/<n>-<name>`) off the state file's Target branch (see *Branches*).

## Gate check

If running inside dev-flow (state file at `docs/features/.feature-states/<feat-name>.state.md` exists), require **Goal status `planning`**. If not `planning`, stop — a step was skipped — and tell the user which step to run. Before advancing status or drafting, check the referenced plan's `## Plan review pass` against **Per-step reviewer groups** and **Review batches** in `references/model-routing.md`. Independent evidence passes only when the complete current batch records every selected route, matching material identity, report evidence, explicit completion, and both coverage/order and adversarial outcomes for every member, plus the aggregate. A heading, claimed dispatch, stale pass, missing report, lone member pass, or either missing dimension fails the gate. Accept a self-check only when the current plan and recorded classification prove small eligibility; preserve an explicit legacy-plan choice as a distinct exception, never independent clearance. A failed gate must rewind to `spec`: update Goal status, the index row and Updated timestamp, and `Status since:` together; this skill owns the rewind for both direct and orchestrated calls. Do not create an issue. A plan that predates this gate and has no pass is the legacy exception: ask whether to run the pass now or proceed as-is, and record the user's choice in the run. After the read-gate succeeds, this skill owns step 4's transition to `issue`: update Goal status, the state file's Updated timestamp, the index row and its Updated timestamp, and `Status since:` together before drafting. The orchestrator defers that transition to this skill so a failed pass remains resumable.

No state file (invoked standalone) → skip the workflow status gate. If a plan document is supplied or found for the issue, apply the same pass check and legacy-plan exception. A plain standalone bug issue with no plan has no plan-pass requirement.

The independent plan-review route key is `plan_review`; the shared batch evidence contract lives in `references/model-routing.md`.

## Why a fixed structure

A reader (human or agent) should understand the *what*, *boundaries*, *done-state*, and *where-to-look-next* from the issue body alone. The four required sections — Summary, Scope, Expected behavior, References — guarantee that; the suggested sections tighten it.

## Workflow

1. **Pull context from steps 1–3.** Mine `docs/features/specs/` for Summary/Scope/Expected behavior, and `docs/features/plans/` for the Tasks section, including known documentation files and their verification. Translate, don't re-derive — that's the point of doing steps 1–3 first. Do not defer approved documentation work to post-review cleanup. If the docs don't exist (e.g. a small bug filed straight from a conversation), gather intent and ask — briefly, in one turn — if anything material is missing (component, wrong vs. expected, relevant files). Don't pad with guesses. Mine the substance **into the issue body** — it must be self-contained since `docs/features/` is gitignored and invisible on GitHub. Never link those docs as references.
2. **Draft the body** with the template below. Fill every required section; add suggested sections when they add signal.
3. **Show the draft** (title + body) and ask for confirmation. The user picks labels here.
4. **Publish** with `gh issue create` (heredoc). Capture the URL and issue number.
5. **Offer a branch** (see Branches) if the repo's workflow calls for one. Only if the user accepts.

Before presenting the draft, compare its acceptance criteria with the plan. Verify that each approved domain term appears verbatim alongside its observable result. Copy each user-confirmed unverified acceptance preflight path and its blocker into `## Acceptance criteria`. Exclude rejected proposals from requirements. For a split feature, include the current outcome, verification method, expected result and dependencies from the plan. Put the check in Acceptance criteria. List prerequisites under Dependencies, using work names for issues without numbers. Write “None” for a confirmed empty list. Clarify missing information before drafting.

**One-issue-ahead.** When operating inside a dev-flow run whose state-file References carry an Overview path, open an issue only for the **imminent** run — later runs stay in the overview spec (pre-opened issues go stale when direction shifts mid-way). Standalone use (no state file, no Overview) is unaffected — never refuse a plain issue request.

## The template

```markdown
## Summary
One paragraph, plain language: the problem or opportunity. A reader who knows nothing of the conversation understands the *why*.

## Scope
The specific changes / surface area. Be concrete: components, files, modules, endpoints, behaviors. Bullet list is fine. Bounds the work — anything not listed belongs in Out of scope or a separate issue.

## Expected behavior
The observable end state once done — what the user sees or the system does. For a bug, the *correct* behavior contrasting the broken one. Behavioral, not implementation.

## References
Prior context: related issues (`#NN`), relevant commits, external links. **Do NOT link `docs/features/specs/` or `docs/features/plans/`** — that folder is gitignored and exists only on the author's machine; a GitHub reader finds nothing. An overview spec lives there too — same dead-link rule. The spec's substance belongs in the body, not behind a dead local path; when the run is part of a roadmap, describe its position in prose instead ("run N of M in the local overview spec"). If none yet, write `_(none yet — add links as they're created)_`. **Exception — idea folders link fine:** if the state file's References record an idea folder (`ideas/[<project>/]<slug>/`, committed and visible on GitHub in the same repo), link it — it's the durable research/cost record behind the issue.
```

### Suggested sections (use when they add signal)

Add as top-level `##` sections, in this order:

- **## Out of scope** — after Scope. Explicit non-goals. The best defense against scope creep: a future reader can't tell what you *meant* to exclude. Name adjacent things someone might tack on, and say they go in a separate issue.
- **## Dependencies** — after Out of scope (required for split features). List prerequisites from the plan using issue numbers or work names, or write `None` when confirmed empty.
- **## Acceptance criteria** — after Expected behavior (required whenever a spec or plan exists). A `- [ ]` checklist of concrete, checkable outcomes, including any user-confirmed unverified acceptance preflight path and its blocker. Expected behavior is the narrative; this is the *tests*. If you can't write a checkable item for part of it, that part is under-specified — tighten it.
- **## Tasks** — after References. A `- [ ]` implementation breakdown. Only if the decomposition is real — a wishful list is worse than none.

When in doubt, prefer a tight issue over a complete-looking one. Short and honest triages better than long and padded.

**No AI attribution.** The issue title and body read as if the human author wrote them: no model names, no "generated with", no AI attribution trailers. Same policy as the `commit` skill.

## Labels

Let the user pick — don't assume. After showing the draft, fetch the repo's current labels (hardcoding goes stale):

```bash
gh label list --json name,description --jq '.[] | "\(.name)\t\(.description)"'
```

Offer the relevant ones. If the user declines, create with no labels — triage later.

## Publishing

```bash
gh issue create --title "<title>" --body "$(cat <<'EOF'
<full body markdown here>
EOF
)" --label "<label1>" --label "<label2>"
```

- Title: imperative, concise, no trailing period. Match the repo's house style (Conventional-Commits-style if recent issues use it, e.g. `feat(history): ...`); infer from recent issues.
- Omit `--label` if none chosen.
- Capture the issue number — the branch step needs it.

## Branches

Step 9's PR is on the default branch → the state file's **Target branch** → `feat/<n>-<name>` (or `fix/<n>-<name>`). So step 5's branch comes off the state file's **Target branch** (`dev` by default, or `.dev-flow/config.json`'s `dev_branch` — see the new-feature skill's step 1), not the default branch. Use `fix/` when the state file's **Kind** is `fix`, else `feat/`.

If that target branch doesn't exist, read the applicable runtime user and AGENTS restrictions before making the missing-target offer. If target creation or publishing the new target is prohibited, don't offer that choice, re-ask for the same authorization, or bypass; preserve safe local work and hand off the blocked action instead. If such actions are authorized, ask before doing anything: create it off the default branch (`git checkout -b <dev-branch> && git push -u origin <dev-branch>`) and branch off it, or branch off the default branch directly. Update the state file's **Base branch** to match. After publishing, offer:

> "Issue #NN created. Want me to create a `feat/NN-<name>` (or `fix/NN-<name>`) branch off `<dev-branch>` and switch to it?"

If accepted:
```bash
git checkout <dev-branch> && git pull --ff-only origin <dev-branch> && git switch --no-track -c feat/NN-<name>
# or, for a fix:
git checkout <dev-branch> && git pull --ff-only origin <dev-branch> && git switch --no-track -c fix/NN-<name>
```

`<dev-branch>` is the state file's **Target branch** (`dev` by default, else `.dev-flow/config.json`'s `dev_branch`). `pull --ff-only` keeps it current. If rejected (the local branch diverged), surface it — don't force. Don't commit anything; the branch is just scaffolding for step 5.

Immediately afterward, verify the branch and absence of upstream for a newly created `--no-track` branch:
```bash
branch="$(git branch --show-current)"
upstream="$(LC_ALL=C git rev-parse --abbrev-ref '@{upstream}' 2>&1)"
upstream_status=$?
```
The branch must match the expected feature name. For this new branch, no upstream is the expected result. Any successful `rev-parse` is already an inherited upstream, so stop. On a failed command, only output containing `fatal: no upstream configured for branch` is expected absence; report any other failure as `upstream check failed: <output>` and stop. In the wrong-branch, inherited-upstream, or unexpected-command-error cases, stop and report the actual values; don't push or silently rewrite tracking.

## State file (dev-flow only)

If a state file exists, the Gate check owns the `planning` → `issue` status transition and its `Status since:` timestamp before drafting. After the user confirms and the issue is published:
- Record `Issue: #NN` in References (replace `_(pending)_`).
- If the user accepts the branch and creation is verified, record the actual source branch as **Close-out base branch**. Preserve that value for Step 11. Set **Base branch** to `feat/NN-<name>` or `fix/NN-<name>`; **Target branch** stays the state file's Target branch (the configured dev branch, `dev` by default).
- Bump **Updated** in the state file and update the matching index row's Issue, Branch, and Updated fields. Keep its status as `issue`; do not rewrite `Status since:`.

You don't create the state file (step 1 does). Touch it only if it exists, and only the fields above.

## What not to do

- Don't publish before the user confirms — a published issue is outward-facing.
- Don't invent references; if no spec/plan exists, say so rather than linking a dead path.
- Don't add suggested sections reflexively — a section that says "N/A" is noise that trains readers to skip sections.
- Don't hardcode the label list — fetch it. Repos drift.
- Don't mention or attribute any AI model, assistant, or tool in the issue title or body — it reads as if the human author wrote it (same policy as commit).
