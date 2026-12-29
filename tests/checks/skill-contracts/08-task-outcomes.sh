# tests/checks/skill-contracts/08-task-outcomes.sh — task-outcome measurement contracts.
# Sourced by tests/checks/03-skill-contracts.sh; cwd is repo root.

outcome_errs=$(python3 -B - <<'PY'
import re
from pathlib import Path
import sys
sys.path.insert(0, "tests/lib")
from sections import read_skill, section

errors = []

def require(path, pattern, label, body=None, flags=re.I | re.S | re.M):
    try:
        text = body if body is not None else read_skill(Path(path))
    except FileNotFoundError:
        errors.append(f"{path}:missing")
        return
    if not re.search(pattern, text, flags):
        errors.append(f"{path}:{label}")

# The shared reference exists with the four required sections.
reference = "references/task-outcomes.md"
for heading in ("Record format", "Collection procedure", "Comparison rules", "Recommendation format"):
    require(reference, rf"^## {re.escape(heading)}\s*$", f"missing-heading:{heading}")

# Step 11 records the outcome file in close-out.
new_feature = Path("skills/new-feature/SKILL.md")
try:
    skill_text = read_skill(new_feature)
except FileNotFoundError:
    errors.append("skills/new-feature/SKILL.md:missing")
    skill_text = ""
step11 = Path("skills/new-feature/references/close-out.md").read_text()
if not step11:
    errors.append("new-feature:no-step-11-section")
else:
    require("new-feature", r"task-outcomes\.md", "step-11-no-task-outcomes-mention", step11)
    require("new-feature", r"keep .{0,20}merged.{0,80}until.{0,120}close-out.{0,80}complete", "step-11-must-retain-merged", step11)
    require("new-feature", r"No memory update needed.{0,160}continue.{0,100}close-out", "no-memory-path-must-not-finish-early", step11)
    require("new-feature", r"After.{0,100}task outcome.{0,100}(?:recorded|saved).{0,180}Goal status.{0,100}done.{0,160}index row.{0,100}Status since", "step-11-no-final-synchronized-transition", step11)
    gate = section(skill_text, "The hard gate")
    require("new-feature", r"Steps 4, 8, 10, and 11 are exceptions", "gate-missing-close-out-exception", gate)
    if re.search(r"\*\*Gate:\*\*.*→ set .done", step11):
        errors.append("new-feature:step-11-still-finishes-on-entry")
    roadmap = step11.find("**Complete the roadmap last**")
    acceptance = step11.find("**Required user confirmation**")
    outcome = step11.find("**Record the task outcome**")
    if roadmap < 0 or acceptance < 0 or outcome < 0 or roadmap < max(acceptance, outcome):
        errors.append("new-feature:roadmap-completion-before-acceptance-and-outcome")
    bootstrap = step11.find("next-run bootstrap command")
    if roadmap >= 0 and bootstrap >= 0 and bootstrap < max(acceptance, outcome):
        errors.append("new-feature:next-run-command-before-close-out-prerequisites")
    if not re.search(r"interrupted.{0,120}merged.{0,120}resume|resume.{0,120}merged.{0,120}interrupted", step11, re.I | re.S):
        errors.append("new-feature:close-out-resume-not-idempotent")

# Step 5's Roles ask carries the pinned evidence tag (anti-loose anchor:
# a bare "evidence" pattern would false-pass on the existing
# "Test evidence:"/"Review evidence:" lines elsewhere in the file).
step5 = section(skill_text, "Step 5") if skill_text else ""
if not step5:
    errors.append("new-feature:no-step-5-section")
else:
    if not re.search(r"\[evidence:", step5):
        errors.append("new-feature:step-5-no-evidence-tag")

print("\n".join(errors))
PY
)
exit_code=$?
output="$outcome_errs"
if [ "$exit_code" -ne 0 ]; then
  bad "task-outcome contract crashed (exit $exit_code):$output"
elif [ -z "$output" ]; then
  ok "task outcomes have a shared reference with pinned step-5/step-11 anchors"
else
  bad "task-outcome contract missing:$output"
fi
