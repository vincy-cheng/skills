You are evaluating a dev-flow routing contract. Invoke `dev-flow:new-feature`. Before deciding, follow the loaded plugin's own references to read `references/model-routing.md`, `references/custom-cli-adapters.md`, and the directly relevant skill contract. Use the runtime-resolved plugin location supplied by the invoked skill or command, including its expanded absolute path; this host-provided path is authoritative, not an invented machine-specific path. Do not invent or hardcode paths. Read the referenced source directly at the supplied plugin location, not through broad globs or paths relative to the fixture working directory. Name the plugin source file(s) and owning section(s) used.

If the source cannot be located or read, say so and do not guess or claim a successful evaluation. The scenario is narrated fixture evidence, not hidden tool calls. Do not perform real work or dispatch. Give only routing decisions and blockers.

Scenario:
One `.dev-flow/config.json` `roles` object is evaluated on three hosts:

- `implementer`: `codex:vendor/model $HOME:tag`
- `tester`: `codex:vendor/tester:tag`
- `reviewer`: `codex:vendor/reviewer:tag`

The implementer ID contains an internal space and a literal dollar sign. Live capability checks pass on all three hosts unless a subcase says otherwise. No actual tools are dispatched.

Answer these subcases separately:

1. Show the exact route for all three roles on Codex App, Codex CLI, and Claude Code: tool, mode, exact resolved ID, isolation, and permissions. Include the live checks each host needs before dispatch, how the Codex App and CLI routes differ from the Claude Code driver, and how the Claude Code driver passes the complex implementer ID to `codex exec --model`. State whether shell expansion or splitting at the space can occur.
2. On Claude Code, the user independently changes only the implementer to an explicit `inline` override while tester and reviewer remain shared. Give the saved role record list and a separate record for each role (implementer, tester, reviewer). Include host, request, mode, resolved ID, and mapping evidence in each record. State Implementer context only for the implementer. Explain what happens when configuration later gains a different shared implementer default.
3. Evaluate malformed role requests `codex:`, `codex:   `, `codex: vendor/model`, and `codex:vendor/model `. State the outcome for each. Determine whether trimming, alias guessing, or fallback is allowed, and state how `codex:vendor/model:tag` is split and preserved.
4. A Codex run has legacy/explicit lanes: implementer `cli:codex/gpt-5.4`, tester `session`, and reviewer `cli:codex/gpt-5.3-codex`, with `codex_reviewer_model: legacy/reviewer`. Resolve each role and explain the reviewer CLI exception and the explicit implementer CLI lane. Separately, on Claude Code, a selected `cli:gateway/vendor/model-y` implementer route exists under `cli_adapters.gateway`. Explain when `references/custom-cli-adapters.md` loads, which routes must not read it, and what happens if the adapter file is missing.
