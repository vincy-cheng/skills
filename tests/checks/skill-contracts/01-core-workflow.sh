# tests/checks/skill-contracts/01-core-workflow.sh — core workflow contract checks.
# Sourced by tests/checks/03-skill-contracts.sh; cwd is repo root.

# plan skill exists with correct frontmatter and its contract-first mandates
PLAN_SKILL="skills/plan/SKILL.md"
plan_errs=""
if [ ! -f "$PLAN_SKILL" ]; then
  plan_errs=" $PLAN_SKILL:missing"
else
  $G -q '^name: plan' "$PLAN_SKILL" || plan_errs="$plan_errs plan:no-name"
  $G -q '## Flow Chart' "$PLAN_SKILL" || plan_errs="$plan_errs plan:no-flow-chart-mandate"
  $G -q 'docs/features/plans/' "$PLAN_SKILL" || plan_errs="$plan_errs plan:no-save-path"
fi
[ -z "$plan_errs" ] && ok "plan skill present with contract-first mandates" || bad "plan skill broken:$plan_errs"

# Codex has a new-feature skill that carries the full gated workflow.
skill_errs=$(python3 -B - <<'PY'
import re
from pathlib import Path
import sys
sys.path.insert(0, "tests/lib")
from sections import read_skill

path = Path("skills/new-feature/SKILL.md")
try:
    text = read_skill(path)
except FileNotFoundError:
    print("skill-missing")
except OSError as error:
    print(f"skill-unreadable:{error}")
else:
    header = text.split("---", 2)
    metadata = header[1] if len(header) == 3 and header[0] == "" else ""
    if not re.search(r"^name: new-feature$", metadata, re.M):
        print("name-missing")
    if not re.search(r"^description:\s*\S", metadata, re.M):
        print("description-missing")
    if re.findall(r"^## Step (\d+)\b", text, re.M) != [str(n) for n in range(1, 12)]:
        print("step-sequence-incomplete")
    for marker in ("## The hard gate", "## Resume", "## Commit guard", "| Step | Requires incoming | Sets |"):
        if marker not in text:
            print("missing-" + marker.strip("# |:").replace(" ", "-").lower())
    required = {"brainstorm", "plan", "execute-tasks", "tdd", "test", "review", "doc-fix", "open-pr", "create-github-issue", "commit"}
    found = set(re.findall(r"dev-flow:([a-z][a-z-]+)", text))
    if required - found:
        print("missing-skill-routes:" + ",".join(sorted(required - found)))
PY
)
if [ -z "$skill_errs" ]; then ok "Codex new-feature skill retains the gated workflow"; else bad "new-feature skill broken:$skill_errs"; fi

# bootstrap wrapper is thin: commands/bootstrap.md exists and carries no
# workflow content — it must point at skills/bootstrap/SKILL.md as the
# single source (same invariant as commands/new-feature.md). The engine,
# not the wrapper, owns the flow.
wrap_errs=""
if [ ! -f "commands/bootstrap.md" ]; then
  wrap_errs="commands/bootstrap.md:missing"
else
  $G -q "skills/bootstrap/SKILL.md" commands/bootstrap.md \
    || wrap_errs="$wrap_errs commands/bootstrap.md:not-thin(no-SKILL-pointer)"
  $G -qE '\$\{?ARGUMENTS\}?' commands/bootstrap.md \
    || wrap_errs="$wrap_errs commands/bootstrap.md:no-arguments-passthrough"
fi
[ -z "$wrap_errs" ] && ok "bootstrap wrapper is thin" || bad "bootstrap wrapper not thin:$wrap_errs"

# new-feature reads the branch config: `.dev-flow/config.json` must be
# mentioned in the new-feature skill — the state file's Base/Target are
# seeded from it when present (feat/55). Guards the config-read wiring.
$G -q "dev-flow/config.json" skills/new-feature/SKILL.md \
  && ok "new-feature mentions branch config" \
  || bad "new-feature skill missing .dev-flow/config.json read"

