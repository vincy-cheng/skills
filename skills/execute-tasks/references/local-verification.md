# Local implementer verification

For a confirmed local implementer such as Ollama through a configured custom adapter, add the instructions below to the existing task brief before dispatch. Reuse the approved task contract and confirmed repository commands. If the selected route cannot run required checks within its execution boundary, mark them `NOT RUN`, report the blocker through the existing role contract, and keep the task unchecked.

> Follow the task's TDD steps and run its required local checks, including lint, typecheck, and tests where the project requires them. If a check fails after implementation, fix the cause within the approved task scope and rerun the exact failed command. Allow at most two fix-and-rerun rounds total in this task attempt. The expected TDD RED result is not a repair round. Once the failed check passes, rerun all required task checks. Stop on a remaining failure after the second round or on a route, permission, tool, or scope blocker.
>
> In the existing report, record changed paths, repair rounds used, each command's `PASS/FAIL/NOT RUN`, test counts if available, and the first actionable error with relevant stack lines for any remaining blocker. Keep full results in the report and return the status and report path under the existing output contract.

These rounds run inside the same worker invocation. Use the existing custom attempt disposition for a terminal failure. No additional dispatch, route change, or sandbox change follows from this check. The coordinator still runs the after-all-tasks task-completion checks and Step 6 still uses a fresh independent tester.
