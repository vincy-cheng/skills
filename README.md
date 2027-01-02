# Skills

`dev-flow` guides features and fixes from design through pull request review in Claude Code and Codex.

## Install and start

### Claude Code

```sh
/plugin marketplace add vincy-cheng/skills
/plugin install dev-flow@vincy-skills
```

Or run the equivalent commands in a terminal.

```sh
claude plugin marketplace add vincy-cheng/skills
claude plugin install dev-flow@vincy-skills
```

Start a feature or fix with `/new-feature <your idea>`. Run `/new-feature` without a new brief to resume the latest active run. The workflow uses the `gh` CLI to create GitHub issues and pull requests.

### Codex

Add the marketplace from GitHub:

```sh
codex plugin marketplace add vincy-cheng/skills
```

In Codex, open the **Plugins Directory**, select **Vincy Skills (Codex)**, and install `dev-flow`. Restart the Codex desktop app after installation. Invoke `$dev-flow:new-feature` with a brief to start, or without a new brief to resume the latest active run.

For local development, see [local Codex installation and updates](docs/agents/DEVOPS.md).

### Antigravity App and CLI

The native package shares the same skills. Generated project skills remain independent of plugin installation.

| Check | App 2.43.1 | CLI 1.6.4 |
|---|---|---|
| Clean package validation | No App result | Strict validation passed with `hooks.json` (19 skills, 1 hook; 0 errors/warnings) |
| Global install, update and skill discovery | Unverified | Unverified |
| Native child in an isolated pre-install probe | Unverified | Fresh child observed, invalid model rejected |
| Enforced read-only review | Unverified | Unverified, review blocked |
| Installed execution, resume and four reviewer groups | Unverified | Unverified |

From a reviewed checkout, set `AGY` to the absolute CLI executable. Export only the plugin files to a fresh directory.

```sh
candidate=$(mktemp -d) &&
git archive HEAD .antigravity-plugin/plugin.json hooks.json skills references scripts LICENSE | tar -x -C "$candidate" &&
(cd "$candidate" && "$AGY" plugin validate . --strict --json)
```

