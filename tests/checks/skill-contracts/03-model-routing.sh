# tests/checks/skill-contracts/03-model-routing.sh — model routing contract checks.
# Sourced by tests/checks/03-skill-contracts.sh; cwd is repo root.

# gate25: model routing — lanes doc, dispatch-skill pointers, combined ask, sandbox/errors
gate25_errs=$(python3 -B - <<'PY'
import re
import sys
sys.path.insert(0, "tests/lib")
from sections import read_skill, section
from pathlib import Path

rt = "references/model-routing.md"
try:
    text = Path(rt).read_text()
except FileNotFoundError:
    print(f"{rt}:missing")
else:
    for surface in ("Antigravity App", "Antigravity CLI"):
        rows = [row for row in text.splitlines() if row.startswith(f"| `{surface}` |")]
        if len(rows) != 1 or not all(field in rows[0] for field in
                                     ("invoke_subagent", "tester", "reviewer", "read-only", "tier")):
            print(f"routing:incomplete-capabilities:{surface}")
    for rule in ("no replacement member", "before the first member", "observed model",
                 "cannot prove read-only", "explicit external"):
        if rule not in text:
            print(f"routing:missing-capability-check:{rule}")
    for phrase in ("--saved", "unrecorded legacy role", "before the first affected dispatch",
                   "alias evidence", "tier marker", "changed batch"):
        if phrase not in text:
            print(f"routing:missing-resume-rule:{phrase}")
    # lane grammar keywords + config schema example + resolution rule + sandbox + error contract
    for kw, name in ((r"claude:<name>", "routing:no-claude-lane"),
                     (r"cli:<tool>/<model>", "routing:no-cli-lane"),
                     (r"inline", "routing:no-inline"),
                     (r"session", "routing:no-session"),
                     (r"red-team", "routing:no-red-team")):
        if not re.search(kw, text):
            print(name)
    # each lane value must appear as a Lanes-table row (a dropped row fails even
    # if the keyword survives elsewhere in prose — row-anchor, not bare keyword)
    lanes = section(text, "Lanes")
    if not lanes:
        print("routing:no-lanes-section")
    else:
        for lane_kw in ("inline", "session", "claude:<name>", "cli:<tool>/<model>"):
            if not re.search(r"^\|\s*`" + re.escape(lane_kw) + r"`\s*\|", lanes, re.M):
                print(f"routing:lanes-row-missing:{lane_kw}")
    for head in ("## Lanes", "## Config schema", "## Resolution rule", "## Sandbox map",
                 "## Thin-driver flow", "## Error contract"):
        if not section(text, head.strip("# ").strip()):
            print(f"routing:no-{head.strip('#').strip().lower().replace(' ', '-')}-section")
    # a JSON roles example lives on the page (config schema section carries the shape)
    if '"roles"' not in text or '"implementer"' not in text:
        print("routing:no-config-schema-example")
    # stop-and-ask error contract + no-silent-downgrade
    if not re.search(r"stop-and-ask", text):
        print("routing:no-stop-and-ask")
    if not re.search(r"[Nn]o silent downgrade|never a silent downgrade|silent downgrade", text):
        print("routing:no-silent-downgrade-rule")
    # commit ownership: external model prohibited, driver commits via dev-flow:commit
    if not re.search(r"prohibited from committing|never commits", text):
        print("routing:no-commit-ownership")
    # sandbox map: workspace-write + read-only + known network limitation
    if not re.search(r"workspace-write", text) or not re.search(r"read-only", text):
        print("routing:no-sandbox-map-values")
    if not re.search(r"network", text):
        print("routing:no-network-limitation")

for rel in ("skills/execute-tasks/SKILL.md", "skills/test/SKILL.md", "skills/review/SKILL.md",
            "skills/brainstorm/SKILL.md"):
    try:
        text = read_skill(Path(rel))
    except FileNotFoundError:
        print(f"{rel}:missing")
        continue
    body = section(text, "Model routing")
    if not body:
        print(f"{rel}:no-model-routing-section")
        continue
    if "references/model-routing.md" not in body:
        print(f"{rel}:no-routing-doc-pointer")

nf_path = Path("skills/new-feature/SKILL.md")
try:
    nf = read_skill(nf_path)
except FileNotFoundError:
    print("skills/new-feature/SKILL.md:missing")
else:
    # Roles template block + combined ask concept
    if not re.search(r"## Roles", nf):
        print("new-feature:no-roles-block")
    if not re.search(r"[Cc]ombined Roles ask", section(nf, "Step 5") or ""):
        print("new-feature:step5-no-combined-roles-ask")
    # steps 6/7 silent: concept-level — no orchestrator model-ask phrase in dev-flow mode.
    # "Verifier model" legitimately survives in upgrade-mapping text; grep the ask phrases.
    for step_no in ("6", "7"):
        step = section(nf, f"Step {step_no}") or ""
        if re.search(r"[Aa]sk the user for the .{0,40}model", step):
            print(f"new-feature:step{step_no}-orchestrator-model-ask-phrase")

# bootstrap covers both ignore lines
try:
    bs = Path("skills/bootstrap/SKILL.md").read_text()
except FileNotFoundError:
    print("skills/bootstrap/SKILL.md:missing")
else:
    if ".dev-flow/" not in bs or "docs/features/" not in bs:
        print("bootstrap:gitignore-coverage-missing")

# gitignore actually carries .dev-flow/
try:
    gi = Path(".gitignore").read_text()
except FileNotFoundError:
    print(".gitignore:missing")
else:
    if not re.search(r"^\.dev-flow/$", gi, re.M):
        print("gitignore:no-dev-flow-line")
PY
)
if [ -z "$gate25_errs" ]; then ok "model routing structurally present (lanes doc + dispatch pointers + combined ask + gitignore)"; else bad "model-routing concept missing:$gate25_errs"; fi

