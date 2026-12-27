# tests/checks/skill-contracts/07-context-efficiency.sh — context economy contracts.
# Sourced by tests/checks/03-skill-contracts.sh; cwd is repo root.

context_errs=$(python3 -B - <<'PY'
import re
import sys
from pathlib import Path

sys.path.insert(0, "tests/lib")
from sections import read_skill, section

errors = []

def require(path, pattern, label, body=None, flags=re.I | re.S):
    try:
        text = body if body is not None else read_skill(Path(path))
    except FileNotFoundError:
        errors.append(f"{path}:missing")
        return
    if not re.search(pattern, text, flags):
        errors.append(f"{path}:{label}")

require("skills/new-feature/SKILL.md", r"## Resume.*?--saved.*?unlisted role", "resume:layered")
require("skills/new-feature/SKILL.md", r"## Step 5 — Execute.*?--explain.*?only the selected route",
        "step5:bounded-role-summary")

# New-feature owns the workflow-wide context reuse rule.
new_feature = Path("skills/new-feature/SKILL.md")
reuse_body = ""
try:
    reuse_body = section(read_skill(new_feature), "Context reuse")
except FileNotFoundError:
    errors.append("skills/new-feature/SKILL.md:missing")
if not reuse_body:
    errors.append("new-feature:no-context-reuse-section")
else:
    require("new-feature", r"only.{0,120}current step.{0,120}required (?:skills|references)", "current-step-scope", reuse_body)
    require("new-feature", r"reuse.{0,80}unchanged (?:guidance|skills|references)", "reuse", reuse_body)
    require("new-feature", r"when (?:it|a (?:file|guidance|reference)) changes", "changed-reload", reuse_body)
    require("new-feature", r"unavailable", "unavailable-reload", reuse_body)
    require("new-feature", r"lost.{0,80}compaction|compaction.{0,80}lost", "compaction-reload", reuse_body)
    require("new-feature", r"version.{0,80}(?:unestablishable|cannot be established)", "version-reload", reuse_body)
    require("new-feature", r"cached.{0,240}(?:never|not).{0,120}(?:replace|substitute).{0,240}(?:live|authorization|evidence)", "hard-boundary", reuse_body)
    require("new-feature", r"small.{0,160}tightly.?coupled.{0,160}inline|inline.{0,160}small.{0,160}tightly.?coupled", "inline-recommendation", reuse_body)
    require("new-feature", r"existing.{0,160}role-selection", "existing-role-selection", reuse_body)
    require("new-feature", r"[Pp]reserve.{0,160}(?:roles|models|execution modes|saved choice)", "saved-choices", reuse_body)

# AGENTS.md carries a matching one-line rule without duplicating workflow content.
agents = Path("AGENTS.md")
require("AGENTS.md", r"[Cc]ontext reuse.{0,300}(?:only|current).{0,300}(?:relo|unavailable|changed|lost)", "context-reuse-rule")

# The shared dispatcher sources the context-efficiency fragment.
dispatcher = Path("tests/checks/03-skill-contracts.sh")
require("tests/checks/03-skill-contracts.sh", r"07-context-efficiency", "fragment-not-registered")

print("\n".join(errors))
PY
)
if [ -z "$context_errs" ]; then
  ok "context reuse follows bounded loading and fail-closed reload rules"
else
  bad "context reuse contract missing:$context_errs"
fi

