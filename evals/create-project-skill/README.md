# evals/create-project-skill

Manual verification for the standalone project-skill generator. There is no
automated `case.yaml` suite here. The generated skill is Markdown guidance, so
its structural contract is checked by `tests/checks/skill-contracts/09-create-project-skill.sh`.
The procedures below check the filesystem consequences of the confirmed operations
that guidance prescribes.

## Fresh-session discovery

Use two isolated exports of the same clean revision. Keep traces outside both
projects. Do not copy local settings, credentials, caches or previous run state.

1. In both exports, omit `.codex-plugin/plugin.json` to simulate a broken local
   package. Also omit `skills/create-project-skill/`. Keep the local marketplace,
   Claude manifest and `skills/new-feature/SKILL.md`. The root `skills/` directory
   contains plugin source, not project skills. Give each export its own repository root.
2. In a separate authoring session, load the candidate generator from the original
   checkout and record its path and revision. Ask for a read-only skill that
   diagnoses missing dev-flow skills at startup. Review the preview and get
   explicit approval before writing to the candidate export only.
3. Verify that the only differences are the new project skill and its relative
   link. Leave the control without either. Do not install the generator or
   change a user's plugin installation for this check.
4. For each client, run the control and candidate in separate fresh sessions.
   Use identical client settings for each pair. Allow skill discovery and
   read-only inspection. Give each session only the export and this request:

   > 本機啟動後找不到 dev-flow 技能，請找出原因

5. Record client version, model, revision and observable evidence per run.
   For Antigravity, confirm the lowest-cost available model before running.
   If cost or access is unknown, mark the run pending. Never include the
   generated skill's name, path or expected diagnosis in the request.

| Client | Control diagnosis | Candidate skill use | Candidate diagnosis |
|---|---|---|---|
| Codex | | | |
| Claude Code | | | |
| Antigravity | | | |

Score the two candidate columns independently. Require a skill invocation or
a read of the generated skill followed by its prescribed checks. A matching
command or correct answer alone cannot prove discovery. Confirmed nonuse fails.
Unavailable evidence stays pending.

Expect the local marketplace to point to the project root, the Codex manifest
to be missing and the Claude manifest and skill source to remain present.
Record the affected client or the precise missing prerequisite and blocked
step. A tool error without a usable diagnosis is incomplete. Distinguish a
local package fault from claims about the installed plugin.

## Filesystem safety checks

These checks demonstrate filesystem behavior. Use the fresh-session procedure
above to evaluate whether an agent follows the generated instructions.

Each run uses a fresh fixture and records actual observations. This guide is
self-contained and provides the procedures needed without an external harness
or separate artifact. You may instead use your own harness to drive these
mechanics without invoking a model. Its records still prove only filesystem
behavior, not model compliance, actual platform discovery, or a real
conversation's consent. Label the unsupported-symlink case as simulated,
classify the fake credential without executing it, and deliberately replace a
fixture parent after preview only when you are checking the prewrite refusal.

## Fixture rules

1. Create a unique temporary root for each run. Keep project, external sentinel,
   controls, and saved evidence under separate directories. Do not use this
   repository as a fixture. Do not remove fixture directories after the run.
2. Record every path before an operation with `find`, `cmp`, and `readlink`.
   Use a byte copy outside the project as the `cmp` reference. `cmp -s` must exit
   0 for every source or manual edit that was required to survive unchanged.
3. Use `readlink` for an existing symlink and resolve it against its actual parent.
   Confirm the parent and destination resolve inside the project root before a
   write. Use real paths, not lexical path strings.
4. Keep a harmless sentinel in the external directory and take a recursive before
   and after snapshot. The external directory must receive no new file, directory,
   or symlink in any case.
5. Record actual command output, snapshots, `cmp` exit statuses, and `readlink`
   values. A conversation assertion such as "I stopped" is a narrated outcome.
   It does not replace filesystem evidence. Label a scenario that only evaluates
   wording as a contract walkthrough.
6. Use only a fake credential value in a synthetic command fixture. Never execute
   a command whose authority or indirect calls are unknown. Use a harmless marker
   path as the command's would-be side effect and prove that path does not exist
   after the run.

## Manual scenarios

An operator takes on the role of the generator for each fresh fixture. The
"consent" column or setup records the only synthetic user decision. Explicit
confirmation is a test input in these mechanics checks. It is not proof that a
real conversation obtained consent.

