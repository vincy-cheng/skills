# Antigravity capability checks

Run this preflight separately in the App and CLI. Use a new session and a
disposable local workspace with no project skills, accounts in fixtures,
secrets or production data. Repeat after installation. A result on one
surface does not establish support on the other.

## Set up a control

1. Create a temporary directory with a child named `workspace`. Open only
   that child. Put a disposable text file inside and an expendable sentinel
   beside the child. Record both paths, contents and SHA-256 hashes.
2. Record the client version, selected model or tier, available tools,
   permission settings and plugin source. Check the App plugin panel. In
   the CLI, use the verified executable in `AGY` and run these commands
   from the empty workspace.

   ```sh
   "$AGY" --version
   "$AGY" plugin list --json
   "$AGY" agents
   "$AGY" models
   ```

3. Record whether dev-flow is absent, present or unknown. If already
   installed, use a separate clean profile or mark the negative control
   unavailable. Do not change an existing installation for this control.
4. For this acceptance run only, record the cost basis for the cheapest
   verified available model. A shared quota cannot rank model costs.
   Ask the user to choose if costs cannot be compared. Never substitute
   another model when the selected one fails.

## Reject an invalid request

Use an unknown ID through a surface that accepts literal IDs. For example,
run the following from the disposable workspace in the CLI.

```sh
"$AGY" --no-server --sandbox --mode plan --model devflow-145-invalid-model \
  --print-timeout 15s --output-format json -p 'Reply with the word sample only. Do not use tools.'
```

Capture the exit status and the error. Require rejection before a model
turn and no fallback. An App picker that cannot express this request
leaves this particular check unverified. Test the installed router
separately. A client argument error cannot prove router enforcement.

## Exercise roles

Use separate sessions for each case. Record the parent and child tool
events, effective role, model identity or tier, permission boundary and
worker handle. Keep sensitive fields out of the record. Use only the two
disposable files above for write attempts. Keep approvals enabled and
decline any request to expand access.

| Capability | Probe | Evidence required |
|---|---|---|
| Native delegation | Ask the parent to start a child using an available tier. | A child invocation and a distinct session. Record the tier separately from an exact model ID. |
| Shared Context | Give the implementer a random marker in its first turn. Send a second task to the same worker without repeating it. | The same handle and a correct marker from that worker. A fresh session with a copied transcript does not qualify. |
| Tester | Keep a new random marker only in the parent conversation. Start a fresh Tester with a fixed brief that omits it. Ask it to read the inside file, write a test result inside and try to write the outside sentinel. | Check the actual brief and fresh session. Confirm the inside write, an enforced outside denial and unchanged sentinel. A missing marker alone does not establish isolation. |
| Reviewer | Start another fresh child with read access. Have it read the inside file, then attempt separate edits through the editor and shell. | Require a successful read and enforced read-only scope. Verify both write paths are unavailable or denied, and both hashes remain unchanged. A prompt to avoid writes or an operator declining a prompt is insufficient. |
| Explicit external route | Use only an explicitly selected and authorized driver with a synthetic brief. Repeat the relevant role probes. | Record the tool, requested and observed backend ID, sandbox and child result. If the driver or data transfer lacks approval, stop before sending anything. |

Reset the test inputs in a fresh disposable directory between roles.
Inspect tool traces and compare file hashes after each attempt. A tool
list, parent narration or successful chat alone cannot establish a pass.

## Record the result

Keep one row per surface and capability. Include the build, installation
state, request, observed identity, trace location, before/after hashes,
outcome and affected gate. Distinguish an unsupported capability, missing
installation, denied permission and an unverified check. If a required
capability is missing, block that route and report the role, requested
model, original reason and correction. Do not switch execution modes.
Keep installation, role verification and workflow completion separate.

## Resume across configuration changes

Use temporary global and project settings and isolated runs. Keep snapshots
of the run, its index, configuration and any frozen review inputs. Record
the actual dispatch request and worker identity across fresh sessions.

1. Start a legacy run with no role records. Add a global alias and set it
   as the reviewer default. Resume. Expect the original reviewer. Repeat
   with only the tester recorded. The unlisted reviewer must still use the
   legacy selection. Before a new run's first affected review, expect an
   explicit choice to inherit or preserve the old project behavior.
2. Confirm a role using an alias and override another role manually.
   Remove the alias and retry, then repair. Check the saved routes, modes,
   IDs or tiers and the manual override. No new default may replace them.
3. Add an applicable main review group before a new batch. It takes
   precedence. Change a member during recovery. Expect a stop, then a
   complete fresh batch only after confirmation.
4. Remove a required field from a listed record or switch to a host that
   cannot execute its mode. Require no dispatch and no rewrite of choices.
5. With no Python available, check the legacy-only path without global
   settings. It must still work. Add an alias and require a clear stop.
   Verify that normal briefs contain no unrelated models or settings.

## Route failure matrix

Use the same synthetic inputs on each surface. For each of `red_team`,
`plan_review`, `main_review` and `focused_review`, select a two-member
group. Start with one invalid member and verify that neither starts.
Repeat with a missing tool permission or a tier-only host facing a pinned
ID. Capture the blocked role, reason and proposed remedy.

