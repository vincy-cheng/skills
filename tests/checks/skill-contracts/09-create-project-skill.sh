# tests/checks/skill-contracts/09-create-project-skill.sh — project-skill generator contracts.
# Sourced by tests/checks/03-skill-contracts.sh; cwd is repo root.

create_project_skill_errs=$(run_embedded_python_guard <<'PY'
import re
from pathlib import Path

skip_path = Path("skills/create-project-skill/SKILL.md")
template_path = Path("skills/create-project-skill/references/skill-template.md")

if not skip_path.is_file():
    print("generator:missing-skill")
else:
    text = skip_path.read_text()
    frontmatter = text.split("---", 2)
    if len(frontmatter) < 3 or not re.search(r"^name: create-project-skill$", frontmatter[1], re.M):
        print("generator:bad-name")
    if not re.search(r"^description: .*(project skill|workflow)", frontmatter[1], re.M | re.I):
        print("generator:missing-trigger-description")
    for marker, label in (
        (r"references/output-style\.md", "output-style-reference"),
        (r"\bstandalone\b", "standalone"),
        (r"not part of the dev-flow step sequence", "ungated"),
        (r"user (?:identifies|specifies|names)|accept(?:s|ed)? (?:a )?suggest", "workflow-intake"),
        (r"existing (?:skills|scripts|configuration|documentation)|project rules", "repository-inspection"),
        (r"only ask (?:for|about) (?:the )?missing|ask only (?:for|about) (?:the )?missing", "missing-input-only"),
        (r"trigger", "trigger-intake"),
        (r"inputs?", "input-intake"),
        (r"success criteria|observable results?", "result-intake"),
        (r"boundar(?:y|ies)|scope limits?", "boundary-intake"),
        (r"relative (?:path|link|reference)|resolv(?:e|able) relative", "relative-references"),
        (r"existing (?:entry points?|commands?)", "existing-commands"),
        (r"without dev-flow|independently of dev-flow", "self-contained-output"),
        (r"preview", "preview"),
        (r"name.*trigger.*location|name.*trigger.*link", "preview-fields"),
        (r"do not write|no files? (?:are|is) written|preview only", "draft-only"),
    ):
        if not re.search(marker, text, re.I | re.S):
            print(f"generator:missing-{label}")

if not template_path.is_file():
    print("template:missing")
else:
    text = template_path.read_text()
    frontmatter = text.split("---", 2)
    if len(frontmatter) < 3 or not re.search(r"^name:", frontmatter[1], re.M):
        print("template:missing-name")
    if not re.search(r"^description:", frontmatter[1], re.M):
        print("template:missing-description")
    for heading in ("Goal", "Inputs", "Prerequisites", "Permissions", "Steps", "Observable results", "Failure handling", "References"):
        if not re.search(rf"^## {re.escape(heading)}\s*$", text, re.M | re.I):
            print(f"template:missing-section:{heading.lower().replace(' ', '-')}")
    if re.search(r"dev-flow:", text):
        print("template:depends-on-dev-flow")

agents = Path("AGENTS.md").read_text()
architecture = Path("docs/agents/ARCHITECTURE.md").read_text()
if "skills/create-project-skill/SKILL.md" not in agents:
    print("AGENTS:missing-project-skill-generator")
if "create-project-skill" not in architecture:
    print("ARCHITECTURE:missing-project-skill-generator")
PY
)
create_project_skill_rc=$?
if [ "$create_project_skill_rc" -ne 0 ]; then
  bad "project-skill generator contract could not run:$create_project_skill_errs"
elif [ -z "$create_project_skill_errs" ]; then
  ok "project-skill generator, reusable template, and skill inventory are coherent"
else
  bad "project-skill generator contract missing:$create_project_skill_errs"
fi