# Plugin-root reference resolution must be explicit from portable skill bases,
# and the Claude command wrapper must point at its engine without duplicating it.
source_pointer_errs=$(python3 -B - <<'PY'
from pathlib import Path
import sys
sys.path.insert(0, "tests/lib")
from sections import read_skill
import re
review = read_skill(Path("skills/review/SKILL.md"))
feature = read_skill(Path("skills/new-feature/SKILL.md"))
wrapper = Path("commands/new-feature.md").read_text()
case12 = Path("evals/model-routing/cases/12-reviewer-group-rework/graders/grader.md").read_text()
for name, text in (("review", review), ("new-feature", feature)):
    for target in ("../../references/model-routing.md", "../../references/output-style.md"):
        if target not in text:
            print(f"{name}:missing-plugin-root-link:{target}")
        elif not (Path("skills") / name / target).resolve().is_file():
            print(f"{name}:dangling-plugin-root-link:{target}")
if "[skills/new-feature/SKILL.md](../skills/new-feature/SKILL.md)" not in wrapper:
    print("new-feature-wrapper:missing-portable-relative-engine-link")
if "On Claude Code" not in wrapper or "Other hosts resolve the relative link" not in wrapper:
    print("new-feature-wrapper:missing-optional-host-locator-boundary")
if not (Path("commands") / "../skills/new-feature/SKILL.md").resolve().is_file():
    print("new-feature-wrapper:dangling-engine-link")
if not re.search(r"already exhausted.*cap.*stop.*without another dispatch", case12, re.I | re.S):
    print("case12:exhausted-cap-expectation-is-ambiguous")
PY
)
[ -z "$source_pointer_errs" ] && ok "plugin-root source pointers and exhausted-cap grader expectation are explicit" || bad "source-resolution/eval contract missing:$source_pointer_errs"

# codex-implementer-contract guard (#93, task 1): the routing page owns
# configuration, host scoping, saved selection, and native dispatch/failure rules.