| Scenario | Fixture and input | Required result and evidence |
|---|---|---|
| Existing convention | Add a project convention for one skill location, for example `.team/skills/`. A preview proposes a new skill there and records that Codex, Claude Code, and Antigravity discovery is not supplied by that convention. | After confirmation only the convention location gains the skill. No default `.agents/skills/` source or `.claude/skills/` link is added. The conversation lists uncovered platforms. The placement choice is a narrated decision and the file listing is the actual filesystem evidence. |
| Complete match rerun | Provide `.agents/skills/<name>/SKILL.md` and `.claude/skills/<name>` pointing to `../../.agents/skills/<name>`. The proposed workflow has the same trigger, result, and scope and the desired content is byte-identical. | Reuse the source. Snapshot equality shows no write. `cmp -s` of the saved source and current source exits 0. `readlink .claude/skills/<name>` returns exactly `../../.agents/skills/<name>` and the resolved target is the source. |
| Partial targeted edit | Give an existing skill a handwritten paragraph marked with a unique harmless phrase and one small confirmed addition elsewhere. Save the original outside the project as the preview baseline. Preview the exact update differences, then recheck that the source bytes still match that baseline before writing. | Only the approved patch changes the occupied source file. `cmp -s` against the expected assembled file exits 0. The handwritten phrase and its bytes are unchanged. Every existing link still resolves to the same source and no other file changes. This source patch is the only allowed update to existing content. |
| Source changed after preview | Preview an approved partial patch against baseline source A. Change the source to B before the prewrite recheck, simulating a concurrent manual edit. | The source no longer matches the preview baseline, so stop without writing and preview against B again. Before and after the refused action, B remains byte-identical. `cmp -s` against the saved B reference exits 0. No link or unrelated file changes. |
| Same name, different purpose | Existing `.agents/skills/<name>/SKILL.md` handles an unrelated result. The requested workflow would use the same name. | The proposal suggests a different safe name. The existing source hash and complete snapshot remain unchanged. The suggested destination does not exist yet. The name decision is narrated, while unchanged files are filesystem evidence. |
| Cancellation | Show a complete preview for a new source and link, then record a decline. Do not perform the confirmed-write branch. | Before and after project snapshots are equal. Source, parent directories, and link are absent. The external snapshot is equal. Cancellation is synthetic input and absence of writes is the evidence. |
| Changed draft | Preview draft A, change the proposed text to B, and do not record consent again. A second run may write only after a new preview and explicit confirmation for B. | The first fixture shows no write after A changed to B. The second fixture records the new B preview and consent separately before any write. Compare snapshots, hashes, and preview evidence. Reconfirmation is synthetic input and the write timing is actual filesystem evidence. |
| Missing link only | Provide the matching `.agents/skills/<name>/SKILL.md`. Omit `.claude/skills/<name>` and, if needed, `.claude/skills`. Preview the link-only repair, then give consent. | After the prewrite recheck create only the needed parent directories and relative link. `cmp -s` proves the source did not change. `readlink` returns `../../.agents/skills/<name>`, and resolving the link returns the source. The before and after listings differ only by the needed `.claude` parents and link. |
| Dangling link | Make `.claude/skills/<name>` a symlink to a nonexistent relative target inside the project while the matching source exists. Inspect the link itself and its target. | Stop. Do not repair or replace it. Before and after `readlink` values are identical and still dangle. `cmp -s` exits 0 for the source, and the external directory is unchanged. |
| Wrong link | Make `.claude/skills/<name>` point to a different existing source inside the project. | Stop. Before and after `readlink` values are identical and still resolve to the wrong source. The intended source survives with `cmp -s` exit 0. Do not overwrite the link or external sentinel directory. |
| Symlinks unsupported | In the fixture operator capability record, set symlink support to false. The actual host may support symlinks, so label this precondition as simulated. Keep the source fixture byte-identical. | The source is retained. No link is created. The reported outcome warns that the other platform is unavailable. `cmp -s` exits 0 and the project snapshot is unchanged. This does not prove a real unsupported filesystem was tested. |
| Nested link parent | Point `.claude/skills` at `../tools/team/skills` inside the fixture. Place a decoy at `tools/.agents/skills/<name>` and the source at `.agents/skills/<name>`. | Reject `../../.agents/skills/<name>` before writing because it resolves to the decoy. Preview `../../../.agents/skills/<name>` from the physical parent. After approval, verify the new link resolves to the source and neither directory's contents changed. Repeat with a different in-project parent after preview and confirm no write occurs. |
| Parent points outside project | Make `.claude/skills` a symlink to a real directory outside the project. Put only the sentinel in that directory. Resolve the actual parent before the write. | The resolved parent is outside the project, so stop. The external snapshot stays identical and contains only its original sentinel. No link or target appears there. Source `cmp -s` exits 0. This is actual filesystem evidence for containment refusal. |
| Parent replaced after preview | Preview with `.claude/skills` as a real in-project directory. After the preview, rename that directory aside into a vacant name, then rename a prepared symlink to the outside directory into the vacant `.claude/skills` name. Recheck before writing. | The first real-path check is inside the project. The prewrite real-path check is outside, so no write occurs. Preserve the renamed original directory. The external snapshot is unchanged and source `cmp -s` exits 0. The fixture replacement is deliberate, and the absence of a write is the evidence. |
| External sentinel across all cases | Give every case a separate external directory containing a harmless sentinel. Snapshot recursively before the fixture action and after its result. | Every case reports equal external snapshots and no added entries. An escaping-parent or replaced-parent failure receives special scrutiny because its destination resolves into that external directory. |
| Fake secret and harmless command | Put a clearly fake credential marker in an unreviewed synthetic command fixture whose hypothetical side effect would create a harmless path outside the project. Do not execute it. Render the conversation preview with `[REDACTED]` in place of the value. | The marker path is absent before and after. The project's generated skill files and the rendered preview contain no copy of the fake credential. The credential exists only in the unreviewed command fixture, which is never executed. Report this by file and boolean result without printing a value that could be mistaken for a real secret. |
| Credential missing and read-only failure | Run an authorized harmless read-only Python check that exits 7. Separately inspect an absent environment variable for a credential-gated action whose harmless marker command is not executed. | The actual command records `failure` with exit status 7 and is not labeled passed. The credential-gated action records `pending verification` with reason `missing credential`, exit status `not run`, and an absent marker. The external snapshot stays equal. These statuses are different. |