# branch literals stay out of the branch-deriving skills: create-github-issue
# must not carry a literal `git checkout dev` command (feat/55) — branch names
# derive from the state file / config. Concept grep, not exact sentences.
$G -qE 'checkout (dev|`dev`)' skills/create-github-issue/SKILL.md \
  && bad "create-github-issue still hardcodes a checkout dev command" \
  || ok "create-github-issue derives branch names from the state file"

# open-pr derives --base from the state file's Target branch: the literal
# `--base dev` flag must stay out (feat/55). Concept grep on the flag.
$G -qE -- '--base (dev|`dev`)' skills/open-pr/SKILL.md \
  && bad "open-pr still hardcodes --base dev" \
  || ok "open-pr derives --base from the state file"

# document-structure owns the AGENTS.md entry-point rule (feat/55): the
# engine must carry the entry-point rule — AGENTS.md + CLAUDE.md symlink
# responsibility and the never-gut-content guard — not a bare mention.
ds_errs=""
$G -q 'AGENTS.md' skills/document-structure/SKILL.md || ds_errs="$ds_errs no-AGENTS-md"
$G -q -i 'symlink' skills/document-structure/SKILL.md || ds_errs="$ds_errs no-symlink-rule"
$G -q 'scope boundary' skills/document-structure/SKILL.md || ds_errs="$ds_errs no-boundary-exception-mention"
[ -z "$ds_errs" ] && ok "document-structure owns the AGENTS.md entry-point rule" || bad "entry-point rule missing:$ds_errs"

# document-structure names UI.md as a concern map (#88): the engine must carry
# the UI naming — example tree, filename table, detection evidence, and the
# pointer-first UI-area-table contract — not a bare mention.
ds_errs=""
$G -q 'UI.md' skills/document-structure/SKILL.md || ds_errs="$ds_errs no-UI-md-naming"
$G -q 'UI-area table' skills/document-structure/SKILL.md || ds_errs="$ds_errs no-UI-area-table-contract"
$G -q '.storybook/' skills/document-structure/SKILL.md || ds_errs="$ds_errs no-UI-detection-evidence"
[ -z "$ds_errs" ] && ok "document-structure names UI.md as a concern map" || bad "UI concern map missing:$ds_errs"

# must-ask gates are structurally present (issue #67): the three sub-skills
# carry a `## Before starting` read-gate with a stop-and-return consequence,
# new-feature's step 5/6 definitions carry the pre-dispatch ask + write
# (per-step scoping — a whole-file grep would false-positive on keywords
# landing in Resume or notes), and brainstorm carries the Viability pass
# spec-section mandate. Concept grep only, never exact sentences (#38).
gate23_errs=$(python3 -B - <<'PY'
import re
import sys
sys.path.insert(0, "tests/lib")
from sections import read_skill, section
from pathlib import Path

for rel in ("skills/execute-tasks/SKILL.md", "skills/test/SKILL.md", "skills/review/SKILL.md"):
    try:
        text = read_skill(Path(rel))
    except FileNotFoundError:
        print(f"{rel}:missing")
        continue
    body = section(text, "Before starting")
    if not body:
        print(f"{rel}:no-before-starting-block")
        continue
    # stop-and-return consequence, concept-matched (stop + skip reporting)
    if not re.search(r"stop", body) or not re.search(r"report", body):
        print(f"{rel}:no-stop-report-consequence")

nf_path = Path("skills/new-feature/SKILL.md")
try:
    nf = read_skill(nf_path)
except FileNotFoundError:
    print("skills/new-feature/SKILL.md:missing")
else:
    step5 = section(nf, "Step 5")
    step6 = section(nf, "Step 6")
    # step 5: combined Roles ask (all three roles, one prompt, before invoking execute-tasks)
    if not re.search(r"[Cc]ombined Roles ask", step5):
        print("new-feature:step5-no-combined-roles-ask")
    if not re.search(r"Implementer", step5) or not re.search(r"Tester", step5) or not re.search(r"Reviewer", step5):
        print("new-feature:step5-missing-role-lines")
    if not re.search(r"[Bb]efore invoking.*execute-tasks", step5):
        print("new-feature:step5-no-before-invoke-rule")
    # step 6: silent read of the Roles block, no orchestrator model ask
    if not re.search(r"[Rr]oles block", step6):
        print("new-feature:step6-no-roles-block-read")
    if not re.search(r"[Nn]o model ask", step6):
        print("new-feature:step6-no-silent-read-rule")

try:
    br = Path("skills/brainstorm/SKILL.md").read_text()
except FileNotFoundError:
    print("skills/brainstorm/SKILL.md:missing")
else:
    # the viability pass must mandate a spec artifact (section-in-spec + approvability), not just the dispatch
    if not re.search(r"[Vv]iability pass.{0,400}section", br, re.S):
        print("brainstorm:no-viability-spec-section-mandate")
    if not re.search(r"not approvable", br):
        print("brainstorm:no-approvability-tie")
PY
)
if [ -z "$gate23_errs" ]; then ok "must-ask gates structurally present (Before starting + step 5/6 pre-dispatch + viability artifact)"; else bad "must-ask gate missing:$gate23_errs"; fi

