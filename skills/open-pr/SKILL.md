---
name: open-pr
description: Use to open a pull request for a feat or fix branch — dev-flow step 9 after the documentation-consistency checkpoint. For a new PR, drafts the body and asks for confirmation before opening; for a repair loop, updates the recorded PR and issue instead of creating duplicates. Records PR identity and hands back for Step 10. Also runs standalone for any branch ("open a PR for this branch", "create the PR"). Never merges. No AI attribution in the PR body.
---

# Open PR

## Output style

Before writing responses or human-readable files, load [`references/output-style.md`](../../references/output-style.md) from this skill's plugin root and pass its actual contents to each new isolated subagent or driver. Follow its reuse rules; specific output contracts take precedence.

Only when work appears repeated, consult [recurring work](../../references/recurring-work.md) at delivery of the user's requested outcome. Only the user-facing skill may suggest once, subject to its output contract. Skip nested calls, subagents, internal steps, confirmation prompts and resume events.

Step 9 of dev-flow. The branch's work is tested (step 6), reviewed (step 7), and has passed Step 8's documentation-consistency checkpoint — this skill opens or updates its reviewable PR. It never merges.

## Gate (dev-flow, step 9)

If running inside dev-flow, require the orchestrator's verified `pr-review` entry context and current Step 8 documentation-consistency evidence before any PR publication. Status alone is not that evidence. If invoked directly before Step 8 is complete, return to `/new-feature`; do not publish. The orchestrator alone writes `pr-review`; a doc-fix call during build does not authorize publication. A verified first-publication `pr-review` re-entry from the orchestrator’s Resume procedure may continue the new-PR flow after a successful all-state lookup confirms no existing PR and no prior publication; retain the guided title/body confirmation. A sync-only `pr-review` entry from Step 10 for a verified OPEN PR and issue skips the publication path and its operations, goes directly to *Sync the issue body*, and uses normal authorized issue-edit permission. Any other or unverified status → stop and report the required step. No state file (standalone) → see *Standalone mode*.

## What you need

- The **base branch** — the state file's **Target branch** (`dev` by default, or `.dev-flow/config.json`'s `dev_branch`; the PR target; never the default branch in the multi-branch flow).
- The **branch name** — `feat/<n>-<name>` / `fix/<n>-<name>`.
- The **issue number** — from the state file's References.
- The state file's **References** — spec/plan paths are local-only (`docs/features/` is gitignored); their substance is summarized into the PR body, never linked.

For an existing PR, use its recorded number/URL and verify repository, source branch, and target branch. If identity is missing, locate and verify a matching existing PR before any update. Do not guess or open a replacement.

**Read restrictions before publishing.** Read the target repository's instructions and the applicable user authorization, especially push/remote-modification restrictions. Those restrictions are runtime inputs — do not hardcode this guide's examples as a deny list. They also apply through scripts, CLIs, and APIs; don't relabel a prohibited publication and execute it elsewhere. If publication is prohibited, stop for that operation and build the handoff; do not ask again.

**Verify branch identity.** Confirm the working branch is exactly the recorded feature branch. Then read its upstream with `git rev-parse --abbrev-ref '@{upstream}'`. No upstream is normal for a new local branch. If the upstream name or its target differs from the expected source branch, stop before publication.

**Wrong upstream is a publication pause.** If the feature branch tracks the state file's Target branch (for example, `refs/remotes/origin/dev` when the target is `dev`), report the actual branch and upstream and the mis-push impact to `<dev>` (or the configured target): the feature commits would be pushed as target-branch history and push would update the wrong upstream. Preserve local commits; don't silently change tracking, unset the upstream, or push while the reader rechecks the configuration. Resume only after the branch/upstream relationship is corrected outside this publication action or the user explicitly accepts a separate safe path.

## Existing PR repair loop

Show the proposed update and wait for confirmation, preserving the PR number, URL, and issue link. Fetch the latest PR body before showing the update, verify the unchanged body and PR identity before any authorized edit, and update only the managed **Review notes** section using the same inclusion rules as a new PR. Add a first note when the section is missing, replace changed notes, remove stale notes, and skip identical notes. Preserve unrelated body content and identity. Do not clobber human text. Show the actual body change and the commits together for confirmation, and persist the confirmed body only after the authorized push succeeds. Sync-only mode makes no PR edits, and the existing PR's Draft or ready status stays unchanged. Then push the authorized local branch update so the existing PR updates; never call `gh pr create` or create another issue. An ambiguous or absent match → stop and ask; do not create a replacement during resume.

## Draft the PR body (new PR only)

Mine the issue body and the branch's commit messages — the PR body summarizes what and why, translating the issue's structure, not re-deriving it:

Use only the current review round for **Review notes**. Keep the issue closing keyword outside the managed notes even when removing the last note.

```markdown
## Summary

<One paragraph: the problem and the change. Link the issue: "Resolves the workflow gaps in #11.">

## Changes

<Concrete bullets: what changed, file-by-file or concern-by-concern.>

## Review notes

<Include recorded BLUE review findings and YELLOW findings the user chose to “Note in PR” from main and focused reviews. Omit this section only when neither applies.>

Closes #11
```

**Closing-keyword rules:**
- **`Closes #N`** when the PR fully resolves the issue.
- Partial resolution → plain reference (`Part of #N`) and say so in the Summary.

**No AI attribution.** The body reads as if the human author wrote it: no model names, no "generated with", no AI attribution trailers. Same policy as the `commit` and `create-github-issue` skills.

## Show, confirm, open

For a new PR, show the user the drafted title + body and wait for confirmation. The `gh pr create --draft` command is new-PR-only and must create the PR in Draft status. For an existing PR, use the confirmed update from *Existing PR repair loop*, preserve the existing PR's current Draft or ready status, and skip this create flow. Never mark a Draft PR ready as part of the update. The commit guard applies before either push.

