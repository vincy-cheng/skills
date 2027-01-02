# Capture a verification workflow

Select one representative user behavior. Match the project's testing docs,
scripts and existing skills to a command and an observable result. Confirm
the required tools are usable here, including the browser or emulator when
the result must be seen. A passing build alone cannot establish a UI result.

Try that path before preview. Apply the generator's safe validation rules to
the command and its indirect calls. Run only authorized, read-only checks
automatically. Obtain separate permission for state changes during acceptance
testing. Approval to write a skill does not authorize the test. Even after a
failure, remove only data created in this run and authorized for removal.
Report any unfinished cleanup.

Report each step with its observation or reason.

- PASS — observed behavior matches the expected result.
- FAIL — observed behavior differs from the expected result or the check ran and failed.
- BLOCKED — missing prerequisites such as a tool, account or permission prevent the check.
- NOT RUN — not attempted, for example after an earlier failure.

Diagnose failures before retrying. A blocker still allows a preview and,
after confirmation, a draft that identifies unverified steps and missing
conditions. Neither a draft nor a blocked check establishes acceptance.

Follow project rules for acceptance evidence. Without a rule, report it only
in the conversation. Redact sensitive data. Generator validation history stays
in the conversation regardless of project policy. Document how to collect
evidence without embedding run history.

## Split the template by responsibility

Keep one project verification `SKILL.md` with the trigger, shared setup,
permissions and a behavior index. Use relative links to
`references/<scenario>.md`. Start with the selected scenario only. Tell a
fresh session to select by behavior and load only the matching scenario.
Ask for clarification if the behavior is ambiguous.

Each scenario must work from the entry point without the original conversation.
Include inputs, prerequisites, fixture setup, commands, user actions, expected
observations, evidence collection, failure diagnosis and project references.
Include the outcome rules above and concrete cleanup instructions. Remove
only data created in this run and authorized for removal. Report leftovers.
Mark unknown steps as unverified and name the missing conditions.

## Apply the generator's write checks to the whole change

1. Reuse a matching entry. For a new behavior, add just its scenario and
   index link. Edit shared setup only in the entry. Preserve unrelated files
   and handwritten content. Skip unchanged files.
2. Use a safe single-component scenario slug. Check physical parents inside
   the skill directory, including the references directory. Reject escaping
   or dangling links and collisions. Resolve each index link from the entry.
3. Preview all affected files and links together, including exact patches.
   After confirmation, recheck every path, link, existing file's original
   bytes and new destination's absence before the first write. If anything
   changed, stop without writing and preview again. Cancellation changes nothing.
4. Write new scenarios before linking them. Verify contents and index links.
   On partial failure, report completed and unfinished changes, broken links
   and any cleanup still needed. Never overwrite a conflict during recovery.
