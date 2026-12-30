# Dev-ops

Local developer workflow for this plugin repo. There is no build step or linter. The test suite is `bash tests/check.sh`. It combines Bash consistency checks and Python subprocess tests. Verification also includes a read-through.

## Setup

No dependencies to install. To use the plugin (separate from editing it):

- **Claude Code:** `/plugin install dev-flow@vincy-skills` (after `/plugin marketplace add vincy-cheng/skills`), or `claude plugin install https://github.com/vincy-cheng/skills.git`. Run `/new-feature` for the orchestrator.
- **Codex:** run `codex plugin marketplace add vincy-cheng/skills` (no clone needed), restart Codex, then open the Plugins Directory, select **Vincy Skills (Codex)**, and install `dev-flow`. Use `$dev-flow:new-feature` to start or resume the workflow. From a local checkout instead: `codex plugin marketplace add .` from the repository root; after local changes, run `codex plugin marketplace upgrade vincy-skills` and restart Codex.

- **Antigravity:** follow the [clean export](../../README.md#antigravity-app-and-cli). Run `"$AGY" plugin validate . --strict --json` from the candidate root. Verify all skill references, the resolver, and root `hooks.json` are present (with other hosts' `hooks/` excluded). Keep install and update separate from validation. Record [App and CLI evidence](../../evals/antigravity/README.md) independently.

All packages share the same standalone skills and require no other plugin. Run `python3 -B tests/test_config_resolver.py` for focused routing and migration checks.

## Verify a changed skill in Codex

If the current session uses the Marketplace installation, editing a skill in this checkout leaves that session on the installed version. Invoking the skill again can exercise the same installed instructions. This makes a successful run ambiguous unless you can identify the loaded source.

For a source-based scenario, load the candidate `SKILL.md` explicitly and record its path and revision with the result. For an installed-plugin check, load the candidate through the local installation path above, restart Codex, and confirm which version the new session uses. Record installed behavior as unverified until a check confirms that source.

What was ruled out: a successful run in the current session is not evidence for the edited skill, because that session still reads the installed copy. The trade-off: a source-based scenario is quick and repeatable, but it does not show how the installed plugin behaves.

Open follow-up: behavior with the candidate installed in Codex is still unverified after PR #128. No open issue tracks it. The limitation is recorded in the local run state `docs/features/.feature-states/agent-docs-guidance.state.md` (not committed).

## Shared role routing

Active-host resolution for literal `codex:<model>` requests lives in [model routing](../../references/model-routing.md#shared-role-routing). Revalidate the tool, role, requested ID, isolation, and permissions before every dispatch, retry, and repair, including any saved role records and host capabilities. Codex passes the exact ID as its native model string. Claude Code passes it as one literal CLI argument without shell expansion. An enforced allowlist or schema remains authoritative, while an example options list does not exclude a model. On failure, preserve the original reason and corrective action and never substitute another provider, mode, or model. `bash tests/check.sh` enforces the shared-route consumer and identity contracts with the rest of the suite.

## Workflow phases

The user-facing workflow has four phases: **define** (brainstorm, spec, plan, issue), **build** (TDD execution and known documentation), **verify** (test, review, and the required documentation-consistency checkpoint), and **deliver** (pull request readiness, manual merge, and close-out). The define handoff reuses Step 2's current viability check for unchanged material; changed or resumed material returns through Step 2 validation. At Step 8, only complete matching independent `consistent` evidence or justified `N/A` advances. Matching drift needs user-confirmed repair and a full execute/test/review loop; stale identity or verification requires full verification, while relevant uncommitted changes and unresolved evidence stay pending. While the run is at `doc-fix`, resume revalidates Step 8 evidence without status or mirror writes, including after a pass before Step 9; only explicit stale-evidence or confirmed-repair paths rewind. A docs-only review supplement handles only a missing documentation judgment when test/review identity matches and the relevant worktree is clean.

Specs carry the approved behavior contract into planning and task briefs. A confirmed local implementer can repair task-check failures within its existing attempt before the independent test and review gates. Review handoffs link to the complete scoped diff and matching evidence. For unexpected usage, follow the [harness request-log checklist](../../references/model-routing.md#harness-usage-diagnosis).

## Git workflow

- Branches: `dev` is the integration branch by default; PRs target the integration branch, never the default branch. Feat/fix branches: `feat/<issue>-<name>` or `fix/<issue>-<name>` off the integration branch.
- **Branch names derive from the state file** (`Base`/`Target branch` fields), never a literal. Bootstrap writes `.dev-flow/config.json`; `new-feature` step 1 reads its `main_branch`/`dev_branch` defaults. The same config holds Claude Code's `roles` lanes, optional `reviewers` and `codex_reviewers` maps keyed by `red_team`, `plan_review`, `main_review`, and `focused_review`, and optional top-level `codex_reviewer_model`, `codex_implementer_model`, and `codex_tester_model`. The active host uses its map. Each group applies only to its configured step. Omitted steps follow [shared role routing](../../references/model-routing.md#shared-role-routing), where an applicable saved selection or shared `codex:<model>` request precedes legacy fallback. Bootstrap preserves existing keys, including `codex_reviewer_model`, `codex_implementer_model`, and `codex_tester_model`. New configs omit optional model keys and reviewer maps. Validation, precedence, full-group clearance, and rerun rules live in `references/model-routing.md`. Selected custom CLI attempt, dispatch, review, and reviewer identity details live in `references/custom-cli-adapters.md` and load only after route selection.
- No dev branch → ask the user: create it off the default branch, or run off the default branch. Don't silently pick.
- Published to `github.com/vincy-cheng/skills`.

## Commit conventions

- Conventional Commits (`feat(...)`, `fix(...)`, `docs:`, etc.).
- **No AI attribution** anywhere in the commit message or trailers — the commit reads as if the human author wrote it. Use the `dev-flow:commit` skill.
- **In-flow known documentation** is verified and committed with its task. **Standalone doc updates** ship as separate `docs:` commits.

## The one hard rule for edits

Never commit anything under `docs/features/` (specs, plans, state files, index) — it is gitignored and local-only. Stage source files explicitly; never `git add -A` / `git add .`.

## Verification

- **Run the suite**: `bash tests/check.sh` — consistency checks (frontmatter, package metadata, skill wiring, spec-path convention, gitignore, eval schema, plan mermaid blocks — file lists must sit inside node labels — and the bootstrap wiring guards: thin wrapper, branch-config read, no branch literals in derive-sites, AGENTS.md entry-point rule; cache freshness is a warning). `tests/checks/07-hooks.sh` also verifies `scripts/session-start-hook.py`, `hooks/session-hooks.json`, root `hooks.json`, and manifest wiring. The suite is a thin runner sourcing `tests/lib/` helpers and grouped fragments under `tests/checks/` — check numbers are counter-driven (never cited by number). Any FAIL names the exact drift.
- **Custom CLI subprocess tests** run from the suite via Python 3. The real role permission checks use local fixtures and macOS `sandbox-exec`. These cases skip on other platforms or when an outer sandbox prevents a usable boundary. Verify the macOS cases ran without skips before reporting adapter permissions as tested.
- **Risk-proportionate workflow cases**: `evals/risk-proportionate-workflow/` contains eight source-loaded behavior cases for workflow acceptance and recovery. Run matched baseline/candidate comparisons with the confirmed eval model and judge through the inspected `omnicc` wrapper; never accept its default judge implicitly. Preserve exact revisions, loaded-source identities, traces, failures, and limitations under the ignored `docs/features/.eval/` directory. A small narrated sample does not establish broad reliability or total cost savings.
- After editing skill/command Markdown: read-through both orchestrators for internal consistency (gate table matches lifecycle, every status appears in the table, every step's incoming matches the prior step's set).
- For YAML frontmatter: the `description` field drives skill triggering — keep it accurate, preserve the `---` fences exactly.
- Skill behavior evals live under `evals/` (`brainstorm`, `plan`, `tdd`, `new-feature`, `review`, `model-routing`, `output-style`, `standardize-prose`, `context-efficiency`, `risk-proportional-effort`, `risk-proportionate-workflow`, `red-team-applicability`), run manually after a plugin refresh: `claude plugin eval dev-flow --eval-dir evals/<skill> --judge-model <model> --json`. Results (`evals/*/results/`) are gitignored.

## Useful commands

| Task | Command |
|------|---------|
| Run the test suite | `bash tests/check.sh` |
| Verify docs/features is gitignored | `git check-ignore docs/features/` |
| Confirm no local-only files in a diff | `git status --porcelain docs/features/` (should be empty) |
| View a prior run's state | `cat docs/features/.feature-states/<feat>.state.md` |
| Resume the current/last run | Claude Code: `/new-feature` (no args); Codex: `$dev-flow:new-feature` with no new brief — reads the index |

---
last updated 2026-12-30 — generated by the document-structure skill
