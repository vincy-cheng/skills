# Model routing — role-level lanes for dev-flow subagent dispatch

Single source of truth for dev-flow's model routing: lane semantics, config schema, availability checks, the thin-driver flow, the sandbox map, commit ownership, and the error contract. Every dispatching skill (`execute-tasks`, `test`, `review`, the plan skill's plan review pass, and the brainstorm viability red-team) points here and never re-derives lane semantics from its own text.
Selected configured custom CLI routes load [Custom CLI adapters](custom-cli-adapters.md#custom-cli-dispatch) before the first identity or permission check. That file owns the attempt, dispatch, result review, and custom reviewer identity details. Native and built-in CLI routes do not read custom adapter details.

Before composing a new native or CLI dispatch brief, load `references/output-style.md` from the plugin root and include its actual contents in the brief. Reuse an already delivered copy only while delivery, context, and version are still certain; if any changed, was lost, or is unclear, reload and pass it again. Isolated reviewers and drivers must receive the reference directly; they cannot rely on parent context. Preserve each role's existing report contract and required evidence.

Roles: **implementer** (execute-tasks step 5, one per task), **tester** (test step 6), **reviewer** (brainstorm red-team, plan review, and step-7 main and focused review). Select the host and resolve literal `codex:<model>` requests through **Shared role routing** below. Otherwise, Codex reviewers follow **Codex reviewer model** (`codex_reviewer_model`) and Codex native implementation follows **Codex implementer model** (`codex_implementer_model`) below; Claude Code uses the lanes below. Codex native testing follows **Codex tester model** (`codex_tester_model`).

## Isolated brief boundary

A dispatch brief for implementer, tester, or reviewer has the task, global constraints, relevant paths, exact interfaces from earlier tasks, output-style contents, and the role’s report contract. It has no unrelated conversation history.

Keep one complete copy of each shared rule in that brief. Do not repeat shared guidance elsewhere in the dispatch chain.

Every implementer brief contains six bounded fields: **Goal**, **necessary background**, **boundaries**, **constraints**, **observable acceptance**, and **stop conditions**. Include only context needed to do that task; do not paste the full workflow or full conversation history. A shared worker gets only the changed task-specific delta plus any undelivered required guidance; a per-task worker gets the complete bounded brief.

### One diagnostic recovery for the same issue

When an implementer reports a context gap or an ordinary implementation failure, the coordinator records the **same-issue identity** in the existing execution note and task report: task/authorized goal, original error, underlying cause or fingerprint, diagnostic, revised brief and handoff, whether the one recovery opportunity was used, and its result. Resume reads that record. Renaming or restarting a task/worker does not reset the opportunity for the same underlying issue; a distinct root cause is evaluated separately.

Before revising the brief, confirm that the coordinator can diagnose the reported cause; this diagnostic capability must be established. If that capability is not established, stop and report the gap; do not invent model-strength tiers. When established, diagnose and revise only the bounded brief, then send it as a follow-up to the **original implementer**. Do not automatically change model, context, lane, or backend, and do not take over implementation. If the original worker cannot receive a follow-up, stop and report. One revised handoff is the recovery limit. If it fails, stop and report rather than retrying again. After a successful revised handoff, continue under the original task identity and complete the normal task checks. The independent Tester (step 6) and main Review (step 7) gates still apply.

Quota, identity, permission, model-unavailability, and tool-unavailability errors are immediately **BLOCKED** and do not consume the ordinary diagnostic opportunity. Preserve the original error and stop; never substitute another model, context, lane, or backend automatically. User-directed changes follow the existing explicit-change rules.

Keep full logs and findings in the role’s local report. Keep the transport return concise, but preserve its exit status, the failure details needed for the next action, required evidence, and a usable report/log path. The orchestrator reads the report before acting and presents every decision-relevant finding to the user or next step.

Evidence reuse requires the same evidence type and the required producer, plus the complete evidence tuple: repository, HEAD SHA, Base ref, Base SHA, report path, and relevant working-tree state. Implementation evidence and tester evidence remain separate. Revalidate when code, requirements, or evidence identity changes. Stop instead of advancing on stale evidence, a relevant uncommitted path, a missing report, an unavailable reference, or a failed dispatch.

## Harness usage diagnosis

Use this checklist on demand when model usage is higher than expected. Preserve the active run's saved routes and evidence. Run diagnostic prompts in separate sessions and keep credentials and raw prompts out of shared findings.

1. Inspect the harness or provider request log for retry, summarization or context compaction, and background-work events. Record timestamps, request counts and IDs, and input, cached input, and output tokens where exposed. Mark unavailable measurements as unknown.
2. In the same harness, fix the provider, exact model, and prompt (`Reply with OK only.`). Change one setting between A and B, such as tool definitions or MCP availability. If settings have to change together, record the group and leave the effect of each setting unresolved.
3. Per setting, run three prompts in three fresh sessions, then three turns in one new session. Compare fresh-session request counts and input tokens across settings, then compare how counts and tokens change across turns. Match extra requests to logged events before attributing a cause. Treat the sample as diagnostic and leave the cause unresolved when only a quota balance is available. A different client or web app uses a different baseline.

## While delegated work runs

Use the host's completion notification or a blocking wait for pending workers. Prefer one wait for the pending set when the host supports it. If a timeout is required, use the longest practical host-supported interval for the expected work. A timeout alone does not establish progress or failure. On an unchanged timeout, continue the blocking wait without rereading the worktree, sending a status request, or dispatching a replacement. Check the worktree and reports when a worker finishes, requests help, or reaches a task checkpoint.

For Codex `wait_agent`, allow at most five consecutive waits without material progress across the pending workers. A completion, request for help, or task checkpoint resets the count. After five unchanged waits, rely on completion notifications if the host can resume the coordinator. Otherwise record the pending worker handles in the existing run note and leave the current gate pending. For review batches, also record the round, frozen input identity, routes, and any queued members. Resume from the saved handles under **Review batches**. Do not bypass the cap with another polling tool or restart the workers to reset it.

Within a task, use focused checks during edits and run the required broader checks at the task's verification checkpoint. Reuse an existing result only for the same producer, evidence identity, and relevant working-tree state. Run required independent test and review gates at their normal steps.

## Lanes

A lane value pins where a role's work executes. A literal `codex:<model>` value is a shared role request, not a lane; resolve it through **Shared role routing**. Values without that prefix retain these four legacy lane values:

| Value | Meaning | Dispatch shape |
|-------|---------|----------------|
| `inline` | implementer only — the task runs in the current session, no subagent. TDD still applies. | no dispatch |
| `session` | claude lane on the session's default model — today's default shape. | Agent tool, no model pin |
| `claude:<name>` | claude lane on a named model — `<name>` is any name the session's model picker shows (`sonnet`-family names, gateway names like `github/gpt-5.4`, `github/claude-haiku-4.5-high`). | Agent tool via the resolution rule |
| `cli:<tool>/<model>` | an external CLI's exact model ID. Built-in `codex` is native; configured custom tools use the adapter contract below. | thin-driver flow |

Configured custom `cli:<tool>/<model>` lanes resolve through `.dev-flow/config.json` under `cli_adapters`. After selecting that route, load [Custom CLI adapters](custom-cli-adapters.md#custom-cli-dispatch) before the first identity or permission check and follow it exactly. If the adapter file is missing or unreadable, stop and keep the selected route. Inactive routes, including `cli:codex/<model>`, do not read custom config. The built-in Codex driver keeps its original route. `codex` is reserved; a same-name config entry cannot override it.


## Resolution rule (`claude:<name>`)

The dispatching skill resolves `<name>` against the session's model list, in this order:

1. **Model-param family name** (`sonnet`, `opus`, `haiku`, `fable` families) → dispatch with the Agent tool's `model` param.
2. **Gateway/agent-type name** (anything else the picker shows, e.g. OmniRoute names) → dispatch via `subagent_type`. The agent-type list is session-scoped: confirm the type exists before dispatch. A named type that 404s follows the role-specific 404 rule in **Error contract**.
3. **Unresolvable** (the name matches nothing in the session's list) → fail-closed: BLOCKED stop-and-ask per `## Error contract`.

## Config schema

Optional settings in `.dev-flow/config.json` (per-repo, gitignored, per-machine — model availability lives on the machine, not the repo):

```json
{
  "dev_branch": "dev",
  "roles": {
    "implementer": "inline",
    "tester": "claude:github/gpt-5.4",
    "reviewer": "cli:codex/gpt-5.3-codex"
  },
  "codex_reviewer_model": "<available-native-model>",
  "codex_implementer_model": "<available-native-model>",
  "codex_tester_model": "<available-native-model>"
}
```

- `codex_reviewer_model` is an optional top-level string for Codex reviewers only. Replace the example placeholder with the exact requested model name, or omit the key for the session default. See **Codex reviewer model** below.
- `codex_implementer_model` is an optional top-level string for Codex native implementation subagents only. Its validation, saved-choice grammar, and dispatch rules are in **Codex implementer model** below.
- `codex_tester_model` is an optional top-level string for Codex native test subagents. See **Codex tester model** below.
- Each `roles` key accepts either a shared request with the literal `codex:` prefix or a legacy lane value from `## Lanes`. Select the host first. Shared requests follow **Shared role routing**; unprefixed values keep the existing host and lane rules.
- Omitted role → that role behaves exactly as before (implementer: the current default flow; tester: session; `reviewer`: session for all three judgment roles it feeds — step-7 review per the step-5 ask; brainstorm red-team and the plan review pass pinned to `session` directly).
- The whole `roles` key omitted → zero-change default.
- A **malformed** value (unknown role, unknown lane syntax, empty) is NOT unset — it is a BLOCKED stop-and-ask per `## Error contract`.
- Config is the long-term default; per-run picks live in the state file's Roles block. No per-task overrides in v1.

## Shared role routing

### Layered preferences

When global preferences or advanced project settings are present, resolve
the active role from the trusted plugin installation. Use the existing
legacy rules below unchanged for a legacy-only project without a global
file. Stop if advanced resolution needs Python 3 or a file that is
unavailable. Never approximate the result in the prompt.

```sh
python3 "$plugin/scripts/config-resolver.py" resolve --repo "$repo" --host antigravity --role reviewer --step main_review
```

Use `codex`, `claude` or `antigravity` for the active host. Pair
`implementer` with `execute`, `tester` with `test`, and `reviewer` with
the current review step. For confirmation of the standalone reviewer
default use `--role reviewer --step reviewer`. This lookup skips groups
and must never select a review dispatch. Use `--explain` at confirmation for requests and
shadowed sources. Reserve `show` for explicit inspection. A candidate
does not authorize a dispatch. Keep full settings out of worker briefs.

Read `.dev-flow/config.json` first. Project `inherit_global: false` skips
global access. Otherwise use `$XDG_CONFIG_HOME/dev-flow/config.json` when
the base is absolute, or `~/.config/dev-flow/config.json`. The resolver
requires directory-relative opens and no-follow support. Use a regular
file and a real `.dev-flow` or `dev-flow` directory under the selected
base. Symlinks at either level and special files block resolution. Keep branch
names, adapter executables and permissions project-local. Never store
credentials in preferences.

1. In each layer map legacy `codex_reviewers` and `reviewers` to the
   corresponding Codex and Claude host groups. Reject conflicting active
   definitions. Legacy Codex group members remain literal model IDs.
2. Overlay project fields on matching global fields. Replace a step's
   whole list. Host specificity takes priority across layers.
3. Select `hosts.<host>.reviewers` for this step, then `shared_reviewers`,
   then the applicable saved run selection, then `hosts.<host>.roles`,
   shared `roles` requests and legacy host defaults. Use `--saved` when
   reusing a saved choice. A winning group returns all members. A
   `saved` result delegates to the saved record, never an empty vote.
4. Expand an explicit `alias:fast` once from `hosts.<host>.models.fast`
   or `models.fast`. Values are complete routes. A legacy bare ID stays
   literal. Reject missing aliases, chains and duplicate resolved routes.
   Apply the host capability check to every winner before dispatch.

For example, a global `models.fast` of `codex:vendor/model:tag` can serve
both implementation and testing. An Antigravity override of `native:flash`
selects a tier only on that host. Never treat it as an exact ID.

### Legacy shared requests

A role opts in only through its literal `codex:` prefix. Split the value at the first colon only. The request is the remaining text verbatim. Keep slashes and later colons intact; `vendor/model:tag` remains unchanged, and `codex:vendor/model:tag` requests it exactly. Reject an empty, blank, or edge-whitespace ID before dispatch. Do not trim, normalize, translate, or guess an alias. A value without the literal prefix keeps legacy handling for that role, including `inline`, `session`, `claude:<name>`, supported explicit CLI choices, and configured custom adapters. On Codex, unprefixed reviewer lanes remain ignored, including `cli:codex/<model>`; only a literal `codex:<model>` request opts that reviewer into shared routing.

Select the active host first, then resolve each role independently in this order:

1. The active host's configured per-step reviewer group, for that reviewer step only. Existing group validation and full-batch rules still apply.
2. An applicable saved run selection, including an explicit override away from a configured default.
3. A literal `codex:<model>` shared request for that role.
4. The existing host source, such as a legacy lane, `codex_reviewer_model`, `codex_implementer_model`, `codex_tester_model`, or the session default.

The active-host step group is first, then saved selection, shared request, and existing host source. Keep inactive-host rules and generated defaults unchanged. A shared winner supersedes a conflicting legacy model default only for its own role. Show both values and the selected source at the existing confirmation point: display the shared winner and the overridden same-role legacy value. Apply the same order on resume, retry, and repair without rewriting configuration.

One `roles` object can request all three roles once for every declared host:

```json
{
  "roles": {
    "implementer": "codex:vendor/worker:latest",
    "tester": "codex:vendor/tester:tag",
    "reviewer": "codex:vendor/reviewer:tag"
  }
}
```

The active host maps each request to the exact worker, tester, and reviewer below. Adding a host declaration does not change this object. Mixed configurations are valid: a `codex:` request uses shared routing for that role while an unprefixed sibling keeps its legacy host rules.

## Host capabilities

Each host declares its shared-routing capability. A declaration records the execution tool, supported roles, execution mode, exact supported IDs or verified mapping evidence, required isolation, and required permissions.

| Host | Tool | Roles | Mode | Supported IDs or verified mapping evidence | Isolation | Permissions |
|------|------|-------|------|--------------------------------------------|-----------|-------------|
| `Codex App` | Native isolated subagent tool | implementer, tester, reviewer | native subagent | Pass the exact requested ID as the native `model` string; a differing ID requires verified mapping evidence from the host or an explicit user choice | Fresh isolated context (`fork_turns: "none"` where exposed) with independent reviewer context | Implementer and tester `workspace-write`; reviewer `read-only`; tool allowlist or schema restrictions remain authoritative |
| `Codex CLI` | Native isolated subagent tool | implementer, tester, reviewer | native subagent | Pass the exact requested ID as the native `model` string; a differing ID requires verified mapping evidence from the host or an explicit user choice | Fresh isolated context (`fork_turns: "none"` where exposed) with independent reviewer context | Implementer and tester `workspace-write`; reviewer `read-only`; tool allowlist or schema restrictions remain authoritative |
| `Claude Code` | Built-in Codex CLI driver (`codex exec --model <id>`) | implementer, tester, reviewer | thin-driver built-in Codex CLI | Pass the exact requested ID as one literal CLI argument; a differing ID requires verified mapping evidence from the host or an explicit user choice | Isolated one-shot driver and external reviewer context | Implementer and tester `workspace-write`; reviewer `read-only`; verify Bash availability, Codex authentication, sandbox support, and enforced restrictions |
| `Antigravity App` | Verify `invoke_subagent` or an explicitly chosen driver in the App | implementer, tester, reviewer subject to live checks | native or explicit external | Verify tier or exact ID in this App session | New child for each gate member | Bounded workspace for builds and tests, enforced read-only for review |
| `Antigravity CLI` | Verify `invoke_subagent` or an explicitly chosen driver in the CLI | implementer, tester, reviewer subject to live checks | native or explicit external | Verify tier or exact ID in CLI events | Fresh child, independent brief | Bounded workspace for builds and tests, enforced read-only for review |

Treat this table as a declaration, not proof of current availability. Require a live capability check before every dispatch and retry: the tool must exist, the role must be supported, the exact ID must be accepted or its verified mapping must match, and the required isolation and permissions must be available. An enforced allowlist or schema remains authoritative; an example options list does not exclude a model. If the host uses a different ID, stop unless a verified mapping with source evidence or an explicit user choice resolves it.

A future host must add a declaration with the same fields: tool, roles, mode, supported IDs or verified mapping evidence, isolation, and permissions. Keep its shared routing blocked until the live check verifies every selected role. No eligible route, ambiguity, mismatch, missing capability, or rejected mapping blocks before dispatch. Report the role, requested ID, missing capability or original rejection, and correction. Never change provider, mode, or model silently.

## Antigravity dispatch

Use this contract on both surfaces, including standalone calls. The table
lists requirements. Check each surface independently. Start with
[Layered preferences](#layered-preferences) and [Saved role records](#saved-role-records).
Do not apply another host's defaults. Preserve ordinary config-only
review gates, risk triggers and the eleven-step lifecycle.

1. Ask for missing choices at the existing role confirmation. For native
   sessions use a fresh child with the confirmed inherited selection, a
   requested `native:inherit`, `native:flash` or `native:pro` tier, or an
   exact `antigravity:<exact-model>` pin (for example,
   `antigravity:Gemini Neon (High)`). Use only tiers or exact model names
   the active `invoke_subagent` `Model` schema enum actually supports.
   Never translate a pinned model into a tier or substitute another model.
   Record the observed model separately from a tier. Reject mismatches or
   schema exclusions (`BLOCKED`). For any other exact request require
   verified pinning or a mapping accepted under Host capabilities before
   dispatch.
2. Check the actual tool schema, permissions, context and all resolved
   identities before the first member of a batch. Reject duplicate
   effective routes after mapping. Repeat live checks for each invocation
   and retry. Send only the bounded brief. A reviewer must have a fresh
   conversation and enforced read-only access across every tool including
   shell, editor, MCP and delegated tools. A role name, plan mode,
   unchanged files or refusal by the model cannot prove read-only access.
   A fresh Tester needs a verified workspace write boundary. Do not reuse
   implementer context for either role.
3. For native delegation use `invoke_subagent` only with the verified
   role, workspace and selection. Bind the returned handle to the task
   and wait for that child's actual completed output. Parent success or
   an acknowledgement alone is insufficient. Reuse a handle only for
   confirmed shared implementation when continuity is verified. Inline
   applies only to explicitly selected implementation.
4. For an explicit external request (including an inherited shared
   `codex:<id>` when no verified native mapping applies), verify terminal
   access, credentials, isolation and explicit user authorization to
   invoke the external driver and transmit the selected inputs. Use the
   existing built-in Codex driver for a verified `codex:<id>` or
   `cli:codex/<id>` request, passing the ID as one literal argument. For
   a selected custom CLI, read [the adapter contract](custom-cli-adapters.md#custom-cli-dispatch)
   before any identity or permission check. Do not launch unsupported
   drivers. Never infer authorization from a route.
5. Bind every review result to the frozen inputs and member index.
   The coordinator saves each read-only reviewer's complete final output
   verbatim before validating the group. For unavailable capability,
   rejection, missing evidence or incomplete output, stop at the current
   gate with the role, requested ID or tier, original reason and corrective
   action. Preserve state and valid evidence. Use no replacement member,
   provider, model, mode or fallback vote.

## Saved role records

### Preserve choices across configuration changes

For a legacy project, compare the project-only selection with the inherited
selection before the first affected dispatch. Include early config-only
reviews. If they differ, show both routes and sources and stop until the
user chooses inheritance or preservation. Preserve by using project-only
rules. Record that decision for the run, scoped to the affected sources.
Never silently migrate settings or write role records for config-only
reviews. Recheck if those inputs change.

Use `resolve --saved` for confirmed roles on resume, retry and repair.
Validate saved records first. Resolve a current step group before a
saved choice, but never expand a changed alias to replace a saved role.
For an unrecorded legacy role, use the same group-only lookup. Without
a group, apply the original host rules with the original project settings
and run selections. Ignore newly introduced alias and host defaults.
Missing both record fields is legacy. An incomplete listed record is an
error. Stop without altering the run on incompatible host or mode.

Write the expanded route on each Roles line, never an `alias:` reference.
On Antigravity only, `native:<tier>` (`inherit`, `flash` or `pro`) and
`antigravity:<exact-model>` (a non-empty, stripped, printable exact model
name) are valid for all three roles: in stateful in-flow Steps 5–10 they
require a matching saved record, whereas config-only early reviews
(`red_team`, `plan_review`) and standalone runs create no saved role
records and validate directly from config under **Antigravity dispatch**.
For example, store `- Tester: native:flash` for an approved `alias:fast`
that expands to that tier, or `- Reviewer: antigravity:Gemini Neon (High)`
for a pinned model. Keep `Request: alias:fast`, `Mode: native`,
`Resolved ID: _(tier: flash)_` and the expansion and sources in Mapping
evidence for a tier; for `antigravity:<exact-model>`, store `Mode: native`
and `Resolved ID: <exact-model>` (the exact pinned ID, never a tier marker).
For a direct tier or pinned-model request keep the literal route in Request.
Reject a missing or inconsistent record, unsupported tier or model, or
incompatible host before dispatch. Never derive a replacement from current
aliases.

Record every confirmed layered role, including overrides, using the five
fields below. Keep the original request and put alias evidence (expanded
route, selected source and alias source) in Mapping evidence alongside
any required mapping proof. Preserve the exact ID when pinned. For a
native tier use a tier marker such as `_(tier: flash)_` with its host
and native mode. A tier never proves an exact ID. Store no credentials.

Compare a running batch's pinned inputs, routes and ordered membership
before recovery. Stop a changed batch and show the difference. After
confirmation rerun the complete group in a fresh round. Never mix reports.

At Step 5 confirmation, show each role's requested value and resolved tool, active host, host mode, resolved ID or applicable marker, every overridden default, applicable per-step reviewer groups, and Implementer context. Allow independent changes to the requested roles, models, and context in one confirmation. Resolve the confirmed choices through **Shared role routing** and **Host capabilities**; do not add another confirmation for each role or step group.

Save the confirmed choices in two state fields together with the Roles block and existing model/context fields: a **Saved role record list** and one **Saved role records** entry for each listed role. Include every confirmed shared `codex:` selection and every explicit override away from a configured shared default, including a legacy lane or explicit CLI. Omit both fields when no role needs a record.

- The list names exact lowercase roles (`implementer`, `tester`, `reviewer`), once each.
- Each record uses one line per listed role: `- **<role>:** Host: <host>; Request: <confirmed selection>; Mode: <resolved host mode>; Resolved ID: <exact ID or marker>; Mapping evidence: <evidence or _(none)_>`.
- `Host` is the active host label from **Host capabilities**. `Request` is the confirmed role selection verbatim. `Mode` is the resolved host execution mode. `Resolved ID` is the exact executed model ID, or `_(session default)_` only when the mode uses the session default. For a native tier, record the tier marker described above in `Resolved ID`. Any mode that pins a model requires an exact nonblank ID. For an inline record, use `_(not used — inline)_` and set **Implementer context** to `not-used`. Keep `_(not used — cli)_` in the Codex implementer or tester model field when an explicit CLI route leaves that native setting unused. `Mapping evidence` records the verified source evidence or explicit user mapping choice when the resolved ID differs from a requested shared ID. Include alias evidence even when the ID matches. Use `_(none)_` only when neither alias nor mapping evidence applies.
- Keep the Roles block, Codex implementer model, Codex tester model, and Implementer context fields consistent with the records. Preserve the existing session-default and unused markers where those fields apply. An inline override stays inline across later config edits; a newly added shared default cannot replace it.

Validate the list and records before every dispatch, retry, and repair. If neither field is present, use legacy rules for every role. If either field is present, require exact agreement between the list and records. Block records inconsistent with the Roles block or existing model/context fields, as well as missing, extra, duplicate, or orphan entries, including records without a list; a listed role with no record; a record missing any of the five fields; a role outside `implementer`, `tester`, or `reviewer`; or a pinned mode without an exact ID. A missing listed reviewer record must block before dispatch, even if config provides a new default. Preserve the saved choices on every block and do not rewrite them.

A saved record keeps its confirmed choice over later config edits. An unlisted role keeps its legacy host rules, even when config later gains a shared default for that role. Per-step reviewer groups retain their configured precedence for their step. Resume, retry, and repair reuse the saved choices without rewriting configuration. An incompatible host change occurs when the active host cannot execute the recorded role, mode, and resolved ID, or when it would require a different mode or an unverified different ID; block without changing the saved record.

## Codex reviewer model

On Codex, ignore legacy `roles` and state-file reviewer lanes when selecting reviewer models, even if those Claude lane values are malformed. This includes explicit `cli:codex/<model>` values. Only a literal shared request `codex:<model>` selected under **Shared role routing** authorizes shared reviewer routing on Codex. On Claude Code, ignore `codex_reviewer_model` and keep the existing reviewer lane and explicit CLI behavior. The dev-flow Roles-presence gate still applies; this rule changes model selection, not the step-5 ask.

For a step without a higher-precedence active-host `codex_reviewers` group, saved selection, or shared `codex:<model>` request, before every fresh reviewer dispatch, including re-review, resolve this setting for brainstorm red-team, plan review, and step-7 main and focused review. A configured per-step list takes precedence as described in **Per-step reviewer groups**. Standalone Codex review and plan review use the same config read, without a Claude lane ask.

1. Read `.dev-flow/config.json` from the target repo. A missing file or absent key means the session default: omit the native `model` argument. An existing unreadable file, malformed JSON, or a non-object top level is invalid config, not an absent setting.
2. A present `codex_reviewer_model` must be a nonempty string. Reject empty or whitespace-only strings, null, boolean, number, array, and object values. Apply **Native model validation** below; do not trim, translate, or guess model aliases.
3. Pass the validated string as the native subagent `model` parameter. Use fresh isolated context (`fork_turns: "none"` where exposed); read-only judgment and existing report contracts still apply. Follow the current tool's reasoning-effort rules independently; this setting adds no effort option.

**Failure:** invalid config, an authoritative restriction that excludes the requested model, or a native tool that cannot accept a string model parameter → **BLOCKED**, no reviewer dispatch. A dispatch that rejects the exact requested model is also **BLOCKED** after preserving the tool's original reason. Show the key, failure reason, and correction/resume hint, then wait for the user. Never retry on another model, use a Claude lane or CLI driver, or silently substitute the session default. Leave the workflow status in place for resume.

Record a configured model in the role's existing pass/report artifact. Re-resolve before the focused reviewer too; it shares this setting with the main reviewer, not a separate model source. This key never selects implementer or tester models.

## Per-step reviewer groups

Optional `codex_reviewers` and `reviewers` objects in `.dev-flow/config.json` map review steps to ordered reviewer lists:

```json
{
  "codex_reviewers": {
    "red_team": ["gpt-6.1-sol", "glm-5.3:cloud"],
    "plan_review": ["gpt-6.1-sol"],
    "main_review": ["gpt-6.1-sol"],
    "focused_review": ["gpt-6.1-sol", "glm-5.3:cloud"]
  },
  "reviewers": {
    "red_team": ["session", "claude:glm-5-3"],
    "plan_review": ["session"],
    "main_review": ["session"],
    "focused_review": ["session", "claude:glm-5-3"]
  }
}
```

The supported step keys are `red_team`, `plan_review`, `main_review`, and `focused_review`. Select the host before reading these objects: Codex uses `codex_reviewers` and ignores `reviewers`; Claude Code uses `reviewers` and ignores `codex_reviewers`. A configured list overrides that step's prior reviewer selection. An absent step follows its existing host and step source, including state-file picks and standalone asks, except where **Shared role routing** gives a higher-precedence saved selection or literal `codex:<model>` request. On Codex, legacy fallback remains `codex_reviewer_model`, then the session default. On Claude Code, preserve the existing lane syntax and state/config/standalone precedence. An unavailable legacy choice does not block a valid active-host override. Inactive host rules stay unchanged. Legacy implementer and tester lanes keep their host behavior; shared `codex:` requests resolve through **Host capabilities**.

Validate the active-host object before routing. It must be an object with only recognized step keys; each present value must be a nonempty array of valid, nonblank strings with no exact duplicate entries. Empty arrays never skip a required review. Reject malformed JSON, unreadable config, wrong value types, blank strings, duplicate routes, unknown keys, and invalid lanes. Ignore malformed inactive-host reviewer settings. Validate every selected route before dispatch begins, then check availability again before each queued dispatch. Keep exact native model names and apply **Native model validation** and the existing Claude lane resolution rules. An authoritative native restriction, unavailable lane/model, failed dispatch, or missing report blocks without a fallback vote.

## Review batches

A review batch is the complete resolved route list for one step and round. Before dispatch, the orchestrator saves exact spec, plan, or design input bytes under `docs/features/.routing/<feat>/<step>/round-<N>/inputs/`. Code review also pins base and HEAD and saves the complete reviewed diff, including relevant uncommitted changes. Every reviewer receives those same frozen inputs in a fresh independent context and cannot read peer findings before returning. Dispatch concurrently up to available host slots, then queue remaining reviewers; preserve the full configured count and never exceed host concurrency.

Each reviewer and driver uses a unique directory: `docs/features/.routing/<feat>/<step>/round-<N>/reviewer-<I>/`, where reviewer indices start at one. The orchestrator alone writes aggregate reports. Before accepting an aggregate, compare live source inputs and the pinned diff with the frozen batch inputs. Any substantive change invalidates the complete batch. Write generated pass sections only after this acceptance check; recording those results alone does not invalidate the accepted round.

**Read-only native reviewers** on Codex App and Codex CLI return the complete report through their final output without writing files. This overrides compact-return instructions for red-team, plan, main, focused and documentation-only reviews, including standalone runs and retries. Give each reviewer its assigned report path as metadata. The coordinator saves the output verbatim to that path before validation or aggregation. Only then may it summarize the result. Missing or truncated output, a failed save or an invalid report blocks the batch. Preserve read-only permissions.

For CLI reviewer lanes, the external reviewer stays in the read-only sandbox and returns its complete report through output. Its driver captures and saves that report verbatim to the assigned report destination, without judging or summarizing findings. For configured custom reviewer members, load [Custom CLI adapters](custom-cli-adapters.md#custom-review-batches) before any identity check and follow its identify, claim, resume, and recheck contract. Briefs, captured output, and other transient files stay in that reviewer's unique directory. Keep existing implementer and tester writer contracts unchanged.

Use `docs/features/.review/<feat>/batches/<step>/round-<N>/reviewer-<I>.md` for individual reports, with one-based numeric indices and no model names in paths. Standalone mode uses the review skill's existing feature naming convention. Existing single-reviewer destinations remain compatible. Red-team and plan-review aggregates go in their existing pass sections. Main and focused review keep their existing aggregate report destinations and archives. Record each route, index, verdict, findings, reviewed material identity, round, and any adjudication exception.

Every member must return a current valid report. A failed or incomplete batch cannot clear the gate. Preserve valid partial findings without claiming clearance. A dispatch error is never a fallback vote. On resume, first recover any saved pending batch, including one paused at the wait cap. Verify its frozen inputs and selected routes still match, collect reports and completions from the saved handles, and dispatch only members that were still queued. If there is no recoverable batch, or it failed or became stale, use a fresh complete batch and current routing once the blocker is resolved. Do not reuse approvals across rounds or changed materials, and persist batch identity in local reports without adding lifecycle statuses.

Apply each step's existing verdict rules: a red-team FUNDAMENTAL finding blocks; plan review requires every reviewer to pass; R5 aggregates red before yellow, blue, then green. Cap automatic rework loops for `red_team` and `plan_review` at 2 rework rounds (3 dispatch batches total); if any reviewer still blocks after round 2, stop rerunning and present all findings and dissent to the user. Deduplicate displayed findings while preserving author attribution, original verdicts, and dissent. An explicit user adjudication records the user's reason as a visible exception (clearing that finding without forcing another rerun). It does not claim unanimous approval and cannot waive unrelated blockers or dispatch failures.

## Codex implementer model

The optional top-level `codex_implementer_model` setting in `.dev-flow/config.json` applies only when a Codex host is ready to dispatch a native implementation subagent. Choose the host and execution path before interpreting this setting. On Claude Code, ignore the setting—including malformed values—and retain every existing `roles.implementer` lane and external CLI behavior; tester and reviewer routing are unchanged. On Codex, `inline` executes the implementation in the current session, `session` dispatches a native implementation subagent, and an explicit `cli:<tool>/<model>` lane keeps its existing thin-driver behavior. Do not reinterpret `claude:<name>` as a native Codex model: an unsupported host/lane combination blocks with a correction hint.

A saved run choice precedes configuration: the user's confirmed execution choice can override an already configured default—including an unavailable default that is inactive—and the saved selection survives later config edits without changing the config. Record it in the optional `Codex implementer model` state field outside the Roles block; consumers point here for the grammar. For native execution, record the exact selected model or `_(session default)_`. For an explicit inline or CLI choice, record `_(not used — inline)_` or `_(not used — cli)_`. A legacy or missing field denotes an older or unconfirmed run; it never authorizes a silent change to execution mode or model and the run retains its stored mode: retain the state's stored mode, and ask before adopting a configured key. A change to a saved choice requires the user's explicit request.

Validate config JSON/root/schema/type before implementation task work, then validate the active confirmed or saved selection per **Native model validation** below. An unreadable config file, malformed JSON, or a non-object top level is invalid config, not an absent setting. A present `codex_implementer_model` must be a nonempty string that is not whitespace-only; reject any non-string value, including null, boolean, number, array, and object values, plus empty and whitespace-only strings. Do not trim aliases or translate model names. Validate a selected native implementation model before every native implementation dispatch and retry. If the active path is inline or CLI, acknowledge that the native setting is unused and do not reinterpret the lane; an unavailable inactive configured default does not block an active saved or unrelated lane choice.

For native execution, pass the validated string exactly as the native subagent `model` argument. When the user confirms a session default, omit `model`; use fresh isolated context, including `fork_turns: "none"` where the native tool exposes it. Revalidate the authoritative restriction and tool support before every native dispatch and retry, per **Native model validation**. An authoritative restriction, unsupported pinning, invalid config, or a rejected native dispatch produces **BLOCKED** with no fallback; preserve the dispatch error's original reason. Report the setting, cause, and correction/resume hint, then leave the workflow status and task progress honest. Never switch the model, execution mode, lane, or backend silently.

## Codex tester model

On Codex, only when no shared Tester request or saved choice wins, `codex_tester_model` prefills a native `session` tester in the Step 5 combined Roles ask or the standalone test ask. It is independent of `codex_implementer_model`. If the configured Tester lane conflicts, present the native prefill and the configured lane for explicit resolution, as with Implementer. A `claude:<name>` lane is only usable on Claude Code. On Claude Code, ignore the Codex tester key and state field entirely, including malformed values.

In dev-flow, persist the confirmed Tester lane and an optional **Codex tester model** field outside the Roles block. Record the exact native model or `_(session default)_` for `session`, or `_(not used — cli)_` for an explicit CLI lane. An explicit override affects only Tester and survives later config edits. On resume and retry, use the saved choice. A legacy run without this field retains its saved Tester routing until the user explicitly changes it. Standalone test uses the choice confirmed in its own ask.

Validate the config and native model setting types as for Implementer. Use **Native model validation** for the active native Tester selection before every dispatch and retry. Pass the exact selected value as `model`; omit `model` for session default. Use a fresh isolated native subagent for every test gate or retest, including `fork_turns: "none"` where supported. The Tester always runs separately from Implementer, including when both use the same model. For an explicitly confirmed CLI lane, the native setting is unused; preserve the lane. A rejected native dispatch blocks with the original reason and no fallback.

## Implementer context

The Implementer's context lifecycle is a separate pick from the lane and the model — all three are selected in the same combined ask, explained with their trade-offs, and recorded per run. Three values:

| Value | Meaning |
|-------|---------|
| `shared` | one implemented context carries across the task loop — the first task starts a worker, each later task is a follow-up to that same worker |
| `per-task` | the existing default shape — every task gets a fresh, isolated worker with only that task's brief |
| `not-used` | inline — nothing to choose; the loop runs in the orchestrator's session |

Recommendations, presented as trade-offs the user decides — never chosen for the user: when a run pins a lightweight model and later tasks are related to earlier ones, recommend `shared` (context reuse is where the lightweight model needs the most help); when no model difference matters and tasks are tightly coupled, recommend `inline`; when a task needs isolation from earlier conversation state, recommend `per-task`. The orchestrator (step 5, dev-flow mode) or the standalone `## Choose a mode` ask confirms the pick; no new config key, lane, or settings frame exists for it. A saved per-run choice beats any later default and is recorded in the state file's **Implementer context** field; resume and repair read it and never re-ask.

Legacy state: the field missing on an old subagent run keeps `per-task` — that was its actual shape; read-only, never migrated on disk. An unknown field value (anything outside the three above) **stops** — BLOCKED stop-and-ask per the error contract; it is never treated as unselected or defaulted. The existing no-switch rule extends to context: mid-run switching between `shared` and `per-task` requires the user's explicit direction, like a model or lane switch.

**Host capability gate — before `shared` starts.** `shared` requires the host to actually provide same-worker follow-up/resume with the selected model's capabilities; Codex native, Claude native (the Agent tool's session-continuation support, e.g. SendMessage resume), and CLI drivers are each judged by their current tooling — never assumed. A CLI lane re-running the same model per task is a sequence of per-task work, not `shared`. Verify before the dispatch loop starts; a capability gap → **stop-and-ask**, listing the explicit alternatives (`per-task`, `inline`) for the user to choose — never a silent downgrade to the run's other modes.

The existing fresh-context rules (`fork_turns: "none"` and the isolated-brief boundary's history rule) scope to `per-task` and to a new worker's first dispatch; a `shared` follow-up receives the accumulated context by design and is not their subject. No cross-session worker service exists — the worker handle and task scope live in the run's existing execution note, and #107's context rules govern what a dispatch carries.

## Native model validation

Treat a tool's explicit, enforced allowlist or schema enum as authoritative: if it excludes the requested model, stop **BLOCKED** before dispatch. A displayed model-options list is only an example unless the tool identifies it as enforced; absence from that list alone does not establish unavailability. Do not hardcode a model availability list in the plugin. If the native tool accepts a string `model` parameter and no authoritative restriction excludes the exact requested name, pass that name unchanged and attempt dispatch. If the tool cannot accept or pin the requested string, stop **BLOCKED** before dispatch. If dispatch itself rejects the name, stop **BLOCKED**, preserve the original rejection reason, and tell the user how to correct the actual cause. For a provider-not-enabled rejection, explain that the user must enable or configure access for the exact requested provider/model; do not invent credentials or settings or promise availability. After the user's correction or explicit resume, revalidate and retry the unchanged exact selection. Never auto-correct user configuration or retry immediately. Never fall back or substitute another model.

## Availability checks (dispatch-time, fail-closed)

Before dispatching on a lane, verify:

- **Built-in `cli:codex/<model>`:** check `command -v codex`, `codex login status`, and Bash availability.
- **Configured custom CLI:** resolve the absolute executable from configuration and use its verified probe for availability. The adapter key identifies a configuration entry.
- **claude lane:** when resolving via `subagent_type`, the type exists in this session's list; per `## Resolution rule` step 2.
- **Any lane:** Bash/tool dispatch possible at all in the current environment.

Any check failing → BLOCKED stop-and-ask. **Quota exhaustion mid-run** → BLOCKED with resume-later semantics (state stays put; a later resume re-attempts the lane). Never a silent downgrade to another lane.

## Thin-driver flow (cli lane)

The cli lane runs one role's work through an external CLI, driven by a cheap in-session Claude subagent:

1. The dispatching skill spawns one **driver** subagent (claude lane, cheap/standard — it composes and relays, it does not judge content).
2. The driver composes the role's brief + the role's **report contract** — copied **verbatim at runtime** from the skill's own contract section (never paraphrased or remembered) — into the run folder `docs/features/.routing/<feat>/`.
3. The driver runs the CLI via Bash, e.g.: `codex exec --model <model> --sandbox <s> -C <repo> <brief-path>` — sandbox from `## Sandbox map`.
4. The external model reads the brief and does the role's work. Implementers and testers write their existing report artifacts. A reviewer returns its complete report through output; its driver saves that report verbatim to the assigned report destination. Keep existing single-reviewer destinations compatible.
5. The driver reads the report and relays a **per-role payload**, each with exit status, required evidence, and any blockers or decisions needed for the next action. Full logs stay in the local report.
   - **implementer:** status, commits, one-line test summary, concerns, **Execution model**, and the report path — the report itself must contain the RED-phase test output **verbatim** (test-first attribution survives the one-shot invocation).
   - **tester:** green/red verdict, one-line summary, counts, and the report path. The coordinator reads the report before acting on the gate.
   - **reviewer:** verdict, one-line summary, counts, required evidence, and the report path. The full report keeps every finding and the R5 yellow choice (fix-now vs note-in-PR); the coordinator reads it before presenting any decision-relevant finding. The driver transports the report without judging or summarizing it.
   - Missing/stale report file for any role = hard failure → BLOCKED stop-and-ask. For reviewer reports, the driver writes the captured output; the read-only reviewer does not create files.
6. **Commit ownership:** the external model is **prohibited from committing**. The driver scopes the working-tree diff and commits via the `dev-flow:commit` conventions (Conventional Commits, **no AI attribution**) — per-task commits keep their contract regardless of lane.

## Sandbox map

Fixed by role — lane semantics, not a user-tunable parameter. No per-role overrides.

| Role | codex sandbox | Why |
|------|--------------|-----|
| implementer | `workspace-write` | writes code + tests |
| tester | `workspace-write` | runs the suite, writes reports |
| reviewer | `read-only` | judgment only — never edits (step-7 review, brainstorm red-team, plan review pass) |

**Known limitation (record, never work around silently):** `codex exec --sandbox workspace-write` **denies network access by default**. A tester on the cli lane in a repo whose suite needs dependency installs (`npm ci`, `pip install`) hits this: it is a **known BLOCKED with a resume hint** (fix the lane in config, or prepare dependencies first, then re-dispatch) — **never** a false "tests failed" gate signal.

## Before-starting procedures (tester / reviewer skills)

Shared by the `test` and `review` skills' `## Before starting` blocks — the gate outcomes (stop on a missing Roles block, BLOCKED on a malformed lane) stay in-skill; this section holds the two rarely-taken procedures those blocks reference.

- **Crash-recovery exception, explicitly scoped and verified:** if the block is missing and the user **confirms** the run crashed during step 5 before the combined ask completed its write — ask once, write the role's lane line to the state file, proceed, and note the recovery in the report. Never accept an unconditional "it crashed": if the user can't confirm the crash (e.g. they don't remember the step-5 ask at all), treat it as the skipped-ask case — stop and report. This is the only path that asks from the dispatching skill; every other missing-block shape stays a stop.
- **Pre-Roles upgrade mapping (read-only, never migrated on disk):** a state file predating the Roles block maps old fields onto the new lines — old `Implementer mode: inline` → Implementer `inline`; old `subagent` with no model → `session`; old `subagent` + model name → `claude:<name>`; an old `Verifier model` pick → the Tester and Reviewer lines (shared, as it was used). A line malformed under the modern lane grammar is never mapped — BLOCKED stop-and-ask per the error contract below.

## Error contract

All lanes, all roles:

- **Lane unavailable, malformed config entry, auth failure, missing Bash, missing/stale report, unresolvable `claude:<name>`** → **stop-and-ask**: report what failed and what was attempted, wait for the user's instruction. Malformed ≠ unset — a malformed entry is never treated as the default.
- **No silent downgrade anywhere.** Falling back to another lane or to the session default without asking is a contract violation, not resilience.
- **Quota exhaustion mid-run** → BLOCKED with resume-later semantics.
- **404 on a named agent type** (claude lane, resolution step 2) → **BLOCKED** for an implementer or a review-batch member. Preserve the original error. The legacy `general-purpose` fallback remains available only for a single verifier dispatch outside a review batch, with a user-visible report.

## Scope

Select the host and resolve literal `codex:<model>` requests through **Shared role routing** and **Host capabilities**. Legacy unprefixed values retain Claude Code's `roles` lanes. Codex retains its native reviewer, implementer, and tester settings where applicable and supports explicitly selected external lanes for implementers and testers; it still ignores unprefixed reviewer lanes, including explicit `cli:codex/<model>`. This reference owns role routing and built-in CLI dispatch. The selected custom CLI permission, evidence, and recovery contract lives in [Custom CLI adapters](custom-cli-adapters.md).