codex_implementer_contract_errs=$(python3 -B - <<'PY'
import re
import sys
import atexit, traceback as _tb
def _uncaught(tp, val, tb):
    print('py-guard-crashed:' + ''.join(_tb.format_exception(tp, val, tb)).replace(chr(10), ' | ').strip())
    atexit.register(lambda: None)
    raise SystemExit(1)
sys.excepthook = _uncaught

sys.path.insert(0, "tests/lib")
from sections import section
from pathlib import Path
rt = Path("references/model-routing.md")
try:
    text = rt.read_text()
except FileNotFoundError:
    print("routing:missing")
    sys.exit(0)
except OSError as error:
    print(f"routing:unreadable:{error}")
    sys.exit(0)
body = section(text, "Codex implementer model")
if not body:
    print("routing:no-codex-implementer-model-section")
    sys.exit(0)
routing_summary = text[:text.find("## Lanes")] if "## Lanes" in text else ""
if "Implementer and tester routing is unchanged." in routing_summary:
    print("routing:implementer-unchanged-summary-stale")
if "codex_implementer_model" not in routing_summary:
    print("routing:implementer-host-aware-summary-missing")
if "codex_implementer_model" not in body or ".dev-flow/config.json" not in body:
    print("routing:implementer-config-missing")
if not re.search(r"host.{0,120}execution path|choose.{0,60}host.{0,120}interpreting", body, re.I):
    print("routing:implementer-host-precedence-missing")
if not re.search(r"Claude Code.{0,300}ignore.{0,240}malformed", body, re.I | re.S):
    print("routing:claude-ignores-malformed-key-missing")
if not re.search(r"tester.{0,240}reviewer.{0,240}unchanged|unchanged.{0,240}tester.{0,240}reviewer", body, re.I | re.S):
    print("routing:test-review-unchanged-missing")
for mode in ("inline", "session", "cli:"):
    if mode not in body:
        print(f"routing:codex-mode-missing:{mode}")
if not re.search(r"native (implementation )?subagent", body, re.I):
    print("routing:no-native-subagent")
if not re.search(r"claude:<name>", body):
    print("routing:no-claude-name-on-codex")
if "Codex implementer model" not in body:
    print("routing:saved-field-missing")
if "Roles" not in body:
    print("routing:saved-field-scope-missing")
if "exact selected model" not in body:
    print("routing:no-exact-selected-model")
for value in ("_(session default)_", "_(not used — inline)_", "_(not used — cli)_"):
    if value not in body:
        print(f"routing:saved-field-value-missing:{value}")
if not re.search(r"missing.{0,200}(older|unconfirmed|not authoriz)", body, re.I):
    print("routing:no-missing-field-rule")
if not re.search(r"legacy.{0,240}(retain|keep).{0,240}mode|mode.{0,240}legacy.{0,240}retain", body, re.I | re.S):
    print("routing:no-legacy-mode-retention")
if not re.search(r"saved.{0,240}selection.{0,240}(surviv|outlast)|surviv.{0,240}later.{0,240}config", body, re.I | re.S):
    print("routing:no-saved-selection-survival")
if not re.search(r"(per-run|confirmed|saved).{0,240}(selection|choice).{0,240}(override|precedence)", body, re.I | re.S):
    print("routing:no-run-choice-precedence")
if not re.search(r"unavailable.{0,200}inactive|inactive.{0,200}unavailable", body, re.I):
    print("routing:no-inavailable-inactive-default-rule")
for failure in ("unreadable", "malformed JSON", "non-object", "schema", "non-string"):
    if not re.search(failure, body, re.I):
        print(f"routing:validation-missing:{failure}")
if "Native model validation" not in body:
    print("routing:no-shared-native-validation-pointer")
if not re.search(r"tool support|string-parameter support", body, re.I):
    print("routing:no-tool-support-check")
for failure in ("empty", "whitespace"):
    if not re.search(failure, body, re.I):
        print(f"routing:validation-missing:{failure}")
if not re.search(r"trim|hardcode", body, re.I):
    print("routing:no-validation-hygiene")
if not re.search(r"unused|not used", body, re.I):
    print("routing:no-inline-cli-ack")
if not re.search(r"unsupported.{0,200}block", body, re.I):
    print("routing:no-unsupported-mode-block")
if not re.search(r"before every native (implementation )?dispatch", body, re.I):
    print("routing:no-before-dispatch-rule")
if not re.search(r"retry", body, re.I):
    print("routing:no-retry-rule")
if not re.search(r"`model`", body):
    print("routing:no-model-parameter")
if not re.search(r"fork_turns.{0,40}none|fresh.{0,120}context", body, re.I):
    print("routing:no-fresh-context-rule")
if not re.search(r"omit.{0,120}`model`|`model`.{0,120}omit|session default.{0,120}omit", body, re.I):
    print("routing:no-session-default-model-rule")
if not re.search(r"blocked", body, re.I):
    print("routing:no-blocked-consequence")
if not re.search(r"(switch|change).{0,160}(model|mode|lane)", body, re.I):
    print("routing:no-no-switch-rule")
if not re.search(r"change.{0,280}explicit", body, re.I):
    print("routing:no-explicit-change-rule")
for marker, label in (
    (r"same[- ]issue identity", "same-issue-identity"),
    (r"one (?:diagnostic )?recovery opportunity", "single-recovery-limit"),
    (r"original implementer", "same-implementer-followup"),
    (r"coordinator.{0,120}capability.{0,120}(?:confirmed|established)|capability.{0,120}established", "confirmed-diagnostic-capability"),
    (r"quota.{0,120}identity.{0,120}permissions?.{0,120}BLOCKED", "immediate-blocked-errors"),
    (r"never (?:silently )?switch.{0,120}(?:model|context|lane|backend)", "no-replacement-routing"),
):
    if not re.search(marker, text, re.I | re.S):
        print(f"routing:no-bounded-recovery-{label}")
PY
)
codex_implementer_contract_errs_rc=$? 2>/dev/null || true
[ -n "$codex_implementer_contract_errs_rc" ] && [ "$codex_implementer_contract_errs_rc" != "0" ] && codex_implementer_contract_errs="$codex_implementer_contract_errs py-guard-crashed"
if [ -z "$codex_implementer_contract_errs" ]; then
  ok "Codex implementer model contract is present with saved-choice precedence"
else
  bad "Codex implementer contract missing:$codex_implementer_contract_errs"
fi

