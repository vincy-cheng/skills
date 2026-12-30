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