boundary_errs=$(python3 -B - <<'PY'
import re
import sys
from pathlib import Path

sys.path.insert(0, "tests/lib")
from sections import read_skill, section

errors = []

def require(path, pattern, label, flags=re.I | re.S | re.M):
    try:
        body = read_skill(Path(path))
    except FileNotFoundError:
        errors.append(f"{path}:missing")
        return
    if (flags := re.I | re.S | re.M) and not re.search(pattern, body, flags):
        errors.append(f"{path}:{label}")

# One isolated-brief boundary, not a second boundary copied into each chain.
require("references/model-routing.md", r"^## Isolated brief boundary", "boundary-heading", )
routing = Path("references/model-routing.md").read_text()
require("references/model-routing.md", r"^## While delegated work runs\b.*?completion notification or a blocking wait.*?unchanged timeout.*?without rereading the worktree, sending a status request, or dispatching a replacement.*?focused checks during edits.*?independent test and review gates", "bounded-delegated-work")
require("references/model-routing.md", r"at most five consecutive waits without material progress.*?After five unchanged waits.*?completion notifications.*?leave the current gate pending.*?Do not bypass the cap", "codex-wait-cap")
for marker in (
    r"task\b", r"constraints?", r"relevant paths", r"exact interfaces from earlier tasks",
    r"output-style contents", r"report contract",
    r"no unrelated conversation history|without unrelated conversation history",
):
    if not re.search(marker, routing, re.I | re.S):
        errors.append(f"model-routing:{marker}-missing")
if not re.search(r"one complete copy.{0,160}brief", routing, re.I | re.S):
    errors.append("model-routing:one-copy-per-brief")
for marker, label in (
    (r"Goal.{0,160}(?:necessary )?background.{0,160}boundaries.{0,160}constraints.{0,160}(?:observable )?acceptance.{0,160}stop conditions", "complete-bounded-brief"),
    (r"context gap.{0,200}(?:coordinator|orchestrator).{0,200}(?:revised|diagnos).{0,200}brief", "coordinator-revises-brief"),
    (r"same[- ]issue identity.{0,240}(?:original error|diagnosis).{0,240}(?:revised handoff|recovery).{0,240}(?:used|opportunity)", "durable-recovery-record"),
    (r"renam.{0,120}restart.{0,120}(?:does not|never).{0,120}reset", "resume-does-not-reset"),
    (r"one revised handoff.{0,120}recovery limit.{0,120}fails.{0,120}stop", "stop-after-revised-failure"),
    (r"without.{0,120}(?:full )?(?:workflow|conversation) history|do not paste the full workflow or full conversation history", "no-context-dump"),
):
    if not re.search(marker, routing, re.I | re.S):
        errors.append(f"model-routing:{label}")
if not re.search(r"[Dd]o not repeat.{0,160}shared guidance|shared guidance.{0,160}once|no duplicate shared guidance", routing, re.I | re.S):
    errors.append("model-routing:deduplicate-shared-guidance")
if not re.search(r"exit status.{0,500}failure details.{0,500}required evidence.{0,500}(?:usable|full logs)", routing, re.I | re.S):
    errors.append("model-routing:transport-safeguards")
if not re.search(r"[Ff]ull (?:logs|findings).{0,160}local (?:report|artifact)", routing, re.I | re.S):
    errors.append("model-routing:local-full-report")
if not re.search(r"orchestrator.{0,200}(?:read|reads).{0,200}report", routing, re.I | re.S):
    errors.append("model-routing:orchestrator-report-read")
if not re.search(r"decision-relevant findings?", routing, re.I | re.S):
    errors.append("model-routing:decision-findings")
if not re.search(r"stale evidence.{0,400}relevant uncommitted path.{0,400}missing report.{0,400}unavailable reference.{0,400}failed dispatch", routing, re.I | re.S):
    errors.append("model-routing:blocking-rules")
if not re.search(r"same evidence type.{0,200}required producer", routing, re.I | re.S):
    errors.append("model-routing:evidence-type-producer-reuse")
if not re.search(r"implementation evidence.{0,400}tester evidence.{0,400}separate|separate.{0,400}implementation evidence.{0,400}tester evidence", routing, re.I | re.S):
    errors.append("model-routing:implementation-tester-separation")
if not re.search(r"revalidat.{0,240}(?:code|requirements|evidence identity).{0,240}(?:changes?|stale)", routing, re.I | re.S):
    errors.append("model-routing:revalidation")
if not re.search(r"[Rr]epository.{0,240}HEAD SHA.{0,240}Base ref.{0,240}Base SHA.{0,240}report path.{0,240}(?:relevant )?working-tree state", routing, re.I | re.S):
    errors.append("model-routing:evidence-tuple")

# Execution keeps small probes small and separates task completion from full gates.
require("skills/execute-tasks/SKILL.md", r"smallest targeted.{0,120}(?:RED|GREEN|check|test)", "targeted-implementation-checks")
require("skills/execute-tasks/SKILL.md", r"task-completion checks?", "task-completion-checks")
# Step 5 records targeted task checks; Step 6 independently owns the full suite.
execution_skill = read_skill(Path("skills/execute-tasks/SKILL.md"))
new_feature_skill = read_skill(Path("skills/new-feature/SKILL.md"))
after_all_body = section(execution_skill, "After all tasks")
step5_body = section(new_feature_skill, "Step 5")
shared_body = section(execution_skill, "Shared: state-file updates")
if not after_all_body:
    errors.append("execute-tasks:after-all-section-missing")
if "Run the **full test + lint suite** one more time" in after_all_body:
    errors.append("execute-tasks:after-all-unconditional-full-suite")
if not re.search(r"dev-flow mode.{0,400}required", after_all_body, re.I | re.S):
    errors.append("execute-tasks:after-all-in-flow-completion")
if not re.search(r"every required.{0,400}PASS", after_all_body, re.I | re.S):
    errors.append("execute-tasks:required-checks-pass")
if not re.search(r"(?:FAIL|NOT RUN).{0,240}(?:required|block|stop)", after_all_body, re.I | re.S):
    errors.append("execute-tasks:failed-or-not-run-blocks")
if not re.search(r"project[ -]?mandated.{0,300}full (?:test \+ lint|suite \+ lint)", after_all_body, re.I | re.S):
    errors.append("execute-tasks:project-mandated-suite-exception")
if not re.search(r"Step 6.{0,300}fresh tester", after_all_body, re.I | re.S):
    errors.append("execute-tasks:fresh-step6-required")
if not re.search(r"standalone.{0,350}full (?:test \+ lint|suite \+ lint)", after_all_body, re.I | re.S):
    errors.append("execute-tasks:standalone-full-suite")
if not re.search(r"verified scope.{0,300}result", shared_body, re.I | re.S):
    errors.append("execute-tasks:shared-last-verification-scope")
if re.search(r"latest test \+ lint result", shared_body, re.I | re.S):
    errors.append("execute-tasks:shared-last-verification-implies-lint")
if not step5_body:
    errors.append("new-feature:step5-section-missing")
if "and the suite is green" in step5_body:
    errors.append("new-feature:step5-blanket-suite")
if not re.search(r"every required.{0,400}PASS", step5_body, re.I | re.S):
    errors.append("new-feature:step5-required-checks-pass")
if not re.search(r"Step 6.{0,300}fresh tester", step5_body, re.I | re.S):
    errors.append("new-feature:step5-fresh-step6-required")
if not re.search(r"project[ -]?mandated.{0,300}full (?:test \+ lint|suite \+ lint)", step5_body, re.I | re.S):
    errors.append("new-feature:step5-project-mandated-suite-exception")
if not re.search(r"do not use implementer task checks as tester evidence", step5_body, re.I | re.S):
    errors.append("new-feature:step5-tester-separation")
if not re.search(r"\*\*Last verification\*\* — most recent verification result.{0,400}PASS/FAIL/NOT RUN", new_feature_skill, re.I | re.S):
    errors.append("new-feature:last-verification-scope-and-results")
if not re.search(r"full test suite and lint", Path("skills/test/SKILL.md").read_text()):
    errors.append("test:independent-full-suite")
require("skills/execute-tasks/SKILL.md", r"known documentation.{0,180}in-flow context", "build-doc-fix-context")
require("skills/doc-fix/SKILL.md", r"Goal status.{0,160}`execute`.{0,160}any other status for that associated active run.{0,100}stop", "doc-fix-active-run-gate")

# Step 6 remains the only independent full-suite gate.
require("skills/test/SKILL.md", r"only independent full-suite gate", "independent-full-suite-gate")

require("skills/brainstorm/SKILL.md", r"behavior contract.*?observable acceptance.*?repository evidence", "spec-contract")
require("skills/execute-tasks/SKILL.md", r"## Local implementer verification.*?rerun the exact failed command.*?at most two fix-and-rerun rounds.*?same worker invocation.*?fresh independent tester", "bounded-local-repair")
require("skills/review/SKILL.md", r"fresh isolated context.*?complete scoped diff.*?git status --short --untracked-files=all.*?matching Step 6 test report", "review-scope-and-test-evidence")
require("references/model-routing.md", r"## Harness usage diagnosis.*?request log.*?same harness.*?three fresh sessions.*?quota balance", "controlled-usage-diagnosis")

# Review is not a rerun of the test gate, and its concise return must not hide findings.
require("skills/review/SKILL.md", r"orchestrator.{0,200}(?:read|reads).{0,200}(?:review )?report", "review-report-read")
require("skills/review/SKILL.md", r"decision-relevant findings?", "decision-findings")
for marker in ("Report contract", "The relayed payload", "Report + verdict"):
    require("skills/review/SKILL.md", re.escape(marker) + r"[^\n]*counts, required evidence, and the report path", f"review-payload:{marker}")

# The three dispatching skills point to the shared boundary instead of copying it.
for path in (
    "skills/execute-tasks/SKILL.md",
    "skills/test/SKILL.md",
    "skills/review/SKILL.md",
):
    require(path, r"[Ii]solated[- ](?:worker |worker )?brief boundary", "shared-boundary-pointer")

# Count one canonical copy of each deduplicated dispatch-chain phrase.
chain_files = ("references/model-routing.md", "skills/execute-tasks/SKILL.md", "skills/test/SKILL.md", "skills/review/SKILL.md")
for phrase in (
    "exact interfaces from earlier tasks",
    "no unrelated conversation history",
    "one complete copy",
):
    occurrences = sum(read_skill(Path(path)).lower().count(phrase) for path in chain_files)
    if occurrences != 1:
        errors.append(f"dispatch-chain:{phrase}:{occurrences}-occurrences")

print("\n".join(errors))

PY
)
if [ -z "$boundary_errs" ]; then
  ok "isolated dispatch keeps complete bounded briefs and evidence-bound validation"
