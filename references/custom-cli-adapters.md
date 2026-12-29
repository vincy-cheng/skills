# Custom CLI adapters

Custom CLI adapters let a role use a local executable for a selected `cli:<adapter>/<exact-model-id>` route. The adapter must accept the model from the route, pass it as the effective backend model, and report the model the backend observed for that invocation. A shell alias that presets a model must not replace the requested route model.

Codex-hosted dev-flow implementer and tester roles can use a custom adapter route. Native Codex reviewer and model selection stay on the native Codex path. Built-in `cli:codex/<model>` routes remain unchanged.

Run only after a configured custom `cli:<tool>/<model>` lane is selected. `references/model-routing.md` owns route selection and built-in CLI dispatch. This file owns the selected route's attempt, dispatch, result review, and custom reviewer identity details. If this file is missing or unreadable, stop and keep the selected route.

On Antigravity, require an explicit custom route and verify the active
surface against [Antigravity dispatch](model-routing.md#antigravity-dispatch).
A global alias cannot supply a local executable or approve data transfer.
Use the same attempt, permission and backend identity checks below.
Block if the active surface cannot enforce them.

## Local configuration

Add an absolute executable path to `.dev-flow/config.json`:

```json
{
  "cli_adapters": {
    "gateway": "/absolute/path/to/gateway-wrapper"
  },
  "cli_adapter_settings": {
    "gateway": {
      "environment": [],
      "credentials": ["GATEWAY_TOKEN"],
      "forbidden_environment": [],
      "files": ["/absolute/path/to/backend-adapter.py", "/absolute/path/to/backend-cli"]
    }
  }
}
```

The resolver command is `python3 scripts/custom-cli-adapter.py resolve --config PATH --lane LANE`.

For `cli:local/vendor/model/v2`, the resolver returns the canonical executable path, its SHA-256 digest, adapter name, and exact model ID `vendor/model/v2`. It splits the lane at the first slash and passes values as structured arguments; it does not evaluate a command string. Each configured value must be an absolute executable path, and only the selected entry is checked. Inactive lanes, including `cli:codex/<model>`, return `no-custom-adapter` without reading custom config. The built-in Codex driver keeps its original route. An invalid active custom route exits nonzero, reports the original route, and tells the user to correct `cli_adapters`. Missing config, invalid JSON or schema, an unknown adapter, and an invalid executable all block the route. `codex` is reserved; a same-name config entry cannot override it.

The bridge invokes the executable in two stages, `probe` and `run`. Both use the role's enforced mode and exact selected model. The wrapper returns backend metadata through a separate pipe, and `run` must match a private probe receipt that pins the executable and effective non-secret settings. The driver blocks when it cannot verify the OS sandbox, the observed model, the permission mode, the settings identity, or the backend exit status. It keeps launcher credentials out of evidence and uses only declared environment names.

Each adapter used for `probe` or `run` must explicitly declare `environment`, `credentials`, `forbidden_environment`, and `files` in its `cli_adapter_settings` entry. Each value is a list and may be empty. These lists identify non-secret environment settings, opaque credential variable names, environment names that must be absent, and files that affect routing. For example, a local credential name may be `GATEWAY_TOKEN`. Credential values pass to the launcher but are never logged, serialized, or hashed into evidence. Non-secret setting values and declared file contents contribute SHA-256 identities. The helper gives the launcher a clean environment. It reserves `PATH`, `HOME`, `TMPDIR`, and `LANG` for its fixed process settings and rejects those names in `environment` and `credentials`. It rejects a present disabled override before launch.

The configured executable is invoked directly with an argument vector. The helper does not parse a shell command string. It sends these arguments:

```text
probe --model MODEL --repo REPO --sandbox MODE --role ROLE \
  --metadata-fd N --settings-sha256 DIGEST --write-path PATH --report PATH

run --model MODEL --repo REPO --sandbox MODE --role ROLE \
  --metadata-fd N --settings-sha256 DIGEST --brief PATH \
  --write-path PATH --report PATH
```

`probe` and `run` use the same role mode. The driver derives that mode from the role. Implementers and testers use `workspace-write` with their exact authorized task paths. Only their `run` stage can publish a worker report. A reviewer uses `read-only` and returns its full report on stdout for the controller to save verbatim. An authorized new task file needs an existing canonical parent and an absent exact leaf.

## Execution isolation

The default macOS runtime uses `sandbox-exec` and checks that both fork and spawn are denied before it accepts work. The launcher can call a backend API in-process or replace itself with another executable. Use a container for a launcher that needs to start subprocesses, including a backend CLI that runs Git or tests.

To opt in, add `"container_image": "sha256:<64 hexadecimal characters>"` to that adapter's settings. Use the image ID from `docker image inspect --format '{{.Id}}' IMAGE`. The image must exist on a local Docker Linux engine reached through a Unix socket. It needs Python 3, a Linux-compatible launcher, and the launcher dependencies. The driver mounts a private checkout copy, the launcher, and the brief. Package other launcher files in the pinned image. The controller's live checkout, configuration, state, and Docker socket stay outside the container. Probe and reviewer mounts are read-only. A workspace-write run can edit the private copy. The probe pins the Docker executable, local socket, and engine identity for the run. The controller verifies termination by the recorded container and engine identities. After the run passes metadata checks, it imports the authorized task files with their Git executable bit and the worker report. Container paths differ from host paths, so use the supplied arguments. If a write-enabled run fails after the controller verifies termination, check `docker-recovery/changes.json` beside the probe receipt. The controller preserves authorized changed file bytes as private data and saves any regular worker report there. Review those copies before retrying. If the manifest lists changes, the retry requires its recorded SHA-256 digest after reconciliation. The helper keeps these copies outside the live checkout. If it cannot finish saving them, it keeps the attempt pending. Settle the original stage to recover the private copy before retrying.

Run the coordinator helper from a trusted installation. A task that edits the helper or its container entry needs a separate installation, since the active runtime files are excluded from worker write scope.

For the driver run, use `--input-path` for each required repository-local spec, plan, or frozen review batch input. The Docker driver mounts a private copy of each input read-only at its repository-relative path. Keep the same paths in the brief on both runtimes. Native reviewers can read their assigned inputs and brief. Peer reports under the workflow's routing and review directories are private.

Before automatic Git operations, the controller checks for settings that can execute commands. An active external filter, filesystem monitor, executable commit or index hook, or configured commit signing blocks the affected operation. Configured filters unused by the involved paths can remain installed. Automatic task commits require an attached local branch. The helper builds the commit tree from verified Git entries in a temporary index and updates the captured branch only if its previous object ID still matches. It disables automatic maintenance and garbage collection for its Git commands.

Fixtures, launcher scratch, private receipts, profile files, and reports stay under the target checkout's canonical gitignored `docs/features/.routing/` tree, resolved from `--repo`. The helper installation path is never used as the scratch root. A symlinked routing root is rejected; the root must be controller-owned and not group/world-writable, while per-invocation, receipt, and report directories are private. Both stages receive an isolated runtime temp directory. The controller receipt and routing parent stay outside writable paths.

The driver supplies the metadata channel as a pipe and passes its descriptor number (`N`) to the trusted wrapper. The wrapper keeps this channel for its own report and closes it for the backend child. Do not give the backend process the metadata descriptor. The wrapper must write one JSON object and close the channel. Schema version 1 is:

```json
{
  "schema_version": 1,
  "observed_model_id": "vendor/model/revision",
  "model_id_source": "backend-response",
  "backend_id": "configured-backend",
  "role": "implementer",
  "permission_mode": "workspace-write",
  "settings_sha256": "<digest passed to the wrapper>"
}
```

`schema_version` must be the JSON integer `1`. `model_id_source` must be `backend-response` or `backend-event`. The wrapper must set it only when it reads the observed ID from an authoritative structured backend response or backend event. `backend_id` must identify that source. The fixture uses `backend_id: "fixture-recorder"`; this is stand-in evidence, not a real backend result. For a real adapter, read the model field from the backend's documented response or event stream. Never copy the requested model into the observed field.

The driver accepts metadata only when the observed model ID, source kind, backend ID, role, enforced permission mode, and settings digest match the current invocation. It stores a private probe receipt under the protected routing directory. `run` compares the executable, effective settings, role, mode, and paths with the receipt. Both stages check the executable, route configuration, and complete effective settings again after sandbox verification, immediately before starting the adapter. A stale receipt, changed executable or settings, missing or malformed metadata, missing or invalid source, mismatched model or mode, nonzero backend exit, or unavailable sandbox blocks the route. A warning on stderr does not fail an invocation that exits successfully and returns matching metadata.

`run` sends backend role output to stdout, diagnostics and warnings to stderr, and model metadata through the private pipe. The helper preserves captured output on its original channels when it rejects metadata, times out, or terminates a lingering child. Only a successful run with verified metadata can produce an accepted report. The helper propagates a nonzero backend exit status. Probe output goes to stderr, and a successful probe writes a small receipt summary to stdout. No credential values appear in receipts or diagnostics.

## Wrapper example

The shell entry point supplies the fixed backend path and forwards the driver's argument vector. In this example, the delegated adapter program implements the interface above and accepts a private `--backend` option for the backend executable it will launch. The metadata descriptor number can vary between invocations.

```sh
#!/bin/sh
set -eu
exec python3 /absolute/path/to/backend-adapter.py --backend /absolute/path/to/backend-cli "$@"
```

The adapter program must parse `--metadata-fd N`, pass the exact lane model to the backend, and close extra descriptors in the backend child. For example, Python's `subprocess.run(backend_argv, close_fds=True)` keeps the metadata pipe out of the backend process. After the backend returns, read the observed model ID from its documented response or event field and write JSON to the descriptor with `os.write(metadata_fd, json_bytes)`. Set `model_id_source` to `backend-response` or `backend-event`, and include a non-secret backend ID. Never copy the requested model into the observed field.

This example starts a backend subprocess and requires the container runtime with those executable paths present in the image. Keep the adapter executable and backend arguments fixed. List host files that affect routing in `files` so a change between probe and run invalidates the receipt. Declare non-secret settings, credential variable names, and disabled overrides in local config. Do not use `eval` or let an ambient model or sandbox variable override the lane.

## OmniRoute connection guide

OmniRoute can provide a gateway for a compatible CLI. Follow its [Claude Code configuration guide](https://github.com/cheaper-inference/OmniRoute/blob/release/v3.8.55/docs/guides/CLAUDE-CODE-CONFIGURATION.md) and [CLI integrations guide](https://github.com/cheaper-inference/OmniRoute/wiki/CLI-Integrations) to configure the local connection. For Claude Code, use the gateway root URL without a `/v1` suffix and keep the token in the local process environment. Select the exact model ID enabled by that gateway.

Gateway setup only connects the backend. It does not implement this adapter interface. The configured wrapper must still forward the exact lane model and verify the backend-reported model for both probe and run. Do not invoke a user shell alias as a command string. If an alias presets a model, the wrapper must override that default with the route's model and verify the observed result.

## Durable custom CLI attempt interface

The coordinator claims one role work item before launch. This captures the repository head and the exact authorized write paths, including each path's absence or content, Git index entry, and status. Use the saved route on every resume:

```sh
python3 scripts/custom-cli-adapter.py claim \
  --config REPO/.dev-flow/config.json --repo REPO \
  --role implementer --work-item TASK-ID \
  --lane 'cli:adapter/exact-model-id' --write-path REPO/TASK-FILE
```

The command creates a per-work-item lock under `docs/features/.routing/locks/`, the current claim at `docs/features/.routing/claims/<role>/<work-item>.json`, and a private attempt directory at `docs/features/.routing/attempts/<claim-id>/`. It captures Git HEAD and each exact write path's presence, content digest, index entry, and status under the lock. A live or pending claim blocks another claim for the same role and work item. Retry a terminal `failed` claim only after the user authorizes it and the write scope is reconciled. Use `claim --retry-claim CLAIM-ID` with the same work item and route. If a failed Docker run saved changed files, inspect the private recovery manifest and the files it lists. After reconciliation, also pass `--reconciled-recovery SHA256` with the manifest digest recorded in the failed claim. Other terminal dispositions stop that work item. Reviewer claims omit `--write-path`; implementation and test claims list every exact writable task path.

Each probe and run stage gets a separate, single-use authorization. Authorize the stage before starting its `driver` process:

```sh
python3 scripts/custom-cli-adapter.py authorize-stage \
  --repo REPO --role implementer --work-item TASK-ID \
  --claim-id CLAIM-ID --stage probe
```

Start the driver with the same claim, route, settings, role, sandbox, report, receipt, and write paths. Create a private `dev-flow-report-*` directory inside the attempt for the role output. `--stage` selects the fixed `probe` or `run` operation. A run also takes `--brief`. The driver prints a waiting record with its process ID on stderr, then waits at the launch barrier. The coordinator must persist that handle before it binds and releases the driver:

```sh
python3 scripts/custom-cli-adapter.py driver \
  --config REPO/.dev-flow/config.json --lane 'cli:adapter/exact-model-id' \
  --repo REPO --role implementer --sandbox workspace-write \
  --report ATTEMPT-DIR/dev-flow-report-worker/worker-report.md \
  --receipt ATTEMPT-DIR/probe-receipt.json \
  --claim-id CLAIM-ID --work-item TASK-ID --stage probe \
  --authorization-id AUTH-ID --write-path REPO/TASK-FILE
```

```sh
python3 scripts/custom-cli-adapter.py bind-driver \
  --repo REPO --role implementer --work-item TASK-ID \
  --claim-id CLAIM-ID --stage probe --authorization-id AUTH-ID --handle PID
python3 scripts/custom-cli-adapter.py release-driver \
  --repo REPO --role implementer --work-item TASK-ID \
  --claim-id CLAIM-ID --stage probe --authorization-id AUTH-ID --handle PID
```

The driver consumes its authorization under the work-item lock before it starts the adapter. It records the native process identity and verified single-process policy after launch, or records the container and local engine identities before starting that container. Direct `probe` and `run` calls fail. The driver checks that HEAD, route, executable and configuration, role, repository, and exact write scope still match the claim. It checks each file's content, absence, Git index entry, and status before launch. Probe must leave that scope unchanged before the coordinator authorizes `run`. A successful run records the authorized write scope and the actual report identity. Report or baseline validation failure still leaves terminal failure evidence when the driver can verify execution has ended. A consumed or stale authorization cannot start another wrapper.

On interruption, use the original stage authorization to try `settle-stage`. A native stage requires the recorded single-process policy and confirmed absence of its driver and adapter. A container stage requires the recorded engine, container and an absent driver. The controller stops the exact recorded container if it is running. If the driver ended before starting it, the controller removes that unstarted container. It verifies the result before settlement. A write-enabled Docker run keeps its private staging while completion is pending. Settlement preserves its changed authorized files before it records a retryable failure. Missing or unverifiable isolation evidence leaves the claim pending.

```sh
python3 scripts/custom-cli-adapter.py settle-stage \
  --repo REPO --role implementer --work-item TASK-ID \
  --claim-id CLAIM-ID --stage run --authorization-id AUTH-ID
```

After the coordinator reviews the role report and outcome, write `finalization-intent.json` in the attempt directory. Schema v1 includes `claim_id`, `role`, `work_item`, `route`, `repo`, `expected_head`, `outcome`, `report` (`source`, `sha256`), `checkpoint` (`path`, `expected_sha256`, `content`, or null for standalone work), and `commit` (`enabled`, `message`, `paths`, with `path` and `sha256` for each entry). For a completed run with a validated report, use `accepted`, `worker_failed`, `needs_context`, or `rejected` according to the role's judgment. Use `failed` for a launch, transport, permission, identity, or evidence failure. A controller diagnostic in the attempt directory can supply the report for `failed`. Only an accepted implementer result can enable a commit. A checkpoint path must identify an existing workflow state file under `docs/features/.feature-states/`. Commit paths must match their reviewed content digests and have a clean claim baseline or a verified coordinator documentation authorization.

Apply or resume that same intent with one command:

```sh
python3 scripts/custom-cli-adapter.py finalize --intent ATTEMPT-DIR/finalization-intent.json
```

The command takes the work-item lock and verifies the report and expected checkpoint before recording pending intent. All worker outcomes require a completed run with the same report and current write-scope evidence. Under the same lock, it cancels any unused stage authorization, commits only the exact approved task paths when authorized, promotes the report, updates the workflow checkpoint, and records a terminal disposition. It builds the commit from the verified Git entries and preserves unrelated staged changes. It verifies the reviewed working-tree bytes and executable bit. Before staging, it records the expected Git entry for each approved path, including the Git mode and blob identity after content normalization. Both the index and committed tree must match those entries. Resuming the same intent recovers a matching commit or checkpoint without another launch or commit. If the observed effects do not match the intent, the claim remains pending.

`session` is the claude lane's unpinned shorthand, not a separate lane. Tester/reviewer are separate picks — pre-filled identically at the combined ask, each line independently overridable by the user in that same turn.

## Custom CLI dispatch

Resolve the active host and role route first. Follow **Thin-driver flow** for `cli:codex/<model>`. For a selected `cli:<tool>/<model>` with a different tool name, use [Durable custom CLI attempt interface](#durable-custom-cli-attempt-interface).

| Host | Roles that can select a custom route |
|------|--------------------------------------|
| Claude Code | Implementer, tester, and reviewers for red-team, plan, main, focused, and the Step 8 documentation supplement |
| Codex | Implementer and tester. Reviewer selection stays native Codex. |

Use a fresh isolated driver for the selected host. On Claude Code, use the session driver. On Codex, use a session-default native driver. The driver carries the role's verbatim report contract and the complete output style for that isolated driver. It relays only the role's compact return fields and report path without judging or summarizing the report. Reuse an already delivered style copy only when delivery, context, and version are still certain; if any changed, was lost, or is unclear, reload and pass it again. Confirm the host can start a local process, read its waiting record, and let the coordinator bind and release that same process. A custom implementer is one-shot. Reject a saved `shared` context before launching and retain the user's pick.

1. Resolve the helper at `scripts/custom-cli-adapter.py` relative to the installed plugin root. Use a compatible Python 3 interpreter. Verify the configured execution boundary before dispatch. The default native runtime uses macOS `sandbox-exec` and denies process creation. An adapter that needs subprocesses can opt into the [pinned Docker runtime](#execution-isolation). If the host cannot establish its configured boundary, report the original blocker and keep the gate pending.
2. Pin the repository, role, saved route, current options and exact write paths. Give each task, gate attempt, or review member its own stable work item. Use the target checkout's ignored routing directory. Reuse its current claim on resume. Create a new one only when its prior disposition permits it.
3. Run the probe and role stages through the helper. For each stage, capture the waiting driver handle, use `bind-driver` to persist it, then use `release-driver`. Wait for the same process to finish. Keep the sandbox and scope fixed. Implementers get their authorized task files and report. Testers get the assigned report and any explicitly authorized workspace files. Reviewers return the full report on stdout, which the helper saves verbatim. Pass each role-required local spec, plan, or frozen review input as a separate `driver --input-path` on the run stage. Refer to those files by their repository-relative paths in the brief so both runtimes can open them.
4. The coordinator applies the role's existing judgment to the report. For an implementer, [review the pending task changes](#review-a-custom-implementer-result) before supplying the approved intent. Only an authorized implementer intent may commit. Use `finalize --intent` for first publication and interrupted recovery. For an in-flow run, supply the existing state file and the approved checkpoint content. The orchestrator still owns Goal status changes and index mirroring. For a standalone role with no state file, use a null checkpoint. Read the terminal disposition and use its accepted report as the source for the role's established report destination. Reuse a matching destination. Preserve a conflicting report for reconciliation.
5. Preserve the selected route, evidence and changed files on failure. A missing tool, permission, exact model match or valid report blocks the selected route without fallback. Try `settle-stage` for an interrupted consumed launch with recorded process identity. Only an explicitly authorized and reconciled `failed` disposition allows a new attempt of the same work item and route. A completed worker's failure, context request, or rejection stops that work item.

### Review a custom implementer result

Before finalization, use the active claim and completed run to review the authorized working-tree changes. The helper disables Git replacement refs when it records the claim and verifies the commit.

1. Verify HEAD equals the claim's `head_sha`. Match each authorized path in the claim's `write_paths` with its `stages.run.post_baseline` entry. Compare file presence, content digest and executable mode. Confirm the live files match the run evidence and each `index_entry` still matches the claim.
2. Read each changed file directly. For a previously tracked file, compare it with the blob recorded in its baseline `committed_entry`. Read that exact blob with `git --no-pager --no-replace-objects cat-file blob <object-id>`. Read authorized new files in full. Review executable-mode changes even when the file bytes match.
3. Apply the task's review criteria before writing the finalization intent. List only the exact reviewed paths and digests in the commit intent. Use paths that were clean at claim time or use the coordinator documentation authorization below. If the evidence differs from the live checkout or the result cannot be reviewed, keep acceptance pending and reconcile it. If the task review rejects a completed result, finalize it as `rejected` under the one-shot contract.

If the in-flow documentation review finds an edit, keep the same claim. After the user confirms the proposed edits and before applying them, run `authorize-documentation --repo REPO --work-item TASK-ID --claim-id CLAIM-ID --path DOC-PATH` through the helper. Repeat `--path` for each confirmed file. For paths outside the worker's scope, the helper requires a clean baseline at authorization. For paths in scope, it requires the recorded worker result. Apply and verify the confirmed edits, then include their exact paths and reviewed SHA-256 digests in the same commit intent. The authorization belongs to the coordinator and does not extend the worker's permissions.

## Custom review batches

Before the first dispatch in a batch that includes custom CLI reviewers, run the helper's `identify --config REPO/.dev-flow/config.json --lane 'cli:adapter/exact-model-id'` for each custom route from the same local environment used for execution. Save its exact route and `identity_sha256` by member index alongside the batch's frozen inputs. The identity covers the canonical executable path and content, selected route configuration, declared non-secret environment and files, and fixed runtime policy. Credential values are excluded. Pass that member's saved digest to `claim --expected-identity SHA256` for every custom reviewer claim. The helper checks it both when claiming and when starting each stage.

On resume, before dispatching a queued member, and before accepting the aggregate, recheck every custom member with `identify --expected-identity SHA256` and its saved route. Verify that each completed custom member's claim carries the frozen digest for its index and binds the expected report. A missing digest, changed identity, or failed recheck invalidates the whole incomplete round. Preserve the old reports and handles for diagnosis and reconciliation. Once the old attempts are settled, a fresh round takes fresh identities and attempts on the saved routes.
