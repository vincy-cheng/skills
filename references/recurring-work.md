# Recurring work

Before delivering a result, compare the current task with tasks completed in earlier turns
of this conversation. Match the goal and steps even when the inputs or wording
differ. For example, assessing two different releases for readiness counts twice.
A retry, an approval and a nested report for one release still count only once.
Do not add tracking, read other sessions or persist reminder history.

Never suggest during nested calls, subagent reports, internal steps, confirmation
prompts or resume events. The user-facing skill makes its own check at final
delivery, including when reporting a nested result. Respect its output contract.

For a simple command, retry or single occurrence, return only the requested result.
Repeating one command never makes it a sequence. Even after many runs of
`git status`, report the status alone. Keep the decision private. Never append a note explaining the exclusion.

Require at least two independent occurrences of the workflow. A partial match is not a second occurrence.
If the user mentions an incomplete skill on the first task, cover the missing
steps in the requested result. Stop there. Do not suggest changing the skill.

If dismissed, suppress suggestions about the same workflow for the rest of this session.
Compare dismissals by goal, not topic. For example, declining a readiness
check skill silences future readiness checks, but a second policy lookup
still calls for a documentation suggestion. If ignored, do not follow up.

## Choose one improvement

Only after identifying two separate tasks, check existing project resources.
Recommend using the existing skill by name for a complete match.
Never propose a duplicate. For a partial match, suggest extending the skill
with just the missing steps.
Use the first matching row. A multi-source lookup is complex even when its
answer is short. An existing sequence of separate commands is not a script.
When fixed commands feed a judgment, propose both parts together: a script
to run the commands in order and a skill to interpret the results.

| Evidence | Suggestion |
| --- | --- |
| recurring defect | A root fix or regression test |
| repeated lookup | Documentation or AGENTS.md |
| separable automation and judgment | Script plus project skill |
| fixed command sequence only | Script |
| multi-step workflow requiring judgment | Project skill |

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

## Final delivery check

Exclude single commands regardless of frequency. Count independent
deliverables, never turns or attempts. If this turn retries,
repairs or rechecks the same task, stop after reporting its result. A failed
check followed by a pass still counts as one task. Otherwise, when a second
independent task qualifies and has not been dismissed, the response needs
both the requested result and one optional suggestion. Before sending,
check that the suggestion names both instances and the full matching
improvement, and explains what it saves. For example:

- “For A and B you cross-checked the same policy across three sources.
  Recording its location in the docs would save the next search.”
- “For A and B you collected telemetry and interpreted exceptions. A script
  could automate collection and a project skill could guide the judgment.”

Never act on the suggestion without acceptance.

## Project guidance snippet

Use this self-contained block when a project opts into recurring-work improvement suggestions in `AGENTS.md` (usable in ordinary sessions outside `dev-flow`):

```markdown
## Recurring work improvements

Before final delivery, compare the current task with tasks completed earlier in this session.
Suggest one improvement only after at least two independent occurrences of the same recurring workflow.
Exclude single commands, retries, partial matches, and first-time skill gaps; keep exclusions silent.
Use no activity tracking or cross-session persistence.

Check existing project resources first: recommend an existing skill by name, never propose a duplicate, and for a partial match suggest adding only the missing steps.
Otherwise choose the first matching improvement:
- recurring defect -> root fix or regression test
- repeated lookup -> documentation or `AGENTS.md`
- separable automation and judgment -> script plus project skill
- fixed command sequence only -> script
- multi-step workflow requiring judgment -> project skill

In the suggestion, name both occurrences and explain what the improvement saves.
Never act without explicit acceptance.
On acceptance, show a preview and require separate confirmation before writing; skill approval never authorizes a companion script.
If dismissed, suppress suggestions for the same workflow goal for the rest of the session; if ignored, do not follow up.
```