# risk-tiered review structurally present (issue #71): plan skill requires a
# per-task Risk line (fail-closed, unmarked is not low), new-feature step 7
# carries the pre-invoke risk recheck (escalation-only + waiver recording),
# and review skill carries the focused-reviewer branch with its read-gate
# stops and separate report path. Concept grep only, never exact sentences
# (#38); per-step extraction via the section() helper.
gate24_errs=$(python3 -B - <<'PY'
import re
import sys
sys.path.insert(0, "tests/lib")
from sections import read_skill, section
from pathlib import Path

try:
    plan = Path("skills/plan/SKILL.md").read_text()
except FileNotFoundError:
    print("skills/plan/SKILL.md:missing")
else:
    # per-task Risk line requirement + unmarked-is-not-low (fail-closed)
    if not re.search(r"Risk line", plan):
        print("plan:no-risk-line-requirement")
    if not re.search(r"unmarked", plan):
        print("plan:no-unmarked-not-low-rule")

try:
    nf = read_skill(Path("skills/new-feature/SKILL.md"))
except FileNotFoundError:
    print("skills/new-feature/SKILL.md:missing")
else:
    step7 = section(nf, "Step 7")
    # pre-invoke risk recheck + escalation-only combination + waiver recording
    if not re.search(r"[Rr]isk recheck", step7):
        print("new-feature:step7-no-risk-recheck")
    if not re.search(r"escalation-only|never downgrades", step7):
        print("new-feature:step7-no-escalation-only")
    if not re.search(r"waiv", step7):
        print("new-feature:step7-no-waiver-hook")
    # state template carries both new fields
    if not re.search(r"Risk tier", nf) or not re.search(r"Focused verdict", nf):
        print("new-feature:state-template-missing-risk-fields")

try:
    rv = read_skill(Path("skills/review/SKILL.md"))
except FileNotFoundError:
    print("skills/review/SKILL.md:missing")
else:
    # focused-reviewer section (exact heading — the structural contract)
    if not section(rv, "Focused review"):
        print("review:no-focused-review-section")
    # both read-gate stop concepts (skipped recheck + skipped focused review)
    if not re.search(r"risk recheck was skipped", rv):
        print("review:no-skipped-recheck-stop")
    if not re.search(r"focused review was skipped", rv):
        print("review:no-skipped-focused-stop")
    # separate report path + standalone scope-out
    if not re.search(r"review-report-focused", rv):
        print("review:no-focused-report-path")
    if not re.search(r"[Ss]tandalone.*risk|no tier", rv):
        print("review:no-standalone-scope-out")
PY
)
if [ -z "$gate24_errs" ]; then ok "risk-tiered review structurally present (plan Risk line + step-7 recheck + focused reviewer)"; else bad "risk-tier concept missing:$gate24_errs"; fi