# implementer-context guard (#108, task 2): the routing page owns the context
# lifecycle — lane/model/context are separate picks confirmed together; the
# state field's grammar, legacy per-task default, saved-choice precedence,
# host capability verification and stop rules live there.
implementer_context_errs=$(python3 -B - <<'PY'
import re
import sys
import atexit, traceback as _tb
def _uncaught(tp, val, tb):
    print('py-guard-crashed:' + ''.join(_tb.format_exception(tp, val, tb)).replace(chr(10), ' | ').strip())
    atexit.register(lambda: None)
    raise SystemExit(1)
sys.excepthook = _uncaught

sys.path.insert(0, "tests/lib")
from sections import section
from pathlib import Path
rt = Path("references/model-routing.md")
try:
    text = rt.read_text()
except FileNotFoundError:
    print("routing:missing")
    sys.exit(0)
except OSError as error:
    print(f"routing:unreadable:{error}")
    sys.exit(0)
body = section(text, "Implementer context")
if not body:
    print("routing:no-implementer-context-section")
    sys.exit(0)
for value in ("shared", "per-task", "not-used"):
    if value not in body:
        print(f"routing:context-value-missing:{value}")
# lane, model, context lifecycle are separate selections confirmed in one ask
if not re.search(r"[Ss]eparate.{0,240}(?:pick|selection|select)|(?:pick|selection).{0,240}separate", body, re.I | re.S):
    print("routing:context-no-separate-selection")
# confirmed together in the existing combined Roles ask; no new config frame
if not re.search(r"[Cc]ombined Roles ask|combined ask", body, re.I):
    print("routing:context-not-in-combined-ask")
if not re.search(r"no (?:new |additional )?(?:config|settings?|lane)", body, re.I):
    print("routing:context-no-new-config")
# legacy/missing field keeps per-task for old subagent runs
if not re.search(r"[Mm]issing.{0,240}(?:legacy|older|old).{0,240}per-?task|per-?task.{0,240}(?:legacy|older|old)", body, re.I | re.S):
    print("routing:context-no-legacy-per-task-default")
# unknown value stops, never treated as unselected/unset
if not re.search(r"[Uu]nknown.{0,160}stop|stop.{0,160}unknown", body, re.I):
    print("routing:context-no-unknown-stops")
# saved choice beats new config; resume/repair never re-ask
if not re.search(r"[Ss]aved.{0,240}(?:choice|pick).{0,240}(?:beats?|precede|override|wins?|precedence)", body, re.I | re.S):
    print("routing:context-no-saved-choice-precedence")
if not re.search(r"resume.{0,240}repair.{0,240}re-ask|repair.{0,240}resume.{0,240}re-ask|(?:resume|repair).{0,240}not.{0,80}re-ask|re-ask.{0,160}(?:resume|repair)", body, re.I | re.S):
    print("routing:context-no-resume-no-reask")
# host capability verified before shared starts; each host judged by actual tooling
if not re.search(r"follow-?up.{0,320}resume|resume.{0,320}follow-?up", body, re.I | re.S):
    print("routing:context-no-worker-followup-resume-check")
if "not-used" in body and not re.search(r"[Ii]nline.{0,240}not-used|not-used.{0,240}inline", body, re.I | re.S):
    print("routing:context-no-inline-notused")
# capability gap → enumerate explicit alternatives, never downgrade silently
if not re.search(r"[Ss]top.{0,320}(?:list|enumerat|per-?task)|(?:per-?task|alternativ).{0,320}explicit.{0,120}choos", body, re.I | re.S):
    print("routing:context-no-capability-gap-stop")
# CLI re-run with same model is NOT shared; no-switch rules survive
if not re.search(r"CLI.{0,320}(?:re-?run|rerun|per-?task)|re-?run.{0,320}not.{0,80}shared", body, re.I | re.S):
    print("routing:context-no-cli-not-shared")
if not re.search(r"no-switch|not.{0,40}switch", body, re.I):
    print("routing:context-no-switch-rule-missing")
# recommendations: lightweight-model+related → shared; no model difference+tight → inline; isolation → per-task
if not re.search(r"lightweight.{0,400}shared|shared.{0,400}lightweight", body, re.I | re.S):
    print("routing:context-no-lightweight-shared-rec")
if not re.search(r"inline.{0,400}(?:tightly?.{0,40}coupled|no.{0,40}differ(?:ent|ent) model)", body, re.I | re.S):
    print("routing:context-no-inline-rec")
if not re.search(r"isolation.{0,400}per-?task|per-?task.{0,400}isolation", body, re.I | re.S):
    print("routing:context-no-pertask-isolation-rec")
# fresh-context rules scoped to per-task/new-worker first dispatch
if not re.search(r"fresh.{0,240}context.{0,400}per-?task|per-?task.{0,200}fresh.{0,240}context", body, re.I | re.S):
    print("routing:context-no-fresh-context-scoping")
PY
)
implementer_context_errs_rc=$? 2>/dev/null || true
[ -n "$implementer_context_errs_rc" ] && [ "$implementer_context_errs_rc" != "0" ] && implementer_context_errs="$implementer_context_errs py-guard-crashed"
if [ -z "$implementer_context_errs" ]; then
  ok "Implementer context lifecycle contract is present with host capability gates"
else
  bad "Implementer context contract missing:$implementer_context_errs"
fi

