# Recurring work

First check who is delivering the result. Never suggest during nested calls,
subagent reports, internal steps, confirmation prompts or resume events,
even if the underlying work is complete. Only the skill delivering the
requested outcome directly to the user may proceed. When silent, omit even
a note explaining why no suggestion applies.

Use only evidence already available in this conversation. Do not add tracking,
read other sessions or persist reminder history. Require at least two independent occurrences
of the same complex workflow worth repeating. Exclude retries and simple commands.
Compare the goal and steps, even when the wording changes. If you cannot identify
two separate instances, stay silent.

Check existing project resources first. Recommend using the existing skill
by name when it covers the workflow. Never propose a duplicate. Suggest extending a partial match only for the missing steps.
Choose the simplest improvement that addresses the recurring cost.

| Evidence | Suggestion |
| --- | --- |
| recurring defect | A root fix or regression test |
| fixed command sequence | Script |
| repeated lookup | Documentation or AGENTS.md |
| multi-step workflow requiring judgment | Project skill |
| separable automation and judgment | Script plus project skill |

Give at most one optional suggestion. Identify both instances and explain what
the improvement would save. Do not act on it or interrupt the task.
If dismissed, suppress suggestions about the same workflow for the rest of this session.
Other workflows remain eligible. If ignored, continue without following up.