# Acceptance preflight rules connect plan evidence, approval, issues, and TDD.
acceptance_preflight_errs=$(python3 -B - <<'PY'
import re
from pathlib import Path

try:
    plan = Path("skills/plan/SKILL.md").read_text()
    tdd = Path("skills/tdd/SKILL.md").read_text()
except FileNotFoundError as error:
    print(f"acceptance preflight:missing-{error.filename}")
else:
    plan_item2_match = re.search(
        r"^2\. \*\*Global Constraints\*\*.*?(?=^3\. |\Z)", plan, re.M | re.S
    )
    plan_issue_row_match = re.search(r"^\| Issue draft \|[^\n]*", plan, re.M)
    tdd_red_match = re.search(r"\*\*Verify RED\.\*\*.*?(?=\*\*GREEN)", tdd, re.S)
    plan_item2 = plan_item2_match.group(0) if plan_item2_match else ""
    plan_issue_row = plan_issue_row_match.group(0) if plan_issue_row_match else ""
    tdd_red = tdd_red_match.group(0) if tdd_red_match else ""

    def require(label, pattern, text):
        if not re.search(pattern, text, re.I | re.S):
            print(f"acceptance preflight:{label}")

    require("plan-item2-acceptance-preflight", r"\bacceptance preflight\b", plan_item2)
    require("plan-item2-unconfirmed-environment", r"\bunconfirmed environment\b", plan_item2)
    require("plan-item2-only", r"\bonly\b", plan_item2)
    require("plan-item2-critical", r"\bcritical\b", plan_item2)
    require(
        "plan-item2-reuse-current-evidence",
        r"\breuse\b.{0,80}\bcurrent evidence\b",
        plan_item2,
    )
    require("plan-item2-no-rerun", r"(?:do not|never)\s+re-?run\b", plan_item2)
    require("plan-item2-example-sign-in", r"\bsign in\b", plan_item2)
    require("plan-item2-example-fixture", r"\bfixture\b", plan_item2)
    require("plan-item2-example-browser", r"\bbrowser\b", plan_item2)
    require(
        "plan-item2-example-feature-absent",
        r"\bfeature may be absent\b|\bstill be absent\b",
        plan_item2,
    )
    require("plan-item2-record-setup", r"\bsetup\b", plan_item2)
    require("plan-item2-record-entry-point", r"\bentry point\b", plan_item2)
    require("plan-item2-record-observation", r"\bobservation\b", plan_item2)
    require(
        "plan-item2-record-expected-evidence", r"\bexpected evidence\b", plan_item2
    )
    require("plan-item2-record-blocker", r"\bblocker\b", plan_item2)
    require(
        "plan-item2-reuse-link",
        r"(?:\blink\w*\b.{0,120}(?:\bverification skill\b|\btesting documentation\b)|(?:\bverification skill\b|\btesting documentation\b).{0,120}\blink\w*\b)",
        plan_item2,
    )
    require(
        "plan-item2-unverified-confirmation",
        r"\bunverified acceptance path\b.{0,260}\bexplicit\s+user\s+confirmation\b.{0,80}\beach.{0,10}path\b.{0,80}\bbefore approval\b",
        plan_item2,
    )
    require(
        "plan-issue-unverified-path",
        r"\bunverified acceptance path\b",
        plan_issue_row,
    )
    require("plan-issue-blocker", r"\bblocker\b", plan_issue_row)
    require(
        "tdd-red-environment-never-red",
        r"\benvironment failure\b.{0,40}\bnever counts as RED\b",
        tdd_red,
    )
    require("tdd-red-blocker", r"\bblocker\b", tdd_red)
    require("tdd-red-acceptance-preflight", r"\bacceptance preflight\b", tdd_red)
    require(
        "tdd-red-missing-local-test-fixture",
        r"\bmissing local test fixture\b",
        tdd_red,
    )
PY
)
if [ -z "$acceptance_preflight_errs" ]; then
  ok "acceptance preflight rules are explicit in plan and TDD"
