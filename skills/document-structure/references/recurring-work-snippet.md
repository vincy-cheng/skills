# Project guidance snippet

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