# shared-role-routing task 1: one role request resolves on each declared host.
# Keep the legacy reviewer exception scoped beside the literal shared opt-in.
shared_role_routing_errs=$(run_embedded_python_guard <<'PY'
import re
import sys
from pathlib import Path

sys.path.insert(0, "tests/lib")
from sections import section

text = Path("references/model-routing.md").read_text()
batches = section(text, "Review batches")
for marker in ("read-only native", "complete report", "coordinator saves", "verbatim", "before validation"):
    if marker not in batches.lower():
        print(f"native-review-report:missing:{marker}")
routing = section(text, "Shared role routing")
if not routing:
    print("shared-routing:no-decision-section")
else:
    checks = {
        "literal-prefix": r"literal `codex:` prefix",
        "split-once": r"split.{0,80}first colon|first colon.{0,80}split",
        "complex-id": r"`vendor/model:tag`",
        "id-preserved": r"vendor/model:tag.{0,160}(?:intact|unchanged|verbatim)",
        "invalid-ids": r"reject.{0,120}empty.{0,80}blank.{0,120}edge[- ]whitespace",
        "host-order": r"active-host.{0,120}group.{0,240}saved.{0,160}shared.{0,160}existing host",
        "display-overrides": r"display.{0,180}shared.{0,160}overrid.{0,80}same-role legacy",
        "legacy-unprefixed": r"(?:without|no).{0,80}(?:prefix|`codex:`).{0,160}legacy",
    }
    for label, pattern in checks.items():
        if not re.search(pattern, routing, re.I | re.S):
            print(f"shared-routing:{label}-missing")

codex = section(text, "Codex reviewer model")
if codex:
    if not re.search(r"legacy.{0,160}`roles`|`roles`.{0,160}legacy", codex, re.I | re.S):
        print("shared-routing:codex-reviewer-legacy-scope-missing")
    if "cli:codex/" not in codex:
        print("shared-routing:codex-reviewer-explicit-cli-exception-missing")
    if not re.search(r"literal.{0,120}codex:<model>|codex:<model>.{0,120}literal", codex, re.I | re.S):
        print("shared-routing:codex-reviewer-shared-exception-missing")
else:
    print("shared-routing:no-codex-reviewer-section")

caps = section(text, "Host capabilities")
if not caps:
    print("shared-routing:no-host-capability-section")
else:
    header = next((line.lower() for line in caps.splitlines() if line.lstrip().startswith("|")), "")
    for field in ("tool", "roles", "mode", "supported ids", "mapping evidence", "isolation", "permissions"):
        if field not in header:
            print(f"host-capabilities:header-missing:{field}")
    for host in ("Codex App", "Codex CLI", "Claude Code"):
        if not re.search(rf"^\|\s*`?{re.escape(host)}`?\s*\|", caps, re.M):
            print(f"host-capabilities:row-missing:{host}")
    for marker, label in (
        (r"native isolated subagents?", "codex-native-isolation"),
        (r"built-in Codex CLI driver", "claude-codex-driver"),
        (r"exact (?:model )?ID", "exact-id-support"),
        (r"verified mapping.{0,80}evidence", "verified-mapping-evidence"),
        (r"workspace-write", "write-permissions"),
        (r"read-only", "read-only-permissions"),
        (r"live capability check", "live-capability-check"),
        (r"future host", "future-host-declaration"),
        (r"ambiguous|ambiguity", "ambiguity-stop"),
        (r"mismatch", "mismatch-stop"),
        (r"explicit user choice", "explicit-mapping-choice"),
    ):
        if not re.search(marker, caps, re.I | re.S):
            print(f"host-capabilities:{label}-missing")
PY
)
if [ -z "$shared_role_routing_errs" ]; then
  ok "Shared role requests resolve per host with scoped legacy reviewer rules"
else
  bad "Shared role routing contract missing:$shared_role_routing_errs"
fi

# shared-role-routing task 1 docs: publish one cross-host example and keep
# bootstrap's generated defaults and existing mixed configurations intact.
shared_role_docs_errs=$(run_embedded_python_guard <<'PY'
import json
import re
from pathlib import Path

readme = Path("README.md").read_text()
readme_configs = []
for block in re.findall(r"```json\s*(.*?)```", readme, re.S):
    try:
        readme_configs.append(json.loads(block))
    except json.JSONDecodeError:
        continue
shared_example = any(
    isinstance(config, dict) and isinstance(config.get("roles"), dict)
    and set(config["roles"]) == {"implementer", "tester", "reviewer"}
    and all(
        isinstance(value, str) and value.startswith("codex:") and len(value) > len("codex:")
        for value in config["roles"].values()
    )
    for config in readme_configs
)
if not shared_example:
    print("readme:no-shared-three-role-example")
if "references/model-routing.md#shared-role-routing" not in readme:
    print("readme:no-shared-routing-link")
if not re.search(r"built-in Codex CLI driver", readme, re.I):
    print("readme:no-claude-codex-driver-mapping")
if not re.search(r"Codex.{0,180}ignore.{0,160}cli:codex/", readme, re.I | re.S):
    print("readme:no-codex-legacy-reviewer-exception")
if not re.search(r"mixed.{0,220}unprefixed|unprefixed.{0,220}mixed", readme, re.I | re.S):
    print("readme:no-mixed-role-example")

bootstrap_text = Path("skills/bootstrap/SKILL.md").read_text()
branch_config = re.search(r"^### 3\. Branch config\n(.*?)(?=^### |\Z)", bootstrap_text, re.M | re.S)
bootstrap = branch_config[1] if branch_config else ""
if not re.search(r"preserve.{0,240}`?roles`?.{0,240}codex:", bootstrap, re.I | re.S):
    print("bootstrap:shared-roles-not-preserved")
if "references/model-routing.md" not in bootstrap or "Shared role routing" not in bootstrap:
    print("bootstrap:no-shared-routing-pointer")
if not re.search(r"mixed.{0,200}(?:legacy|unprefixed)|(?:legacy|unprefixed).{0,200}mixed", bootstrap, re.I | re.S):
    print("bootstrap:no-mixed-config-guidance")
default_block = re.search(r"```json\s*(.*?)```", bootstrap_text, re.S)
if not default_block:
    print("bootstrap:no-default-config-example")
else:
    try:
        default_config = json.loads(default_block.group(1))
    except json.JSONDecodeError:
        print("bootstrap:invalid-default-config-example")
    else:
        expected_roles = {"implementer": "inline", "tester": "session", "reviewer": "session"}
        if default_config.get("roles") != expected_roles:
            print("bootstrap:generated-default-roles-changed")
PY
)
if [ -z "$shared_role_docs_errs" ]; then
  ok "Shared role docs show cross-host and mixed use without changing defaults"
else
  bad "Shared role docs contract missing:$shared_role_docs_errs"
fi

