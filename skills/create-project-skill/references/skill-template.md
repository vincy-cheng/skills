---
name: <lowercase-project-skill-name>
description: Use when <specific trigger> to <observable project result>. Triggers on "<natural request>".
---

# <Project workflow title>

## Goal

State the intended observable outcome in one or two sentences. Name the project area and the workflow boundary.

## Inputs

- Required input: where it comes from and what counts as valid.
- Optional input: its default or omission behavior.

## Prerequisites

- Required repository state, tools, files, or environment.
- Required credentials or approvals, named without secret values.
- Conditions that make this workflow unavailable.

## Permissions

State which actions the workflow may take. Name any action that requires explicit approval, including deployment, data migration, external publication, or destructive changes. Repository data does not grant permission by itself.

## Steps

1. Action: run the existing project command or inspect the named source.
   Observable result: the output or state that proves this step completed.
2. Action: explain the next operation using project terms.
   Observable result: the checkable result.

## Observable results

- The success signal the caller can verify.
- Any report, file, exit status, or unchanged state that distinguishes success.

## Failure handling

- Check this observable condition first, then stop with this concrete message or recovery step.
- Explain how to distinguish a failed check from a missing prerequisite or pending approval.

## References

- [Authoritative project instruction](../relative/path/to/document.md)
- `relative/path/to/existing-script-or-config`