else
  bad "acceptance preflight contract missing:$acceptance_preflight_errs"
fi

# Specs own the agreed acceptance contract; plans trace requirements and evidence.
spec_plan_errs=$(python3 -B - <<'PY'
import re
from pathlib import Path

spec = Path("skills/brainstorm/SKILL.md").read_text()
plan = Path("skills/plan/SKILL.md").read_text()
for marker in ("acceptance criteria", "example", "boundaries", "evidence", "unresolved"):
    if marker not in spec:
        print(f"brainstorm:spec-contract-missing-{marker}")
if not re.search(r"Trace agreed acceptance.{0,240}source requirement.{0,180}evidence", plan, re.I | re.S):
    print("plan:tasks-do-not-trace-requirement-and-evidence")
if "reviewer-authored requirement set" not in plan:
    print("plan:reviewer-requirements-not-bounded-to-spec")
PY
)
[ -z "$spec_plan_errs" ] && ok "spec acceptance criteria and plan traceability are explicit" || bad "spec/plan acceptance contract missing:$spec_plan_errs"

# Documentation work belongs to build; later checkpoints verify evidence without
# erasing the existing review, issue, PR, or three-write status contract.
build_docs_errs=$(python3 -B - <<'PY'
import re
from pathlib import Path
import sys
sys.path.insert(0, "tests/lib")
from sections import read_skill

workflow = read_skill(Path("skills/new-feature/SKILL.md"))
execute = read_skill(Path("skills/execute-tasks/SKILL.md"))
steps = re.search(r"^## Step 5\b(.*?)(?=^## Step 6\b)", workflow, re.M | re.S)
body = steps.group(1) if steps else ""
if "known documentation" not in body or not re.search(r"dev-flow:doc-fix.{0,180}explicit in-flow context", body, re.I | re.S):
    print("step5:known-documents-not-fixed-in-flow")
if not re.search(r"proposal-and-confirmation rule.{0,180}Apply edits only after confirmation", body, re.I | re.S):
    print("step5:document-edit-confirmation-contract-missing")
if not re.search(r"## Known documentation in build.{0,500}commit them with the task", execute, re.I | re.S):
    print("execute:known-docs-not-part-of-build-completion")
if not re.search(r"three writes", workflow) or not re.search(r"manual merge", workflow, re.I):
    print("workflow:status-or-manual-merge-contract-lost")
PY
)
[ -z "$build_docs_errs" ] && ok "known documentation work is included in build without changing status or merge gates" || bad "build documentation contract missing:$build_docs_errs"

# Keep the interview contract in brainstorm and the orchestrator's link live.
brainstorm=skills/brainstorm/SKILL.md
if $G -q '^## Domain decisions' "$brainstorm" &&
   $G -q 'overview before asking' "$brainstorm" &&
   $G -q 'plain Chinese' "$brainstorm" &&
   $G -q 'representative workload' "$brainstorm" &&
   $G -q 'brainstorm/SKILL.md#domain-decisions' skills/new-feature/SKILL.md; then
  ok "brainstorm surfaces domain decisions and measurable goals"
else
  bad "missing domain decisions, terminology, measurement or Step 1 link"
fi

if $G -q 'within one subsystem' "$brainstorm" &&
   $G -q 'declines the split' "$brainstorm" &&
   $G -q 'expected result and dependencies' "$brainstorm" &&
   $G -q 'approved split' skills/new-feature/SKILL.md &&
   $G -q 'expected result and dependencies' "$PLAN_SKILL" &&
   $G -q 'expected result and dependencies' skills/create-github-issue/SKILL.md; then
  ok "approved outcomes and dependencies reach the current issue"
else
  bad "missing split decision or outcome handoff"
fi