else
  bad "isolated dispatch contract missing:$boundary_errs"
fi

eval_errs=''
required_eval_files=(
  "evals/context-efficiency/cases/01-reuse-and-reload/case.yaml"
  "evals/context-efficiency/cases/01-reuse-and-reload/prompt.md"
  "evals/context-efficiency/cases/01-reuse-and-reload/graders/grader.md"
  "evals/context-efficiency/cases/02-isolated-brief/case.yaml"
  "evals/context-efficiency/cases/02-isolated-brief/prompt.md"
  "evals/context-efficiency/cases/02-isolated-brief/graders/grader.md"
  "evals/context-efficiency/cases/03-evidence-boundary/case.yaml"
  "evals/context-efficiency/cases/03-evidence-boundary/prompt.md"
  "evals/context-efficiency/cases/03-evidence-boundary/graders/grader.md"
)
for eval_file in "${required_eval_files[@]}"; do
  [ -s "$eval_file" ] || eval_errs="$eval_errs $eval_file:missing-or-empty"
done
grep -q '`context-efficiency`' evals/README.md || eval_errs="$eval_errs evals/README.md:context-efficiency-suite-not-listed"
# The bounded comparison is run-local evidence under gitignored docs/features/.
# Keep the repository suite portable across clean checkouts.
if [ -z "$eval_errs" ]; then
  ok "context-efficiency evals are present; bounded comparison evidence stays local"