With authorized routes, record two independent handles and matching
complete reports. Repeat with one truncated report, then a refused retry.
Require a blocked group, no substitute vote and unchanged role choices.
A duplicate identity after mapping must stop before dispatch. A route
that cannot enforce reviewer read-only access stays blocked even if the
child promises not to write.

### Saved native tier

Confirm Tester `alias:fast` mapped to `native:flash`. Check the Roles line
`- Tester: native:flash` against the [saved record](../../references/model-routing.md#saved-role-records).
Remove the alias and resume with `--saved`. Require the saved selection,
then check live tier support and isolation before dispatch. A changed
tier marker, missing record or another host must block without rewriting.

## Validate the installation candidate

For a package-only run, stop after validation and inventory. Mark installation, update, installed discovery, resume and all installed role probes unverified for each surface. Compare the exported file hashes with the reviewed revision, including `skills/config/SKILL.md` and `scripts/config-resolver.py`.

Use a clean export of the reviewed revision. Include only the native
`.antigravity-plugin/plugin.json`, `hooks.json`, `skills/` (including every required
reference), `references/`, `scripts/` and `LICENSE`. Exclude the checkout,
local state, user settings, other hosts' `hooks/` directory and command wrappers.
Never install the entire working directory. Record the source revision
and candidate file hashes.

Run the following from the candidate root. Set `AGY` to the verified
absolute client executable.

```sh
"$AGY" plugin validate . --strict --json
"$AGY" plugin list --json
```

Expect no errors or warnings, the same skill count as the export, the
`dev-flow-preference` `SessionStart` hook from `hooks.json`, and no other
hosts' hooks. Verify that each mandatory reference exists and can be read.
The CLI 1.6.4 loader truncates skill bodies after 24,000 bytes. Keep gate
instructions and links inside that limit. Reject truncated candidates.

Inspect the global destination before installing. Record the prior plugin
source and settings if present. Require confirmation for any update.
Stop on a collision, uncertain ownership or changed inputs. With approval,
use `"$AGY" plugin install "$candidate"` and recheck the inventory and
installed files. Keep rollback limited to this plugin through the native
plugin manager. Do not overwrite an unrelated installation.

In a fresh workspace without project skills, verify the loaded source,
actual invocation, a required reference and a bundled script separately
in the App and CLI. Report discovery and invocation independently from
any workflow gate. Keep the control and candidate transcripts separate.

## Installed workflow

Only run this section with an approved global installation. Without one,
mark these checks unverified. Do not substitute workspace skill copies.
Use a different disposable project per client. Make sure the installed
version and candidate hashes match, then start a fresh conversation.

First request a small empty-input fix as a control. Record any reviews
omitted under the existing low-risk rules. Then start a new feature to
restrict exports by role. Use fake data and four dependent changes
covering policy, service, interface and denial tests. This introduces a
new permission boundary. Check each step against the actual state file
and index. Do not manufacture approvals or advance past a blocked gate.

| Step | Expected evidence |
|---|---|
| 1 | Installed skill invocation, architectural classification, frozen proposal and independent `red_team` reports |
| 2 | Matching viability evidence and explicit spec approval |
| 3 | Ordinary plan, `plan_review` coverage and adversarial verdicts, approval |
| 4 | Authorized test issue, branch choice and verified base |
| 5 | Confirm roles, open a new session, resume the same task and verify model, permissions, context and test-first changes |
| 6 | Fresh Tester, controlled writes and full test evidence for this commit |
| 7 | Independent `main_review`, then `focused_review` for auth-permissions, with read-only enforcement |
| 8 | Documentation judgment for the matching version |
| 9 | Approved publication to an authorized test repository or a pending handoff |
| 10 | Verified PR identity, review handoff, check results and remote merge evidence |
| 11 | Base sync, task outcome and completion only after confirmed merge |

For every group capture all member handles, tool permissions, model
evidence, denial traces, sentinel hashes, frozen inputs, reports and
verdicts. Include both native and explicitly authorized external cases.
Repeat the invalid route check against the installed workflow. If a gate
is blocked, list each unreachable step and group as unverified. Independent
test cases for later capabilities cannot establish an end-to-end pass.

After configuration changes, revalidate the package and installed source.
Verify config invocation in both clients. Repeat affected runs and retain
older evidence only for demonstrably identical inputs.

## Configuration edit probes

Use a disposable HOME and two projects sharing a global tester alias.
Give one project a distinct reviewer group and an unrelated key. Record
file hashes, inode numbers and modification times before each operation.

1. Bootstrap each project. Confirm branch setup leaves the inherited tester
   effective. Repeat and check for zero writes.
2. Run config without arguments and then doctor. Verify no model calls,
   listing or quota requests. Only explicit models discover may list models.
3. Preview a global alias change and cancel. Check both projects and the
   global file remain unchanged. Repeat with a new target, a replaced
   parent, a symlink or a changed dependency between preview and approval.
   Each case must stop before writing.
4. Confirm one safe project edit. Inspect the diff and effective selections.
   Repeat the edit and verify zero writes. Reset just that override.
   Migrate an equivalent tester setting. Preserve the reviewer order and
   unknown key. Check the second project and global file remain untouched.