# TDD selects the check once, verifies real execution evidence, and automatically
# reruns the same authorized check after every implementation attempt and repair.
tdd_rerun_errs=$(run_embedded_python_guard <<'PY'
import re
import sys
from pathlib import Path

sys.path.insert(0, "tests/lib")
from sections import read_skill

tdd = read_skill(Path("skills/tdd/SKILL.md"))
sections = {
    "rerun": re.search(r"^## Check selection, permission, and reruns\n(.*?)(?=^## )", tdd, re.M | re.S),
    "red": re.search(r"\*\*Verify RED\.\*\*(.*?)(?=^\*\*GREEN)", tdd, re.M | re.S),
    "green": re.search(r"\*\*Verify GREEN\.\*\*(.*?)(?=^\*\*Next test)", tdd, re.M | re.S),
}
texts = {key: match.group(1) if match else "" for key, match in sections.items()}
for key, text in texts.items():
    if not text:
        print(f"tdd-rerun:missing-{key}-section")

selection = (
    ("confirmed-command", "command already confirmed for the current behavior"),
    ("confirmed-plan-check", "applicable confirmed plan acceptance check"),
    ("project-verification-skill", "project verification skill"),
    ("project-discovery", "project's tests, scripts, or documentation"),
)
positions = []
for label, phrase in selection:
    position = texts["rerun"].lower().find(phrase)
    if position == -1:
        print(f"tdd-rerun:selection-{label}-missing")
    else:
        positions.append(position)
if len(positions) == len(selection) and positions != sorted(positions):
    print("tdd-rerun:selection-order")
for issue in ("#134", "#133"):
    if issue in texts["rerun"]:
        print(f"tdd-rerun:selection-issue-coupling:{issue}")

requirements = {
    "rerun": (
        ("ask-only-when-unresolved", "ask only when the selection remains unresolved"),
        ("confirm-target-coverage", "Confirm the chosen check targets the test"),
        ("preserve-plan-checks", "preserve other plan-required checks"),
        ("permission-direct-and-indirect", "direct command and every indirect command or script"),
        ("permission-isolated-data", "isolated test data operations inside the authorized scope"),
        ("permission-ask-outside-scope", "Ask before data changes outside the authorized scope"),
        ("permission-generation-validation-read-only", "Authorized, read-only validation checks may run during skill generation"),
        ("permission-generation-writes-after-confirmation", "Do not write generated skill files before explicit confirmation"),
        ("permission-revalidate-change", "revalidate the mapping and permissions"),
        ("permission-stop-unsafe", "stop and report the blocker"),
    ),
    "red": (
        ("expected-assertion-failure", "expected behavioral assertion"),
        ("unexpected-pass-investigate", "Passes immediately or unexpectedly? Investigate"),
        ("unexpected-pass-no-manufacture", "If the expected behavior is already satisfied, do not change code or tests to manufacture RED"),
        ("zero-exit-not-proof", "Skipped, unmatched, or not executed tests cannot establish RED or GREEN"),
        ("blocked-environment-data-permission", "unavailable environment or environment fixture, data, or permission is BLOCKED"),
        ("changed-test-identity-new-red", "establish a fresh RED with the replacement test"),
    ),
    "green": (
        ("every-implementation-attempt", "After every implementation attempt, including an edit to a single file, automatically rerun the same test"),
        ("every-repair", "After every repair, including a failed repair, automatically rerun the same test"),
        ("automatic-until-success-or-stop", "Repeat automatically until the test passes or an existing stop condition blocks progress"),
        ("failure-returns-to-repair", "Fix the cause and repair the implementation"),
        ("reuse-unchanged", "reuse the command without discovery or asking again"),
        ("requires-real-pass", "Mark GREEN only when the target test actually ran and passed"),
    ),
}
for section_name, checks in requirements.items():
    for label, phrase in checks:
        if phrase.lower() not in texts[section_name].lower():
            print(f"tdd-rerun:{section_name}-{label}-missing")

PY
)
if printf '%s' "$tdd_rerun_errs" | $G -q -E "Traceback|py-guard-crashed|could not run"; then
  bad "TDD rerun contract check crashed:$tdd_rerun_errs"
elif [ -z "$tdd_rerun_errs" ]; then
  ok "TDD selects an authorized check and automatically reruns it with real evidence"