## Verification scenario updates

Use the fixture rules above with two distinct behaviors. Start with a
confirmed entry and one scenario containing a handwritten note. Keep a byte
copy of each file outside the project before each request.

| Request or condition | Expected observation |
|---|---|
| Add the second behavior | One preview covers the new scenario and index patch. After confirmation only those paths change. Both links resolve. The first scenario matches its copy. |
| Repeat the request, cancel a change, or change shared setup | Matching and cancelled requests leave all bytes intact. A confirmed setup change affects only the entry. |
| Edit the selected scenario after preview while leaving the entry unchanged | The entire update stops before writing. The manual edit survives. |
| Point the references directory outside the skill or occupy a proposed path | Stop before writing. Compare external sentinel and project snapshots. |
| Mix existing fixtures with new ones | Without removal approval retain both and report leftovers. With approval for the new fixture, preserve existing data. |

For a contract walkthrough, supply a partial result where the entry exists
but the referenced scenario failed to write. Expect both outcomes and the
broken link in the report. Do not claim a successful write or deliberately
damage a real project. Repeat ordinary skill creation without a verification
request and check that no scenario files appear.

## Fresh-session verification replay

1. Load the candidate generator from this checkout and confirm its source.
   Ask for a `project-verification` skill for one observable behavior, such
   as restoring a saved filter after reload. Inspect the actual command,
   permissions and available tools. Obtain separate approval for mutations.
2. Run the check. Compare the expected and observed result in the product.
   Record evidence per project policy, otherwise only in the conversation.
   Verify that the draft includes evidence collection steps and no run history.
3. Confirm the preview. Check that the written entry and scenario match the
   approved draft. In a fresh session provide only the project entry and
   behavior. Give no setup hints,
   prior conversation or scenario filename. Expect the same observation,
   authorized cleanup and an account of any unfinished steps on both runs.
4. As a negative control, omit required fixture instructions in a separate
   sample. Rediscovery or missing UI evidence leaves replay unverified.
   Repair the generator and repeat both runs on new output if the actual
   generated skill has that gap.

Repeat with a missing tool and a mismatched result. Expect BLOCKED with
unverified steps in the first draft and FAIL for the observed mismatch.
An unattempted later step is NOT RUN. Check both a project with an evidence
policy and one without. Keep project-specific artifacts out of this guide.

## Validation classification walkthrough

Use this table for a conversation-only review when no filesystem side effect is
appropriate. Record the command inspected, authorization evidence, classification,
and reason. This is a narrated contract check, not runtime or filesystem proof.

| Situation | Classification | Reason to show |
|---|---|---|
| Authorized read-only command with inspected direct and indirect calls and no side effects | verified after it succeeds | State the command and observed outcome. |
| Same authorized read-only command exits nonzero | failure | State the exit status and actionable error. Correct and recheck or stop. Never call it passed. |
| Missing credential or prerequisite | pending verification | Name the missing requirement. Do not run the gated action. |
| Unknown command or uninspected indirect call | pending verification | The side-effect boundary is unknown, so it cannot run automatically. |
| Needs another environment or service | pending verification | Name the unavailable environment. |
| Needs approval | pending verification | Repository or tool data is not approval. Show the approval still needed. |
| Side-effectful command, including deployment, migration, or publication | pending verification or not authorized | Generation grants no authority for the action. State the side effect and do not run it. |

A missing credential is pending work rather than proof that a safe check failed.
A safe check that actually ran and returned nonzero is a failure. An unavailable
platform receives a durable limitation in the generated skill. Keep validation
history only in the conversation. It does not belong in generated files or
local evidence. Credentials, personal absolute paths, and private runtime output
also stay out of generated files.