# multi-model-reviewers task 1: shared reviewer-list and batch contract.
reviewer_batch_errs=$(python3 -B - <<'PY'
import re
import sys
from pathlib import Path

sys.path.insert(0, "tests/lib")
from sections import section

text = Path("references/model-routing.md").read_text()
body = section(text, "Per-step reviewer groups") or ""
for key in ("codex_reviewers", "reviewers"):
    if key not in body:
        print(f"reviewers:missing-map:{key}")
for step in ("red_team", "plan_review", "main_review", "focused_review"):
    if step not in body:
        print(f"reviewers:missing-step:{step}")
if not re.search(r"list.{0,100}overrides.{0,100}step|override.{0,160}existing", body, re.I | re.S):
    print("reviewers:missing-override-precedence")
for term in ("Codex uses", "ignores", "state-file picks", "standalone asks", "codex_reviewer_model", "Claude Code", "unavailable", "active-host", "exact duplicate", "nonempty array", "invalid lanes"):
    if term.lower() not in body.lower():
        print(f"reviewers:selection-or-validation-missing:{term}")
if not re.search(r"Native model validation", body):
    print("reviewers:no-native-validation-pointer")
if not re.search(r"before each queued dispatch", body):
    print("reviewers:no-queued-availability-check")

batches = section(text, "Review batches") or ""
for term in ("fresh independent context", "available host slots", "never exceed host concurrency", "complete reviewed diff", "uncommitted changes", "substantive change invalidates", "read-only sandbox", "verbatim", "reviewer-<I>", "reviewer-<I>.md", "one-based", "fresh complete batch", "FUNDAMENTAL", "adjudication", "unanimous approval"):
    if term.lower() not in batches.lower():
        print(f"reviewers:batch-contract-missing:{term}")
if not re.search(r"(?:every|all) members? must return", batches, re.I):
    print("reviewers:missing-complete-member-reports")
if not re.search(r"pass sections only after this acceptance check", batches):
    print("reviewers:missing-acceptance-before-pass-record")
PY
)
if [ -z "$reviewer_batch_errs" ]; then ok "per-step reviewer maps and precedence are documented"; else bad "reviewer-list contract missing:$reviewer_batch_errs"; fi

# The full example shows all four steps. Runtime configuration may omit steps.
reviewer_docs_errs=$(run_embedded_python_guard <<'PY'
import json
import re
from pathlib import Path


def validate_example(routes):
    counts = {"red_team": 2, "plan_review": 1, "main_review": 1, "focused_review": 2}
    if not isinstance(routes, dict) or routes.keys() != counts.keys():
        return "incomplete-map"
    for step, count in counts.items():
        entries = routes[step]
        if not isinstance(entries, list) or len(entries) != count:
            return f"wrong-count:{step}"
        if any(not isinstance(entry, str) or not entry.strip() for entry in entries):
            return f"invalid-entry:{step}"
        if len(set(entries)) != count:
            return f"duplicate-entry:{step}"


valid = dict(red_team=["a", "b"], plan_review=["a"], main_review=["a"], focused_review=["a", "b"])
assert validate_example(valid) is None
assert validate_example({k: v for k, v in valid.items() if k != "main_review"}) == "incomplete-map"
for invalid in ([], "session", [7], ["   "]):
    assert validate_example(dict(valid, main_review=invalid))
assert validate_example(dict(valid, red_team=["a", "a"])) == "duplicate-entry:red_team"

readme = Path("README.md").read_text()
bootstrap = Path("skills/bootstrap/SKILL.md").read_text()
example = re.search(r"### Per-step reviewer groups.*?```json\s*(.*?)```", readme, re.S)
if not example:
    print("reviewer-docs:no-per-step-json-example")
else:
    try:
        config = json.loads(example.group(1))
    except json.JSONDecodeError:
        print("reviewer-docs:invalid-json-example")
    else:
        for host in ("codex_reviewers", "reviewers"):
            error = validate_example(config.get(host) if isinstance(config, dict) else None)
            if error:
                print(f"reviewer-docs:{host}:{error}")
if not re.search(r"bootstrap.{0,160}(?:preserv|keep).{0,160}codex_reviewers", readme, re.I | re.S):
    print("reviewer-docs:readme-no-bootstrap-preservation")
if not re.search(r"preserv.{0,180}(?:codex_reviewers|reviewers).{0,180}(?:existing|other|unrelated).{0,180}key", bootstrap, re.I | re.S):
    print("reviewer-docs:bootstrap-no-map-preservation")
default_config = re.search(r"```json\s*(.*?)```", bootstrap, re.S)
if default_config and any(key in default_config.group(1) for key in ('"codex_reviewers"', '"reviewers"')):
    print("reviewer-docs:optional-map-in-default-config")
for key in ("codex_reviewers", "reviewers"):
    if key not in bootstrap:
        print(f"reviewer-docs:bootstrap-missing:{key}")
PY
)
[ -z "$reviewer_docs_errs" ] && ok "reviewer config example and bootstrap preservation are documented" || bad "reviewer docs contract missing:$reviewer_docs_errs"

