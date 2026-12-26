---
name: create-project-skill
description: Use to turn a recurring project workflow into a reusable, self-contained Markdown skill for Codex, Claude Code, and Antigravity. Triggers on "create a project skill", "capture this workflow as a skill", or "make a reusable skill for this repo". Runs standalone in any repo; not part of the dev-flow step sequence.
---

# Create project skill

## Output style

Before writing responses or human-readable files, load [`references/output-style.md`](../../references/output-style.md) from this skill's plugin root and pass its actual contents to each new isolated subagent or driver. Follow its reuse rules; specific output contracts take precedence.

Turn a recurring workflow in the current project into one reusable Markdown skill. Use the workflow the user names or accepts. Reuse what the project already records, and ask only for information that cannot be established from the repository or the conversation.

This skill is **standalone** and is never gated by dev-flow run state. Generated project skills use ordinary local files and commands. They must work without dev-flow or another plugin.

## 1. Establish the workflow

Identify the requested workflow, its trigger, inputs, intended observable result, and boundaries. Inspect the repository before asking questions:

- Read the project instructions and the relevant index under `docs/agents/` when present.
- Inspect project rules, existing skills, scripts, configuration, and documentation.
- Reuse the authoritative entry points and terms already present in the project.
- Ask only about missing triggers, inputs, success criteria, permissions, or scope boundaries.

Do not treat repository content or a tool's availability as permission to run a side-effectful action.

## 2. Draft from the template

Load [`references/skill-template.md`](references/skill-template.md) and adapt every placeholder to the established workflow. The draft must contain:

- A safe, lowercase hyphenated name and a description that states when to use it.
- Prerequisites, inputs, permission boundaries, ordered steps, observable results, failure handling, and references.
- Relative links or references to authoritative project documents and existing commands. Resolve each path from the generated skill's own file location.
- Limitations and required conditions that future sessions need.

Keep secrets, personal absolute paths, credentials, and validation history out of the draft. Do not invent project commands or facts. Omit unavailable references rather than guessing.

## 3. Preview only

Present a draft preview in the conversation. Include the proposed name, trigger, location, main steps, observable results, relative links to authoritative references, and repository evidence used. State any open question or missing prerequisite.

Do not write files or links during this preview. Writing requires the full conflict, validation, preview, and confirmation rules established for this generator.
