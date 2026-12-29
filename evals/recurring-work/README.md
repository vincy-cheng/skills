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