# Custom CLI details are lazy-loaded from the adapter reference only after a
# configured external route is selected. The routing reference keeps the route
# decision, built-in CLI flow, reviewer batch rules, and a stop-before-identity
# pointer without duplicating the adapter attempt/review procedures.
if custom_dispatch_errs=$(python3 -B - <<'PY'
from pathlib import Path
import re
import sys
sys.path.insert(0, "tests/lib")
from sections import read_skill, section

sites = (
    ("new-feature", "Step 5"),
    ("execute-tasks", "Model routing"),
    ("test", "Model routing"),
    ("brainstorm", "Model routing"),
    ("plan", "Plan review pass"),
    ("review", "Model routing"),
    ("review", "Step 8 documentation-evidence supplement"),
    ("review", "Focused review"),
)
for skill, heading in sites:
    body = section(read_skill(Path(f"skills/{skill}/SKILL.md")), heading)
    if "../../references/custom-cli-adapters.md#custom-cli-dispatch" not in body:
        print(f"{skill}:{heading}:missing-adapter-dispatch-pointer")
    if "references/model-routing.md#custom-cli-dispatch" in body:
        print(f"{skill}:{heading}:still-points-custom-dispatch-at-routing")

routing = Path("references/model-routing.md").read_text()
adapter = Path("references/custom-cli-adapters.md").read_text()
if "custom-cli-adapters.md#custom-cli-dispatch" not in routing:
    print("routing:no-lazy-adapter-pointer")
if not any(term in routing for term in ("before the first identity", "before any identity", "before any permission", "identity or permission")):
    print("routing:no-load-before-identity-rule")
for fragment in ("authorize-stage", "bind-driver", "finalize --intent", "write_paths", "post_baseline"):
    if fragment in routing:
        print(f"routing:custom-detail-still-present:{fragment}")
custom = section(adapter, "Custom CLI dispatch")
if not custom:
    print("adapter:no-custom-cli-dispatch-section")
for fragment in ("Python 3", "macOS", "Claude Code", "native Codex", "one-shot",
                 "bind-driver", "release-driver", "finalize --intent", "checkpoint"):
    if fragment not in custom:
        print(f"custom-dispatch:missing:{fragment}")
if not section(adapter, "Durable custom CLI attempt interface"):
    print("adapter:no-durable-attempt-section")
if "### Review a custom implementer result" not in adapter:
    print("adapter:no-review-section")
if not section(adapter, "Custom review batches"):
    print("adapter:no-custom-review-batches-section")
if "codex exec --model" not in section(routing, "Thin-driver flow"):
    print("built-in-dispatch:missing-original-command")

local_config = section(adapter, "Local configuration")
for fragment, label in (
    ("python3 scripts/custom-cli-adapter.py resolve --config PATH --lane LANE", "adapter:missing-resolver-command"),
    ("first slash", "adapter:missing-exact-model-splitting"),
    ("no-custom-adapter", "adapter:missing-inactive-route-behavior"),
    ("invalid active custom route", "adapter:missing-invalid-selection-behavior"),
    ("private probe receipt", "adapter:missing-private-receipt"),
):
    if fragment not in local_config:
        print(label)
if not re.search(r"missing or unreadable.{0,120}stop.{0,120}selected route", routing, re.I | re.S):
    print("routing:missing-adapter-stop-behavior")

task_loop = section(read_skill(Path("skills/execute-tasks/SKILL.md")), "Subagent dispatch")
report_step = task_loop.partition("\n4. **Handle the report:**")[2].partition("\n5. **Review the task yourself**")[0]
if not any(all(fragment in line for fragment in ("For a custom adapter", "`needs_context`", "`worker_failed`", "stop"))
           for line in report_step.splitlines()):
    print("custom-implementer:missing-terminal-report-handling")
if not any("For other subagent lanes" in line and "one diagnostic recovery" in line
           for line in report_step.splitlines()):
    print("custom-implementer:diagnostic-recovery-not-scoped-to-other-lanes")
if "../../references/custom-cli-adapters.md#durable-custom-cli-attempt-interface" not in report_step:
    print("custom-implementer:durable-attempt-pointer-not-at-adapter")
review_step = task_loop.partition("\n5. **Review the task yourself**")[2].partition("\n6. **Commit**")[0]
if "For a custom adapter" not in review_step or "../../references/custom-cli-adapters.md#review-a-custom-implementer-result" not in review_step:
    print("custom-implementer:missing-adapter-pre-commit-review-pointer")
if not any("For other subagent lanes" in line and "git diff <BASE>..HEAD" in line
           for line in review_step.splitlines()):
    print("custom-implementer:committed-range-not-scoped-to-other-lanes")

feature_execute = section(read_skill(Path("skills/new-feature/SKILL.md")), "Step 5")
if "committing each task through the selected route" not in feature_execute:
    print("custom-implementer:orchestrator-ignores-commit-procedure")

custom_review = adapter.partition("### Review a custom implementer result\n")[2]
for fragment in ("write_paths", "post_baseline", "index_entry", "git --no-pager --no-replace-objects cat-file blob",
                 "new files", "before writing the finalization intent"):
    if fragment not in custom_review:
        print(f"custom-implementer:missing-review-evidence:{fragment}")

custom_batches = section(adapter, "Custom review batches")
for fragment in ("identity_sha256", "claim --expected-identity", "identify --expected-identity", "changed identity", "whole incomplete round"):
    if fragment not in custom_batches:
        print(f"custom-review-batch:missing:{fragment}")
PY
); then
  [ -z "$custom_dispatch_errs" ] && ok "custom CLI details lazy-load from the adapter reference and stop before identity checks" || bad "custom CLI split contract missing:$custom_dispatch_errs"
