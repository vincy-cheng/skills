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