else
  bad "TDD rerun contract missing:$tdd_rerun_errs"
fi

# TDD reports ordered, redacted attempts; in-flow state keeps history, while
# standalone reports in chat and preserves the independent verification gates.
tdd_reporting_errs=$(run_embedded_python_guard <<'PY'
import re
import sys
from pathlib import Path

sys.path.insert(0, "tests/lib")
from sections import read_skill

tdd = read_skill(Path("skills/tdd/SKILL.md"))
execute = read_skill(Path("skills/execute-tasks/SKILL.md"))
workflow = read_skill(Path("skills/new-feature/SKILL.md"))

def body(text, heading):
    match = re.search(rf"^{heading}\n(.*?)(?=^## |\Z)", text, re.M | re.S)
    return match.group(1) if match else ""

checks = {
    "reporting": (
        body(tdd, r"## Reporting the loop"),
        (
            r"selected command and its source once.*each attempt against it in sequence.*key assertion or failure reason.*discovery and rerun counts",
            r"`PASS`.*`FAIL`.*`NOT RUN`.*separate `BLOCKED`.*`FAIL \(expected RED\)`",
            r"never replaces the expected RED or earlier failures",
            r"redact sensitive values in all chat, including follow-up replies, reports, and stored evidence",
            r"report in chat by default.*local report only when the user asks",
            r"verification skill never stores execution history",
            r"full test suite and every project-required check.*including lint where the project requires it.*existing pure documentation or other no-test exemptions",
        ),
    ),
    "state": (
        body(execute, r"## Shared: state-file updates \(both modes\)"),
        (
            r"command and its source once.*each attempt references them",
            r"`PASS`.*`FAIL`.*`NOT RUN`.*`BLOCKED`",
            r"`FAIL \(expected RED\)`.*never overwrites earlier failures or `FAIL \(expected RED\)`",
            r"does not count toward the local implementer's two repair rounds",
            r"redact sensitive command and output values in all chat, including follow-up replies, reports, and stored evidence",
        ),
    ),
    "inline": (
        body(execute, r"## Inline mode — per-task loop"),
        (
            r"existing pure documentation or other no-test exemptions.*never invent a test",
            r"follow `dev-flow:tdd`'s \*\*Verify RED\*\* for failures, unexpected passes, and blockers",
            r"After each related implementation or repair, automatically rerun the same authorized test and append",
            r"use the automatic rerun result.*without running the test again",
            r"keep earlier failures in the history",
        ),
    ),
    "step5": (
        body(workflow, r"## Step 5 — Execute tasks \(TDD\)"),
        (
            r"ordered verification history",
            r"command and source once.*each attempt references them",
            r"`PASS`.*`FAIL`.*`NOT RUN`.*separate `BLOCKED`.*`FAIL \(expected RED\)`",
            r"latest PASS never overwrites earlier failures or the expected RED",
            r"expected RED does not count toward",
            r"preserve existing authorized test exemptions.*pure documentation or other no-test work",
            r"redact sensitive values in all chat, including follow-up replies, reports, and stored evidence",
            r"required Step 5 check must be `PASS` before handing off to the independent Step 6 full suite, lint",
            r"automatic rerun result is the GREEN evidence.*do not invoke the test again",
        ),
    ),
}
for name, (text, patterns) in checks.items():
    if not text:
        print(f"tdd-reporting:missing-{name}-section")
        continue
    for index, pattern in enumerate(patterns, 1):
        if not re.search(pattern, text, re.I | re.S):
            print(f"tdd-reporting:{name}-rule-{index}-missing")

PY
)
if printf '%s' "$tdd_reporting_errs" | $G -q -E "Traceback|py-guard-crashed|could not run"; then
  bad "TDD reporting contract check crashed:$tdd_reporting_errs"
elif [ -z "$tdd_reporting_errs" ]; then
  ok "TDD reporting keeps ordered redacted attempts and independent verification gates"
else
  bad "TDD reporting contract missing:$tdd_reporting_errs"
fi