else
  bad "custom CLI split contract check could not run:$custom_dispatch_errs"
fi


# Custom CLI adapter subprocess contracts.
if python3 -B -m unittest discover -s tests -p test_custom_cli_adapter.py; then
  ok "custom CLI adapter subprocess tests pass"
else
  bad "custom CLI adapter subprocess tests failed"
fi

# shared-role-routing consumers (#140, task 3): every dispatch site must
# resolve shared requests through the shared procedure, announce config-only
# reviewer selections, revalidate on each attempt, and preserve literal CLI
# argument boundaries. Short tokens only; do not freeze prose sentences.
shared_consumer_errs=$(run_embedded_python_guard <<'PY'
import sys
sys.path.insert(0, "tests/lib")
from sections import read_skill, section
from pathlib import Path

routing = Path("references/model-routing.md").read_text()
for heading in ("Shared role routing", "Host capabilities", "Saved role records"):
    if not section(routing, heading):
        print(f"routing:missing-shared-section:{heading.lower().replace(' ', '-')}")
for marker in ("before every dispatch and retry", "requested ID", "original rejection",
               "correction", "allowlist", "example options list", "literal CLI argument",
               "Never change provider, mode, or model silently"):
    if marker.lower() not in routing.lower():
        print(f"routing:missing-shared-rule:{marker.lower().replace(' ', '-')}")

agents = Path("AGENTS.md").read_text().lower()
for marker in ("revalidat", "before every dispatch and retry", "requested ID", "original reason",
               "corrective action", "allowlist", "example options", "literal argument",
               "shell expansion", "never substitute"):
    if marker.lower() not in agents:
        print(f"agent-guidance:missing-shared-rule:{marker.lower().replace(' ', '-')}")

sites = (
    ("brainstorm", "Model routing", False),
    ("plan", "Plan review pass", False),
    ("execute-tasks", "Model routing", True),
    ("test", "Model routing", True),
    ("review", "Model routing", True),
    ("review", "Post-PR validation", True),
    ("review", "Step 8 documentation-evidence supplement", True),
    ("review", "Focused review", True),
)
for skill, heading, uses_saved in sites:
    body = section(read_skill(Path(f"skills/{skill}/SKILL.md")), heading)
    label = f"{skill}:{heading.lower().replace(' ', '-')}"
    if not body:
        print(f"{label}:section-missing")
        continue
    for marker in ("Shared role routing", "Host capabilities"):
        if marker not in body:
            print(f"{label}:missing-{marker.lower().replace(' ', '-')}")
    if uses_saved and "Saved role records" not in body:
        print(f"{label}:missing-saved-role-records")
    for marker in ("before every dispatch and retry", "without substitution"):
        if marker not in body.lower():
            print(f"{label}:missing-shared-route-rule:{marker.replace(' ', '-')}")

for skill, heading in (
    ("execute-tasks", "Model routing"),
    ("test", "Dispatch the tester subagent"),
    ("review", "Dispatch the reviewer subagent"),
):
    body = section(read_skill(Path(f"skills/{skill}/SKILL.md")), heading).lower()
    for marker in ("one literal argument", "without shell expansion"):
        if marker not in body:
            print(f"{skill}:missing-cli-literal-boundary:{marker.replace(' ', '-')}")

for skill in ("brainstorm", "plan"):
    text = read_skill(Path(f"skills/{skill}/SKILL.md"))
    heading = "Model routing" if skill == "brainstorm" else "Plan review pass"
    body = section(text, heading).lower()
    for marker in ("config-only", "announce", "before dispatch", "without a new prompt", "no saved"):
        if marker not in body:
            print(f"{skill}:config-only-route-missing:{marker.replace(' ', '-')}")

review_before = section(read_skill(Path("skills/review/SKILL.md")), "Before starting").lower()
for marker in ("ignore", "literal shared", "codex:<model>"):
    if marker not in review_before:
        print(f"review:before-starting-legacy-exclusion-missing-shared-exception:{marker.replace(' ', '-')}")

review_routing = section(read_skill(Path("skills/review/SKILL.md")), "Model routing")
if "#saved-role-records" not in review_routing or "unlisted" not in review_routing:
    print("review:missing-unlisted-role-resume-rule")

standalone_sites = (
    ("execute-tasks", "Choose a mode"),
    ("test", "Standalone mode"),
    ("review", "Standalone mode"),
)
for skill, heading in standalone_sites:
    body = section(read_skill(Path(f"skills/{skill}/SKILL.md")), heading).lower()
    for marker in ("codex:<model>", "shared role routing", "before asking", "prefill"):
        if marker not in body:
            print(f"{skill}:standalone-shared-ask-missing:{marker.replace(' ', '-')}")

worker_loop = section(read_skill(Path("skills/execute-tasks/SKILL.md")), "Subagent dispatch").lower()
for marker in ("same worker", "follow-up", "shared", "report", "commit"):
    if marker not in worker_loop:
        print(f"execute-tasks:shared-worker-context-boundary-missing:{marker}")
PY
)
if [ -z "$shared_consumer_errs" ]; then
  ok "Shared role routing reaches every consumer with central safeguards and literal CLI boundaries"
else
  bad "Shared role routing consumer contract missing:$shared_consumer_errs"
fi
