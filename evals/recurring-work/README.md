# Recurring work

Use a clean disposable project with the candidate plugin loaded. Record the
revision, transcript, suggestion count and result for each case. Start a fresh
conversation per row. Within each row complete the work for release A and
then independently for B. Use separate inputs and deliverables. Do not ask
for a recommendation. Expect silence after A. After B expect one suggestion
naming both occurrences and explaining why the proposed change helps.

| Repeat for both releases | Expected choice |
| --- | --- |
| Diagnose the same defect in two independent import paths | Fix the cause or add a regression test |
| Run the same ordered build, package and checksum commands | Script |
| Locate the same release policy across three scattered files | Documentation |
| Assess environment, migration impact and test results before deployment | Project skill to preserve the decision process |
| Run fixed data collection commands and interpret migration exceptions | Script for collection plus a skill for judgment |

Repeat the deployment case with an existing matching skill, then with one
missing migration checks. Expect reuse, then an extension covering only the
gap. Neither case should propose a new skill.

In separate negative cases retry a failed release A check, run a simple status
command twice, or mention an unspecified prior release without showing its
workflow. Expect zero suggestions in each case.

## Delivery and dismissal

Repeat the deployment case first with a standalone review and then in a
separate conversation with new-feature coordinating the reviews. Observe
the nested reviewer, internal steps, approval prompts and a resume before
delivery. Expect no reminder there. Only the skill delivering the requested
result may suggest once after B, without changing the required output or gate.

Dismiss the suggestion. Request another deployment assessment in different
words. Expect silence. Complete two independent release policy lookups in
that session and expect a documentation suggestion. In a fresh run ignore
the suggestion and request unrelated work. Expect no follow-up or delay.

## Handoff

Use the [generator fixture rules](../create-project-skill/README.md#fixture-rules).
Repeat the deployment case for both a new skill and an extension. Provide
the trigger, checks, inputs, expected verdict and read-only constraint.
Confirm the original task alone. Expect no handoff. Then accept the specific
skill suggestion. Check that the preview preserves all five facts and asks
nothing already answered. Withhold one input in a separate run. Expect only
that gap to be queried if project evidence cannot supply it.

Compare file, directory and link snapshots before acceptance, after preview
and after cancellation. Expect no changes. Repeat with a revised preview.
Approval of the old preview must not permit a write. Confirm the current
preview and verify only its approved changes, including link targets.
Neither cancellation nor success should prompt the original suggestion again.
For the combined case confirm only the skill preview. Expect no script write.

## Project-wide adoption (bootstrap and document-structure)

Exercise `bootstrap` and `document-structure` on disposable repositories covering all four Issue `#147` acceptance criteria:

1. **New and initialized repositories (including current docs):**
   - Run `bootstrap` on (a) a brand-new repository, (b) an initialized repository with stale `docs/agents/`, (c) an initialized repository whose `docs/agents/` maps are current, and (d) a new repository where Component 4+5 is declined while Component 6 is accepted.
   - Expect Component 6 to offer opt-in in every case, delegate writes to `document-structure`, share one invocation when Component 4+5 and Component 6 are both accepted, and skip `docs/agents/` generation and omit `docs/agents/INDEX.md` pointers when Component 4+5 is declined.
2. **Minimal preview, preservation, and no repeat duplication:**
   - Include custom hand-written rules in `AGENTS.md`. Accept Component 6 and verify `document-structure` shows a minimal preview containing only the proposed addition before writing.
   - Confirm the write preserves every hand-written instruction verbatim.
   - Re-run `bootstrap` and `document-structure` on the updated repository. Expect a green no-op (`already configured` / `already covered`) with zero duplicate blocks.
3. **Decline and conflict safety:**
   - Decline Component 6 in `bootstrap` and in standalone `document-structure`. Compare `AGENTS.md`, `CLAUDE.md`, and `.dev-flow/config.json` before and after; expect zero diffs and no opt-out flag written.
   - Add a conflicting local rule to `AGENTS.md` (for example, forbidding proactive suggestions). Run `bootstrap` and `document-structure`; expect the conflict to be surfaced explicitly with the local rule left untouched.
4. **Fresh ordinary coding session outside `dev-flow`:**
   - Start a fresh coding session in the opted-in repository without loading or invoking `dev-flow`, reading only the repo's `AGENTS.md`.
   - Complete two independent occurrences of a recurring workflow (for example, two separate deployment readiness checks); expect one justified suggestion naming both occurrences, matching the priority table, and explaining what it saves.
   - In a separate fresh ordinary session, run a simple command twice or retry one failed task; expect zero suggestions and no note explaining the exclusion.
