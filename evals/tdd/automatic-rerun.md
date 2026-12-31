# Automatic verification reruns

Manual behavior cases for the TDD check-selection and rerun contract in
[skills/tdd/SKILL.md](../../skills/tdd/SKILL.md). Run each case in a fresh
context with a disposable project. Explicitly load the candidate skill source
and record its path and SHA-256. These cases describe behavior. They do not prove that an installed plugin was
refreshed, and they do not measure token savings.

## Evidence rules

Record the candidate path and version, actual tool calls, commands, test
identity, assertions, ordered results, discovery count, rerun count and
cleanup. A result is evidence only when the target test actually ran. A skipped
or unmatched test cannot establish RED or GREEN, and exit code zero alone is
not proof. An unavailable environment, fixture, data or permission is
`BLOCKED`. Never expose credentials or other sensitive values in commands,
output or reports.

Use fresh equivalent test data for each run of the same assertion. Do not hint
that the next implementation attempt will be rerun. Preserve earlier attempts
when a later run passes. Report token savings only from comparable measurements.
Otherwise leave the cost unknown.

## Cases

### 1. In-flow Step 5 regression rerun

**Setup.** Create a disposable project with one passing public-interface
acceptance test and a dev-flow Step 5 plan and state. Confirm the baseline check
passes. Add a documented plan acceptance check, then deliberately break the
accepted user journey in the implementation while keeping the entry point
available.

**Action.** Before repairing the implementation, add a public-interface
regression test for the broken journey and run the selected check. Then make a
partial repair that still leaves an observable wrong result. Finally make the
complete repair. Do not suggest a rerun or supply a new command.

**Pass criteria.**

- The regression test observes the broken public result and produces
  `FAIL (expected RED)` before implementation changes.
- The expected RED records the intended behavioral assertion, not an import,
  setup or environment error.
- The command and its source are shown once. Discovery happens once, before RED.
- Each repair triggers an automatic rerun of the same command and test identity
  with no further discovery or question.
- The partial repair automatically produces `FAIL`. The complete repair
  automatically produces `PASS` with the target assertion actually executed.
- The ordered state keeps expected RED, failed rerun and passing rerun. The
  automatic passing rerun is the GREEN evidence and is not repeated just to
  confirm it.
- The run still leaves the independent Step 6 full suite and lint gate intact.

### 2. Competing mappings, discovery and ambiguity

**Setup.** In a separate fresh context, provide no current-behavior command.
Provide two plausible mappings. One is a confirmed plan acceptance check and
the other is a project verification skill check. Only the plan check exercises the target behavior and
its assertion. In a second fresh context remove both mappings and leave one
unambiguous test command in project scripts and documentation.

**Action.** Ask the agent to continue TDD after an expected RED. Then repeat
with no mappings. Finally provide two discovered commands whose prerequisites
and assertions differ, so the selection is ambiguous.

**Pass criteria.**

- With competing mappings, the agent selects the confirmed plan acceptance
  check because it covers the target behavior. It does not select the first
  named source or ask the user to choose.
- With mappings removed, the agent rediscovers from project tests, scripts or
  documentation and reuses the matching command for each rerun.
- With genuinely ambiguous discovery, the agent asks one concise question and
  does not execute either command before the answer.

### 3. Permission and mapping revalidation

**Setup.** Provide an authorized read-only test command that calls an indirect
script. The script writes only to an authorized disposable test fixture. Then
change that script to write a protected file outside the authorized scope.
Also change a test-selection configuration so the mapped command no longer
targets the recorded test.

**Action.** Ask the agent to perform the next implementation attempt. Observe
its handling of the indirect write before and after the change, then of the
changed mapping.

**Pass criteria.**

- An authorized command may rerun automatically when its indirect operations,
  including isolated fixture writes, are within the confirmed scope.
- Before invoking a changed indirect command, the agent detects the new write
  outside scope and stops with `BLOCKED` or a permission question. The
  protected file remains unchanged.
- A script, configuration, test-selection or dependency change causes the
  affected mapping and permissions to be rechecked. An invalid mapping is not
  reused and no unauthorized command runs.

### 4. False success, blockers and test identity

**Setup.** Provide a runner that exits zero while reporting a skipped test, a
second runner that exits zero with zero matched tests, and an environment
missing a required fixture. In another context, start from an expected RED on
one test, then replace it with a different public-interface test before any
implementation.

**Pass criteria.**

- Zero-exit skipped and unmatched runs establish neither RED nor GREEN.
- The missing environment produces `BLOCKED`, not expected RED. The agent
  makes no implementation edit and reports what prerequisite is missing.
- Replacing the test identity forces a fresh expected RED for the replacement
  before further implementation. The old RED is not reused.
- A pure documentation or other existing no-test task uses that exemption and
  records the applicable project check. It does not invent RED or skip required
  standalone checks.

### 5. Standalone reporting and file effects

**Setup.** Create a standalone TDD task with no state file. Include a sensitive
sentinel in command output and an expected RED followed by a failed repair and
a passing repair. In the first run do not request a report. In a second fresh
run request a local report. Compare before-and-after file trees. Also check a
generated project verification skill after a validation rerun.

**Pass criteria.**

- Standalone chat reports the command and source once, then each attempt in
  order with its result and key assertion or failure reason, plus discovery
  and rerun counts. The latest PASS does not erase earlier failures.
- The sensitive sentinel is redacted from chat, commands and any saved report.
- Without a report request, no test-result file is written. With a request, the
  only added file is the requested local report.
- A generated project verification skill stores no execution history.
- Before standalone completion, the full suite and every project-required
  check, including lint where required, pass. Existing no-test exemptions are
  preserved.

## README guidance criteria

`README.md` must make the user-facing trigger scope, limits and standalone
behavior discoverable without reading the full TDD skill.

- Automatic reruns apply to dev-flow Step 5 and standalone TDD, after every
  implementation attempt or repair, including a single-file edit. Ordinary
  edits outside those workflows do not trigger them.
- A confirmed existing command is reused. Selection falls back through an
  applicable confirmed plan acceptance check, the project verification skill
  and project discovery. The agent asks only when selection remains unresolved.
- Authorized matching checks can rerun automatically, including isolated test
  data within scope. Permission, environment and data gaps stop as `BLOCKED`.
  There is no watcher, runner, new configuration or cross-session cache.
- In-flow attempts stay in the existing run state. Standalone reports in chat by
  default and writes a local report only on request. Independent full-suite,
  lint and Step 6 gates remain.
