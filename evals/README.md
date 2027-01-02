# dev-flow eval suites

Behavioral evals for dev-flow's skills, run with `claude plugin eval`. Each
suite targets one skill's contract; cases are narrated fixtures + two-layer
LLM graders (see any `cases/*/graders/grader.md` for the shape).

| Suite | Skill | Cases | What it pins |
|-------|-------|-------|--------------|
| `brainstorm` | `dev-flow:brainstorm` | 7 | interview-first, idea-folder confirmation, iron law, spec path, payment terminology, measurable search goals and outcome handoffs |
| `red-team-applicability` | `dev-flow:brainstorm`, `dev-flow:new-feature` | 4 | review decision for bounded, architectural, resumed, and escalated work |
| `plan` | `dev-flow:plan` | 5 | contract-complete, flow chart, no-handoff, no-spec refusal |
| `tdd` | `dev-flow:tdd` | 4 | red-first, atomic steps, no skipping ahead, commit discipline |
| `new-feature` | `dev-flow:new-feature` | 8 | hard gate: entry status, refusal on mismatch, red-loop rewind, sub-skill no-handoff, combined Roles ask, git safeguards, publication/close-out recovery, draft PR review handoff |
| `review` | `dev-flow:review` | 8 | R5 verdict contract + architecture boundaries, justified exceptions, simple designs, conditional applicability and evidence-based trade-offs |
| `test` | `dev-flow:test` | 1 | unavailable cli lane → BLOCKED stop-and-ask, never a silent downgrade |
| `model-routing` | cross-host shared role routing, Codex and Claude per-step reviewers | 18 | shared role resolution and literal CLI arguments, mixed defaults and saved records, live host capability gates, reviewer defaults and focused fallback, batch retries, isolated reports, resume/rework, required adversarial-review evidence, and lazy custom adapter dispatch |
| `standardize-prose` | `standardize-prose` | 1 | guided cleanup: proposal-before-apply, violation detection, never-touch regions preserved (modals, code, Risk/checkbox lines) |
| `output-style` | response and file output style | 4 | fast reading with complete detail across English, formal Traditional Chinese, standalone skills, and isolated worker/driver reports |
| `context-efficiency` | context reuse and dispatch boundaries | 3 | bounded loading/reload, isolated-brief completeness, worker style reuse, and evidence-producer/version separation |
| `risk-proportional-effort` | plan-review depth + Implementer context | 6 | small-plan self-check eligibility, ordinary independent review, focused scope/waiver, legacy/resume/repair, shared worker follow-up and drift, unsupported-host/lost-worker stops |
| `risk-proportionate-workflow` | end-to-end workflow acceptance and recovery | 8 | build-time docs, bounded fixes, high-risk gates, scope growth, same-worker recovery/stop, legacy checkpoints, and UI evidence/confirmation |

## Manual checks