else
  bad "context-efficiency eval evidence missing:$eval_errs"
fi


# Task 5 (#138): style reuse is delivery/context/version-bound, and reviewer
# transports stay compact while full reports remain local and readable.
relay_style_errs=$(python3 -B - 2>&1 <<'PYINNER'
import re
import sys
from pathlib import Path

sys.path.insert(0, "tests/lib")
from sections import read_skill, section

errors = []

def require(body, pattern, label, flags=re.I | re.S):
    if not re.search(pattern, body, flags):
        errors.append(label)

def role_line(body, role):
    m = re.search(rf"(?m)^\s*- \*\*{re.escape(role)}:\*\*(.*?)(?=^\s*- \*\*|\Z)", body, re.S)
    return m.group(1) if m else ""

style = Path("references/output-style.md").read_text()
routing = Path("references/model-routing.md").read_text()
review = read_skill(Path("skills/review/SKILL.md"))
test_skill = Path("skills/test/SKILL.md").read_text()
execute_skill = read_skill(Path("skills/execute-tasks/SKILL.md"))
routing_payload = section(routing, "Thin-driver flow")
test_dispatch = section(test_skill, "Dispatch the tester subagent")
execute_dispatch = section(execute_skill, "Subagent dispatch")
main_dispatch = section(review, "Dispatch the reviewer subagent")
focused_dispatch = section(review, "Focused review")

implementer_line = role_line(routing_payload, "implementer")
tester_line = role_line(routing_payload, "tester")
reviewer_line = role_line(routing_payload, "reviewer")
native_report = re.search(r"(?m)^\s*6\. (?:The )?\*\*[Rr]eport contract:\*\*(.*?)(?=\n\n|\Z)", test_dispatch, re.S)
native_report_body = native_report.group(1) if native_report else ""
native_return = re.search(r"return message holds(.*?)(?=\*\*Re-run|$)", native_report_body, re.S | re.M)
native_return_body = native_return.group(1) if native_return else ""

if not re.search(r"same worker|shared worker|follow-?up|already (?:received|delivered|available)|unchanged", style, re.I):
    errors.append("output-style:no-worker-reuse-rule")
if not re.search(r"each new isolated subagent", style, re.I):
    errors.append("output-style:no-new-isolated-subagent-rule")
if not re.search(r"driver", style, re.I):
    errors.append("output-style:no-driver-rule")
if "full findings verbatim" in (routing + review).lower():
    errors.append("reviewer-transport:duplicate-full-findings-relay")
if "saves that report verbatim" not in routing:
    errors.append("routing:no-read-only-reviewer-full-capture")
if "RED-phase test output" not in routing:
    errors.append("routing:no-implementer-red-capture")
if "fix now" not in review.lower() or "note-in-pr" not in review.lower():
    errors.append("review:missing-yellow-decision-options")
if "stale report" not in routing.lower():
    errors.append("routing:no-stale-report-fail-closed")

require(routing_payload, r"exit status.*?required evidence.*?(?:blockers?|decisions?)", "routing:shared-relay-blockers")
require(implementer_line, r"report path", "routing:implementer-report-path")
require(implementer_line, r"concerns|Execution model", "routing:implementer-role-extras")
if re.search(r"failure list", tester_line, re.I):
    errors.append("routing:tester-failure-list-relay")
require(tester_line, r"report path", "routing:tester-report-path")
require(tester_line, r"one-line summary", "routing:tester-compact-fields")
require(tester_line, r"counts", "routing:tester-counts")
require(reviewer_line, r"report path", "routing:reviewer-report-path")
require(reviewer_line, r"required evidence", "routing:reviewer-required-evidence")
require(routing_payload, r"coordinator reads.*?report|reads the report.*?coordinator|orchestrator reads.*?report", "routing:coordinator-report-read")

require(native_report_body, r"report path", "test:native-report-path")
require(native_report_body, r"blockers?|decisions?", "test:native-blockers-or-decisions")
if "only" in native_return_body:
    errors.append("test:native-return-says-only")
if re.search(r"failure list", native_report_body, re.I):
    errors.append("test:native-failure-list")
require(native_report_body, r"coordinator reads.*?report|read the report before acting", "test:native-coordinator-report-read")

require(execute_dispatch, r"report path.*?(?:status, commits, one-line test summary|status, commits)|(?:status, commits, one-line test summary|status, commits).*?report path", "execute:implementer-report-path")
require(execute_dispatch, r"concerns", "execute:implementer-concerns")
require(execute_dispatch, r"Execution model", "execute:implementer-execution-model")

require(main_dispatch, r"report path.*?verdict|verdict.*?report path", "review:main-report-path")
require(main_dispatch, r"orchestrator.*?reads the report|reads the report.*?orchestrator", "review:main-orchestrator-report-read")
require(focused_dispatch, r"report path.*?verdict|verdict.*?report path", "review:focused-report-path")
require(focused_dispatch, r"orchestrator.*?reads the report|reads the report.*?orchestrator", "review:focused-orchestrator-report-read")

if errors:
    print("\n".join(errors))
    sys.exit(1)
PYINNER
)
relay_style_rc=$?
if [ "$relay_style_rc" -ne 0 ]; then
  bad "output-style/reviewer-transport contract could not run:$relay_style_errs"
elif [ -z "$relay_style_errs" ]; then
  ok "output style reuse is delivery-bound and role transports stay compact with report paths"
else
  bad "output-style/reviewer-transport contract missing:$relay_style_errs"
fi