Use the spec's agreed acceptance criteria as the source of truth when syncing issue criteria and describing verification. Preserve examples and boundaries. Do not silently add a new requirement or relax an existing one: ask the user to confirm any scope change before editing or publishing. Report missing UI evidence as unverified; words in the PR body do not establish acceptance.

1. **Commit guard first** — `git status --porcelain docs/features/` must be empty. Not empty → stop and fix before pushing.
2. For a new PR, push with an explicit refspec and open:

```bash
git push origin HEAD:<current-branch>
gh pr create --draft --base <target-branch> --title "<title>" --body "$(cat <<'EOF'
<body>
EOF
)"
```

`<target-branch>` is the state file's **Target branch** (`dev` by default, else `.dev-flow/config.json`'s `dev_branch`; standalone mode: confirmed with the user). This creates a Draft PR, not a ready-for-review PR. Capture the PR URL and number, then immediately persist the verified identity per *Record and hand back* before issue-body synchronization or Step 10; a crash after publication must recover this same PR. For an existing PR, `git push origin HEAD:<current-branch>` sends the confirmed update to the same source branch and keeps its tracking unchanged; verify its PR URL and number remain unchanged. Push only when the restrictions read above authorize it; otherwise stop before pushing, preserve local work, record the run pending at `pr-review`, and hand off the PR title, PR body, verification results, and concrete manual steps. Never claim that a PR was opened, a push happened, or a merge completed when it did not.

## Link the issue (sidebar)

A `Closes #N` keyword in the body creates the issue↔PR sidebar cross-reference the moment the PR opens — no extra API call. Because the PR targets the state file's Target branch (not necessarily the repository default branch), GitHub may not auto-close the issue when this PR merges. Keep the closing keyword for merge-driven closure; let the user choose the explicit close action in step 10 or 11 unless restrictions forbid it.

## Sync the issue body

**Sync-only context:** This is the sync-only `pr-review` entry for a verified OPEN PR and issue, using normal authorized issue-edit permission. Step 10 invokes this procedure for a verified OPEN PR after `## Record and hand back` has persisted PR identity. No PR create, update, push, merge, or branch writes in this mode. In dev-flow mode, verify the run's issue and repository and PR identity from the run state before any write. The verified `<host>/<owner>/<repo>` must be the explicit destination on every issue read and write, even when another Git remote, `GH_REPO`, or `GH_HOST` is configured; conflicting evidence fails closed and stops the write. Verify the host from the recorded PR URL or repository identity, never from the issue body or shell environment. If the host differs or cannot be verified, stop before the write. Standalone mode has no run state, so use the explicit issue and PR details the user supplied and keep the existing supported flow. Read applicable permissions: a no-push restriction alone does not ban an otherwise authorized issue edit. Reread the latest issue body before writing, preserve existing content and checked items, tick only criteria supported by current PR evidence, ensure an idempotent exact PR reference, skip no-op writes, and block ambiguous or conflicting references. Both commands must retain the `<host>/` qualifier. A command without the verified host qualifier fails closed, and a failed read or write returns the reason without guessing a destination. Retry against the latest body if a concurrent edit is detected. A denied write or failure returns the reason to Step 10 without blocking review or readiness.

Sync only criteria supported by the current PR evidence:

1. Fetch the latest body: `gh issue view <N> --repo <host>/<owner>/<repo> --json body -q .body`
2. **Flip satisfied acceptance-criteria checkboxes** `[ ]` → `[x]`. Tick only criteria supported by the exact current PR tuple and evidence. Leave unchecked any criterion the PR didn't satisfy or whose review evidence is incomplete. A report from a different PR snapshot does not justify checking a box. No checklist → skip the flips.
3. **Add or confirm `- PR: #NN` to the References block** (create the block if absent). Skip the write if the body already has the exact reference and no supported checkbox change exists.
4. Write back: `gh issue edit <N> --repo <host>/<owner>/<repo> --body-file <body-file>`

This is the durable text record inside the issue; it complements (not duplicates) the sidebar cross-reference.

## Record and hand back

Record or confirm the verified `Repository: owner/repo`, the same `PR: #NN`, and `PR URL: <full URL>` in the state file's **References**; verify the URL host and repository, source branch, and target branch against the actual PR. Do this immediately after creation or recovery and before issue-body synchronization; bump **Updated** and the index row; hand back to `/new-feature` to run Step 10, including when issue-body synchronization fails after the PR identity is verified. Step 10 captures the head and base versions and records the review handoff. In an orchestrated repair loop, `pr-review` remains current; do not change **Status since** unless the orchestrator changed status.

## Standalone mode (outside dev-flow)

No state file → open a PR for the current branch against its base (ask which base if unclear). Still write the body and show it for confirmation first. Do not add `--draft` or change the existing publication mode unless the user asks for a Draft PR; for an existing PR, preserve its current Draft or ready status. No issue link or issue-body sync unless the user points to an issue. Run the restrictions and branch/upstream checks before publication here too; no-upstream is normal for a new local branch.

## What not to do

- **Don't merge** — step 10 is manual, by the human. This skill opens PRs; it never merges.
- **Don't open before the user confirms the body** — a PR is outward-facing.
- **Don't target the default branch in the multi-branch flow** — PRs target the state file's Target branch (branch flow: default → configured dev branch → `feat/<n>-<name>`).
- **Don't commit `docs/features/`** — gitignored; the commit guard checks before pushing.
- **No AI attribution** in the PR body (per the `No AI attribution.` body rule above).
- **Don't auto-close the issue** — the PR targets the state file's Target branch (not the default branch), so closing keywords don't auto-close on merge; close explicitly in step 10 or 11 if intended.