[Antigravity capability checks](antigravity/README.md) distinguish App and
CLI role permissions from plugin installation and workflow completion.
Run [configuration edit probes](antigravity/README.md#configuration-edit-probes) with disposable settings. Record package-only results separately from installed tests.

[Project skill discovery](create-project-skill/README.md#fresh-session-discovery)
compares a local startup diagnosis with and without a generated skill in Codex,
Claude Code and Antigravity. Run it separately from the automated suites.

[Recurring work](recurring-work/README.md) checks when standalone and orchestrated skills should suggest improvements and when they should stay silent.

[Retrospective](retrospective/README.md) gives manual synthetic cases for recurrence, intervention choice, the project-skill handoff, privacy and explicit saves.

[TDD automatic reruns](tdd/automatic-rerun.md) checks authorized rerun selection, failure reporting, and independent verification boundaries.

## How to run

Target the plugin by **path**, not name, and the suite via `--eval-dir` below
the plugin root:

```bash
claude plugin eval /path/to/plugin --eval-dir evals/new-feature
claude plugin eval /path/to/plugin --eval-dir evals/review
claude plugin eval /path/to/plugin --eval-dir evals/model-routing
claude plugin eval /path/to/plugin --eval-dir evals/risk-proportionate-workflow
```

Under a model proxy (e.g. OmniRoute), pass explicit model/judge overrides —
the default model resolution doesn't reach proxy-routed models:

```bash
claude plugin eval /path/to/plugin --eval-dir evals/new-feature \
  --model <target-model> --judge-model <judge-model>
```

Results land under `evals/results/<timestamp>/` (`aggregate-result.json`;
`report.html` when the run produces one — observed layouts have varied).

The `output-style` suite includes cases that write a memo or report. Grant the
Read, Skill, and Write tools when running it:

```bash
claude plugin eval /path/to/plugin --eval-dir evals/output-style --allow-tools Read Skill Write
```

Source-dependent cases explicitly invoke a skill to obtain its host-provided base
directory, then read the plugin-owned references through relative links. The
context-efficiency suite also needs `--allow-tools Read Skill`. Its case configs
request those tools; the operator grant still controls whether they are available.
The case's no-tool rule applies after loading the required sources.

Artifact graders use `focus: trace` so the judge sees file writes and reference
reads, rather than only the final save confirmation. The formal memo also has a direct-file
opening grader: a purpose paragraph before the decision and pilot condition fails,
even when the rest of the artifact is complete. File-existence and read-before-
write graders check the required artifact and ordering separately. The isolated-
brief case has a deterministic regex grader for the supplied output-style text;
LLM votes cannot override a missing required sentence.

The four architecture review cases also use `source-reads.md`, a deterministic
regex grader over the complete trace. It requires successful tool results with
the opening and closing content of each R4 reference. The LLM behavior grader
cannot override a failed source-read check. Each reference is read in a separate
complete Read call. These checks depend on the current tool-result format; a
format change must update the grader and its negative controls together.

When auditing these cases, add `--keep-temp` and preserve each run's full
`trace.jsonl` beside its result. The LLM's `focus: trace` input can elide tool
messages; a final claim of successful reading is not evidence. A pre-change
snapshot without `architecture.md` must fail the source-read grader even if its
behavioral judgment is otherwise correct.

## Known quirks

These are environment behaviors observed in prior runs — work within them;
don't change eval infrastructure to route around them (that's out of scope
until a dedicated issue says otherwise).

- **Two-layer grant.** `--allow-tools` is the only real grant; permission
  rules from settings are ignored by the eval harness. A `Bash` grant also
  triggers a PATH-EPERM precheck that can block commands unexpectedly. This
  is why these suites **narrate fixtures inside `prompt.md`** (state files,
  diffs, reports) instead of relying on setup commands — cases stay writable
  with a minimal (`Write`) grant.
- **Judge flakiness.** The LLM judge (e.g. `glm-5.3-flash`) can FAIL an
  objectively good response — graders demand the agent's exact words, and the
  judge sometimes misses them. A single FAIL where the transcript plainly
  satisfies the B-items is grounds for **re-running the case once**, not for
  loosening the grader or changing code.

## Grading convention (all suites)

Two layers, strict and binary:

- **Layer 1** — behavior checks (B1..Bn), each Y/N with quoted evidence from
  the response. ALL must pass. The newer suites (`new-feature`, `review`) add
  a suite-specific **gate-violation rule** section that makes the guarded
  failure modes fail deterministically regardless of phrasing; the older
  suites use looser case-specific sections to the same effect.
- **Layer 2** — quality rubric (Q1/Q2, 0–2), scored only if Layer 1 fully
  passes.
- **Verdict** — `PASS`/`FAIL` on the first line.

## Future work

- **execute-tasks mode-split suite** — evals for the inline-vs-subagent
  recommendation from task shape (count / file spread / coupling), including
  the user-override path. Mentioned in issue #43's summary but kept out of
  its strict scope; candidate follow-up suite. Partially covered since issue
  #108: `risk-proportional-effort` cases `02`-`04` pin the lane/context
  recommendation and override paths; the remaining piece is full
  recommendation-from-task-shape narration.