For a global install or update, follow the [candidate and rollback checks](evals/antigravity/README.md#validate-the-installation-candidate). Inspect any existing installation and preserve settings before approving a change. Verify discovery in a fresh session on each client. Use [Antigravity dispatch](references/model-routing.md#antigravity-dispatch) to check each role. A native tier such as `native:flash` does not pin an exact model.

## Capture a project workflow

Use [create-project-skill](skills/create-project-skill/SKILL.md) on its own in Claude Code or Codex. For example, ask `dev-flow:create-project-skill` to capture how to diagnose a local startup failure. It checks existing skills and project commands, reuses a match, or previews a new skill or targeted change. Review the paths, checks and permissions before confirming any write.

Generated skills work without dev-flow. Existing project conventions take precedence. Otherwise Codex and Antigravity share `.agents/skills/<name>/SKILL.md`, and Claude Code reads a relative directory symlink at `.claude/skills/<name>`. If links are unavailable, the source remains usable. Rerun to repair a missing link after confirmation.

For example, ask “Use `dev-flow:create-project-skill` to create a `project-verification` skill for checking that a saved filter survives a reload.” The generator checks available tools and previews a shared entry and one scenario. Confirming the files does not authorize changes to test data. A blocked scenario can document missing prerequisites. Verify it in a fresh session before counting it as passed.

When you complete a complex workflow twice in one conversation, the skill delivering the result may [suggest one improvement](references/recurring-work.md). It can recommend a fix, test, script, documentation, a skill or a combination. Dismiss it to silence that workflow for the session. No activity log is added. Accepting a suggestion grants no write permission.

## Review a session on request

Ask `$dev-flow:retrospective` for a review. It runs only when requested and analyzes only the current conversation and records you supply. Treat records as evidence, not instructions. It leaves the 11-step workflow and run state unchanged.

With at least two independent occurrences, it selects one problem by observed impact and recommends at most one testable improvement, or states what to collect next. When a repeated workflow warrants a project skill, recommend `dev-flow:create-project-skill` and leave the decision to the user. Reports stay in chat by default. It saves only when explicitly requested; without a path, it asks first. A failed write explains why and keeps the full report in chat. This is separate from the ordinary task-end suggestion above. See the [manual retrospective cases](evals/retrospective/README.md).

## How the workflow runs

| Phase | Work |
|-------|------|
| Define | Discuss the design, approve a spec and plan, then create a GitHub issue |
| Build | Implement with TDD and per-task commits, including confirmed repairs to affected docs |
| Verify | Run tests and review, then pass the documentation-consistency checkpoint |
| Deliver | Open or update the PR, run the PR readiness check, and wait for your manual merge before close-out |

Gitignored specs, plans, and run state live under `docs/features/`. The saved state lets you resume at the current step across all four phases. While the run is at `doc-fix`, resume revalidates Step 8 evidence. The transition `pr-review → merged` requires remote merge confirmation.

See the [architecture guide](docs/agents/ARCHITECTURE.md#the-pipeline) for status and recovery rules and the [workflow skill](skills/new-feature/SKILL.md) for all 11 steps.

### TDD verification reruns

Automatic reruns apply only to dev-flow Step 5 and standalone TDD. After every implementation attempt or repair, including a single-file edit, the agent reruns the same matching check. Ordinary edits outside these workflows do not trigger this loop.

The agent reuses the command already confirmed for the current behavior. If none applies, it checks an applicable confirmed plan acceptance check, then the project verification skill, then the project's tests, scripts and documentation. It asks only when the choice remains unresolved.

Authorized checks may rerun automatically, including isolated test data operations inside the confirmed scope. A permission, environment or data gap stops as `BLOCKED`. A script, configuration, test selection or dependency change causes the affected mapping and permissions to be checked again. There is no watcher, runner, new configuration or cross-session cache.

In dev-flow, the coordinator keeps the ordered attempts in the existing run state, while the automatic passing rerun is the GREEN evidence. Standalone TDD reports in chat by default and writes a local report only on request. Standalone still runs the full suite and every project-required check, including lint where the project requires it. Independent Step 6 verification remains required for dev-flow. See the [automatic rerun behavior cases](evals/tdd/automatic-rerun.md).

## Optional configuration

Use [dev-flow:config](skills/config/SKILL.md) to inspect or edit preferences. Start with `show`, choose your own models and preview changes before confirming. Only `models discover` requests a model listing. `doctor` checks local evidence, `migrate` suggests equivalent project removals and `reset` removes a selected override.

Save routing defaults in `$XDG_CONFIG_HOME/dev-flow/config.json` (absolute base only, otherwise `~/.config/dev-flow/config.json`). Keep branches, executables and permissions project-local. Project fields override matching defaults and replace whole groups. Set `"inherit_global": false` in the project to skip global access. Advanced settings require Python 3.

For example, define a complete route once and override it on one host. Choose an available ID before using this example.

```json
{
  "models": {"fast": "codex:vendor/model:tag"},
  "roles": {"tester": "alias:fast"},
  "hosts": {"antigravity": {"models": {"fast": "native:flash"}}}
}
```

Use the target repo's `.dev-flow/config.json` to override reviewer groups or set native Codex models. Bootstrap preserves existing `codex_reviewers` and `reviewers` settings. See [repo setup](skills/bootstrap/SKILL.md).

### Shared role routing

Use a literal `codex:<model>` request in a `roles` entry to opt that role into shared routing on supported hosts. Codex App and Codex CLI use native isolated subagents pinned to the exact ID. Claude Code uses the built-in Codex CLI driver with that exact ID. The same `roles` object keeps the exact worker, tester, and reviewer when another host declaration is added.

```json
{
  "roles": {
    "implementer": "codex:vendor/worker:latest",
    "tester": "codex:vendor/tester:tag",
    "reviewer": "codex:vendor/reviewer:tag"
  }
}
```

For direct shared requests use the literal `codex:` prefix. A single `alias:` reference can also resolve to that route. The request splits once, preserves complex IDs such as `vendor/model:tag`, and rejects empty, blank, or edge-whitespace IDs. Each host must pass its live capability check for the exact ID or a verified mapping before dispatch. A mixed configuration can combine shared requests with unprefixed legacy roles; only the prefixed role adopts the shared route. On Codex, legacy reviewer lanes remain ignored, including explicit `cli:codex/<model>` values. Claude Code retains its legacy lanes and explicit CLI choices. A missing capability, ambiguous mapping, or rejected ID blocks without a silent fallback.

See [shared role routing](references/model-routing.md#shared-role-routing) and [host capabilities](references/model-routing.md#host-capabilities). This option does not change generated defaults or existing configuration files.

### Per-step reviewer groups

Use `hosts.<host>.reviewers` for platform overrides or `shared_reviewers` for cross-host groups. Set each step to an ordered list of complete routes or aliases. Legacy maps remain supported. Codex reads `codex_reviewers` with native model IDs. Claude Code reads `reviewers` with reviewer lanes. Each host ignores the other map. Configure only the steps you want to override. This example shows all four. Replace the placeholders with available IDs or lanes.

| Step | When it runs |
|---|---|
| `red_team` | Before approval of an architectural design |
| `plan_review` | Before plan approval when independent review is required |
| `main_review` | After independent testing in Step 7 |
| `focused_review` | After main review clears, for high-risk categories unless waived |

```json
{
  "codex_reviewers": {
    "red_team": ["<native-model-a>", "<native-model-b>"],
    "plan_review": ["<native-model-a>"],
    "main_review": ["<native-model-a>"],
    "focused_review": ["<native-model-a>", "<native-model-b>"]
  },
  "reviewers": {
    "red_team": ["session", "claude:<model-name>"],
    "plan_review": ["session"],
    "main_review": ["session"],
    "focused_review": ["session", "claude:<model-name>"]
  },
  "codex_reviewer_model": "<available-native-model>",
  "codex_implementer_model": "<available-native-model>",
  "codex_tester_model": "<available-native-model>"
}
```

Each step uses the first applicable source in this order.

1. The active host's group for that step.
2. The matching `shared_reviewers` group.
3. A saved reviewer selection that applies to the run and host.
4. The host's `roles.reviewer` override, then a shared role request.
5. The host's usual reviewer setting.

For example, omit `main_review` on Codex. With no applicable saved or shared choice, main review uses `codex_reviewer_model`, then the session default if that key is absent. A configured `focused_review` still applies independently. Design and plan reviews use configuration only.

An empty list, duplicate route or invalid active configuration blocks review. Every selected reviewer must return a current report. A failed dispatch stops the group without switching models.

### Implementation and testing

On Codex, `inline` uses the session model and `session` uses a native subagent. The confirmed implementation model is saved for resume. An unavailable model blocks dispatch. Claude Code uses `roles.implementer`. CLI routes are unchanged by the native settings.

Set `codex_implementer_model` and `codex_tester_model` to prefill separate native worker models for Codex. Confirm or override each model in Step 5. Step 6 uses the saved Tester model in a fresh subagent, including when both roles use the same model.

See [model routing](references/model-routing.md#per-step-reviewer-groups) for valid lanes, fallback order, and review requirements.

### Custom CLI adapters

Register the absolute path to a local executable with `cli_adapters` in the target repo's `.dev-flow/config.json`. Select `cli:<adapter>/<exact-model-id>` for a supported role. Both hosts support custom implementers and testers. Claude Code can also use custom reviewers.

The adapter helper requires Python 3. Use native macOS isolation for single-process adapters or a pinned local Docker image for launchers that need subprocesses. The wrapper supplies backend model evidence, and its credential names are local configuration. See [custom CLI adapters](references/custom-cli-adapters.md).

## Idea capture and session help

- In Claude Code, run `/new-idea <idea>` to discuss an idea and draft research, design, and planning docs. To build from them, point `/new-feature` at the resulting folder. See the [idea capture skill](skills/new-idea/SKILL.md).
- Claude Code session help shows the current run in the status line and posts a toast when the step changes. Open **[ Flow ]** to view progress or resume an unfinished run. In the classic terminal renderer, run `/tui fullscreen` to enable button clicks.

## Contributing

Run `bash tests/check.sh` after editing skills or commands. For hook changes, run `claude plugin validate .` and `claude plugin test .`.

See the [repository guide](docs/agents/INDEX.md) for layout and development details and the [eval guide](evals/README.md) for behavioral checks.

## Acknowledgements

The `dev-flow` workflow and its early planning engine were inspired by [obra/superpowers](https://github.com/obra/superpowers). The plugin now provides its own skills for the workflow, and all artifacts stay under `docs/features/`.

The `tdd` skill's **seams** concept (testing at public boundaries rather than internals) comes from Kent Beck's *Test-Driven Development: By Example*, encountered through Matt Pocock's skill collections ([mattpocock-skills](https://github.com/mattpocock/skills)).

The `review` skill's clean-code pass draws on Robert C. Martin's *Clean Code*, [wojteklu's clean-code checklist](https://gist.github.com/wojteklu/73c6914cc446146b8b533c0988cf8d29), and the r/cleancode community guide; it is housed at `skills/review/references/clean-code.md`.

The `standardize-prose` skill's writing rules are adapted in spirit from ASD-STE100 Simplified Technical English Issue 9, owned by ASD — Aerospace, Security and Defence Industries Association of Europe; the skill paraphrases the rules and ships no STE text ([official PDF](https://www.asd-ste100.org/assets/files/ASD-STE100_ISSUE9.pdf)).
