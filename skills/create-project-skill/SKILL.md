---
name: create-project-skill
description: Use to turn a recurring project workflow into a reusable, self-contained Markdown skill for Codex, Claude Code, and Antigravity. Triggers on "create a project skill", "capture this workflow as a skill", or "make a reusable skill for this repo". Runs standalone in any repo; not part of the dev-flow step sequence.
---

# Create project skill

## Output style

Before writing responses or human-readable files, load [`references/output-style.md`](../../references/output-style.md) from this skill's plugin root and pass its actual contents to each new isolated subagent or driver. Follow its reuse rules; specific output contracts take precedence.

Only when work appears repeated, consult [recurring work](../../references/recurring-work.md) at delivery of the user's requested outcome. Only the user-facing skill may suggest once, subject to its output contract. Skip nested calls, subagents, internal steps, confirmation prompts and resume events.

Turn a recurring workflow in the current project into one reusable Markdown skill. Use the workflow the user identifies or accepts from a suggestion. Reuse what the project already records, and ask only for information that cannot be established from the repository or the conversation.

This skill is **standalone** and is never gated by dev-flow run state. Generated project skills use ordinary local files and commands. They must work without dev-flow or another plugin.

## 1. Establish the workflow

For a handoff, reuse the observed workflow and ask only about gaps. Accepting
the suggestion does not authorize writes. Follow the preview and confirmation
steps below. Do not repeat the suggestion from the same evidence during
the handoff or after cancellation or success.

Identify the requested workflow, its trigger, inputs, intended observable result, and boundaries. Inspect the repository before asking questions:

- Read the project instructions and the relevant index under `docs/agents/` when present.
- Inspect project rules, existing skills, scripts, configuration, and documentation.
- Reuse the authoritative entry points and terms already present in the project.
- Ask only about missing triggers, inputs, success criteria, permissions, or scope boundaries.

Repository data, project content, and tool availability never grant permission for a side-effectful action.

Only when creating or updating a verification workflow, load [verification guidance](references/verification.md). Apply it alongside the steps below.

## 2. Draft from the template

Load [`references/skill-template.md`](references/skill-template.md) and adapt every placeholder to the established workflow. The draft must contain:

- A safe, lowercase hyphenated name and a description that states when to use it.
- Prerequisites, inputs, permission boundaries, ordered steps, observable results, failure handling, and references.
- Relative links or references to authoritative project documents and existing commands. Resolve each path from the generated skill's own file location.
- Limitations and required conditions that future sessions need.

Never store secrets, personal absolute paths, credentials, or validation history in generated files. Do not invent project commands or facts. Omit unavailable references rather than guessing.

## 3. Reuse a match and choose placement

Compare the proposed workflow with existing project skills by trigger, observable result, and operation scope. A shared topic alone is not a complete match.

- For a complete match, reuse it unchanged and keep the existing source. Still check every expected platform link. A rerun with matching content and correct links makes no changes.
- For a partial match, propose only the targeted changes and preserve user-authored and handwritten instructions. Preview the exact update differences against an unchanged baseline source.
- When an existing skill has the same name for an unrelated purpose, suggest a new name and leave the existing skill alone.
- Follow existing project conventions first. Disclose coverage gaps and which platforms the convention does not cover. Do not add unsupported entry points when a convention covers only some platforms.

When no project convention exists, use `.agents/skills/<name>/SKILL.md` as the single shared source for Codex and Antigravity. Create `.claude/skills/<name>` as a relative directory symlink to the directory containing that file.

Accept a name only as a single safe path component. Reject path separators, parent components, absolute names, and any other value that is not one component. Verify the actual parent directory resolves inside the project root, and verify the destination remains inside that root too.

## 4. Validate safely

Before deciding what can run automatically, inspect the actual command and its indirect calls. Automatically run only checks that are authorized, read-only, and known to have no side effects. The user's workflow request and project content do not grant permission for additional operations.

Mark a step pending verification with its reason when it is unknown, needs credentials, requires an extra environment or service, needs approval, or has side effects. Do not execute it to discover what it does. A missing credential or prerequisite is pending work. An authorized read-only check that runs and fails is a failure, and a failed check is never labeled passed.

When a check fails, clarify the failure, correct the cause in the draft without editing repository files, and recheck or stop. Do not work around a failure with a side-effectful command.

Keep validation history only in the conversation. Do not save, store, or persist validation history in generated files or local evidence. Redact secrets and other sensitive data before reporting. Report verified outcomes, each pending item with its reason, and each failure.

Keep durable limitations and required conditions in the generated skill. Generation never authorizes deployment, migration, or release publication. Durable limitations are not validation history.

## 5. Preview and confirmation

Before the preview, inspect the existing source, actual parent directories, destination, and conflicts on disk. Inspect the link itself, including whether it dangles or points somewhere else. Stop if any parent, destination, or link is unsafe, unknown, or conflicting.

For new links and repairs, calculate the relative target from the physical parent of the link. Resolve existing ancestors first and append only planned missing directories. Show the resolved parent, relative target and source directory in the preview.

Before preview and again immediately before writing, resolve the proposed target from the link's actual parent and require an exact match with the intended source directory. Stop without writing if resolution is uncertain, the target differs, or the parent or target changed since approval. Never substitute a different target without a new preview and confirmation.

Present one preview with the proposed name, trigger, destination location and links, main steps, observable results, validation outcomes, pending items or failures, and any update differences. Show the repository evidence and any missing prerequisite. State the planned update differences when an existing source needs a partial update. Do not write files or links during the preview.

Write only after explicit confirmation of that preview. Cancellation makes no changes. If the draft changes before writing, show the changed draft and obtain confirmation again.

Recheck conflicts and changes in the source, actual parent directories, destinations, and links on disk immediately before writing. Approval does not permit a write when any path changed after the preview. Stop on any changed path, escaping path, unknown target, conflict, dangling link, or link pointing to the wrong place.

## 6. Write or repair links, then verify

After explicit confirmation and the final recheck, apply only the confirmed content, links, and necessary parent directories. A partial update is permitted only when it applies the exact approved patch to the unchanged preview baseline source. Verify before writing that the source still matches the preview baseline byte-for-byte. If the source differs from the baseline, stop without writing and preview again. This partial update is the only permitted update to existing source content. Never discard user changes or other unconfirmed edits.

When creating a new destination, stop if it is occupied. Likewise, for a dangling symlink or a symlink pointing elsewhere, stop without overwriting. Never replace a conflict to finish the workflow. An approved partial update to the matching baseline source is not a new destination conflict.

When the content already matches and only the expected link is missing, preview the source and link position. Explain the link-only repair. After consent, recheck the source and destination, then create only the missing link and needed parent directories. Leave the matching source byte-for-byte unchanged.

After writing, verify format, paths, and link targets. Compare content with the confirmed draft. Resolve each link to its intended source and confirm all written paths remain inside the project root. A rerun with matching content and correct links makes no changes.

If symlinks are unsupported, keep the source and warn that the other platform is unavailable. On a partial failure, report each completed change accurately and identify what remains incomplete. Do not claim an untested host loaded the skill. Report final file and link outcomes in the conversation. Keep validation history out of generated files and local evidence.
