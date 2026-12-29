# Recurring work

For a simple command, retry or single occurrence, return only the requested result.
Stop there. Keep the decision private. For example, after two successful
status checks, say only "The status check succeeded." Never append a note.

First check who is delivering the result. Never suggest during nested calls,
subagent reports, internal steps, confirmation prompts or resume events,
even if the underlying work is complete. Only the skill delivering the
requested outcome directly to the user may proceed.

Use only evidence already available in this conversation. Do not add tracking,
read other sessions or persist reminder history. Require at least two independent occurrences
of the same complex workflow worth repeating.
Compare the goal and steps, even when the wording changes. If you cannot identify
two separate instances, stay silent.

Check existing project resources first. Recommend using the existing skill
by name when it covers the workflow. Never propose a duplicate. Suggest extending a partial match only for the missing steps.
Use the first matching row. Finding the same fact across multiple documents
is still a lookup. If fixed commands precede a judgment call, script the
commands and reserve the skill for interpreting their output.

| Evidence | Suggestion |
| --- | --- |
| recurring defect | A root fix or regression test |
| fixed command sequence | Script |
| repeated lookup | Documentation or AGENTS.md |
| separable automation and judgment | Script plus project skill |
| multi-step workflow requiring judgment | Project skill |

Give at most one optional suggestion. Identify both instances and explain what
the improvement would save. Do not act on it or interrupt the task.
If dismissed, suppress suggestions about the same workflow for the rest of this session.
Other workflows remain eligible. If ignored, continue without following up.

## Accepted suggestions

Confirmation of the original task is not acceptance of a suggestion.
On explicit acceptance of a new skill or extension, pass the observed
trigger, steps, inputs, expected result and constraints to
[create-project-skill](../skills/create-project-skill/SKILL.md).
Ask only for missing details. Acceptance permits a preview only.
Require separate confirmation of the current preview before writing.
Skill approval never authorizes a companion script. If asked whether that
approval permits writing it, answer no. Do not draft or write the script on
that basis. Handle a separate script request through its normal workflow
and permissions, as for any other change. Never suggest again from the same evidence
during or after the handoff.
