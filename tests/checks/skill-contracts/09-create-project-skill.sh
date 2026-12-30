# tests/checks/skill-contracts/09-create-project-skill.sh — project-skill generator contracts.
# Sourced by tests/checks/03-skill-contracts.sh; cwd is repo root.

create_project_skill_errs=$(run_embedded_python_guard <<'PY'
import re
from pathlib import Path

generator_path = Path("skills/create-project-skill/SKILL.md")
template_path = Path("skills/create-project-skill/references/skill-template.md")


def frontmatter(text):
    """Return the YAML block only when opening and closing fences exist."""
    if not text.startswith("---\n"):
        return None
    end = text.find("\n---\n", 4)
    if end == -1:
        return None
    return text[4:end]


def metadata_errors(label, text):
    """Validate frontmatter without indexing a missing block."""
    metadata = frontmatter(text)
    if metadata is None:
        return [f"{label}:missing-frontmatter-fences"]
    errors = []
    if not re.search(r"^name:", metadata, re.M):
        errors.append(f"{label}:missing-name")
    if not re.search(r"^description:", metadata, re.M):
        errors.append(f"{label}:missing-description")
    return errors


# Regression guard: invalid YAML without fences reports a failure instead of IndexError.
assert metadata_errors("invalid", "name: missing-fences") == ["invalid:missing-frontmatter-fences"]
assert metadata_errors("invalid", "---\nname: unclosed") == ["invalid:missing-frontmatter-fences"]
assert metadata_errors("valid", "---\nname: example\ndescription: test\n---\n") == []
assert metadata_errors("template", "---\nname: example\n---\n") == ["template:missing-description"]
assert metadata_errors("template", "---\ndescription: test\n---\n") == ["template:missing-name"]


if not generator_path.is_file():
    print("generator:missing-skill")
else:
    text = generator_path.read_text()
    metadata = frontmatter(text)
    if metadata is None:
        print("generator:missing-frontmatter-fences")
    elif not re.search(r"^name: create-project-skill$", metadata, re.M):
        print("generator:bad-name")
    elif not re.search(r"^description: .*(project skill|workflow)", metadata, re.M | re.I):
        print("generator:missing-trigger-description")
    for marker, label in (
        (r"references/output-style\.md", "output-style-reference"),
        (r"only when [^\n]*verification[^\n]*\]\(references/verification\.md\)", "verification-on-demand"),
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
        (r"reuse (?:it|a complete match) unchanged", "complete-match-reuse"),
        (r"partial match.*?propose only .*?changes.*?preserve .*?(?:user-authored|handwritten)", "partial-match-preservation"),
        (r"partial update.*?exact approved patch.*?unchanged preview baseline", "approved-baseline-patch"),
        (r"only permitted update to existing source content", "existing-source-update-boundary"),
        (r"source differs from the baseline.*?stop without writing and preview again", "changed-baseline-stop"),
        (r"same name for an unrelated purpose.*?suggest a new name", "unrelated-collision"),
        (r"existing project conventions.*?(?:coverage gaps|which platforms)", "convention-coverage"),
        (r"no project convention.*?\.agents/skills/<name>/SKILL\.md", "default-shared-source"),
        (r"\.agents/skills/<name>/SKILL\.md", "shared-source-location"),
        (r"\.claude/skills/<name>", "claude-link-location"),
        (r"relative (?:directory )?symlink", "relative-symlink"),
        (r"before preview[^\n]+before writing[^\n]+resolve[^\n]+actual parent[^\n]+source directory", "verify-planned-link-target"),
        (r"never grants? permission", "tools-do-not-authorize"),
        (r"actual command.*?indirect calls", "indirect-call-inspection"),
        (r"automatically.*?only.*?authorized, read-only, and .*?no side effects", "safe-auto-check"),
        (r"pending verification.*?credentials.*?environment.*?approval.*?side effect", "pending-reasons"),
        (r"clarify the failure.*?correct.*?recheck.*?(?:or stop|stop)", "failure-handling"),
        (r"keep validation history only in the conversation.*?redact", "chat-only-redacted-history"),
        (r"do not (?:save|store|persist).*?validation history.*?local evidence", "no-persisted-validation-history"),
        (r"durable limitations.*?generated skill", "durable-limitations"),
        (r"never (?:store|authorizes?).*?(?:secrets|deployment)", "no-secrets-or-release-authority"),
        (r"name.*?trigger.*?location.*?links.*?main steps.*?results.*?differences", "write-preview"),
        (r"write only after explicit confirmation", "explicit-confirmation"),
        (r"cancellation makes no changes", "cancellation-noop"),
        (r"draft changes.*?confirmation again", "changed-draft-reconfirm"),
        (r"recheck conflicts and changes.*?before writing", "prewrite-recheck"),
        (r"single safe path component", "safe-path-component"),
        (r"actual parent director.*?inside the project", "contained-parent-path"),
        (r"inspect .*?link itself", "inspect-link-itself"),
        (r"changed path.*?escaping path.*?unknown target.*?conflict.*?dangling link.*?wrong place", "unsafe-stop-cases"),
        (r"content already matches.*?missing.*?link-only.*?recheck.*?create only.*?missing link.*?parent director", "link-only-repair"),
        (r"creating a new destination.*?occupied.*?dangling symlink.*?point(?:s|ing) elsewhere.*?without overwriting", "new-destination-conflicts"),
        (r"never replace a conflict.*?never discard user (?:changes|edits)|never discard user (?:changes|edits).*?never replace a conflict", "never-replace-user-work"),
        (r"verify format, paths, and link targets", "postwrite-verify"),
        (r"symlinks are unsupported.*?keep the source.*?other .*?unavailable", "unsupported-symlink-warning"),
        (r"partial failure.*?completed change.*?do not claim an untested host loaded", "accurate-partial-write"),
        (r"rerun with matching content and correct links makes no changes", "rerun-no-write"),
    ):
        if not re.search(marker, text, re.I | re.S):
            print(f"generator:missing-{label}")
    for marker, label in (
        (r"validation history (?:belongs|stays|is kept).*?ignored local evidence", "validation-history-persisted"),
        (r"When a destination is occupied, a dangling symlink exists, or a symlink points elsewhere", "broad-occupied-destination-ban"),
    ):
        if re.search(marker, text, re.I | re.S):
            print(f"generator:forbidden-{label}")

verification = generator_path.parent / "references/verification.md"
if not verification.is_file():
    print("verification:missing")
else:
    guide = verification.read_text()
    for status, reason in (
        ("PASS", "observed.*matches"),
        ("FAIL", "ran.*failed|observed.*differs"),
        ("BLOCKED", "missing.*prerequisite"),
        ("NOT RUN", "not attempted"),
    ):
        if not re.search(rf"^- {status} — (?:{reason})", guide, re.M | re.I):
            print(f"verification:missing-outcome:{status}")
    for marker, label in (
        (r"SKILL\.md.*?relative.*?references/<scenario>\.md", "scenario-index"),
        (r"preview.*?all affected files.*?recheck.*?before the first write", "batch-preflight"),
        (r"changed.*?stop without writing", "stale-scenario"),
        (r"cleanup.*?only data created in this run and authorized for removal", "cleanup-scope"),
        (r"partial failure.*?completed.*?unfinished.*?broken links", "partial-write"),
    ):
        if not re.search(marker, guide, re.I | re.S):
            print(f"verification:missing-{label}")

if not template_path.is_file():
    print("template:missing")
else:
    text = template_path.read_text()
    for error in metadata_errors("template", text):
        print(error)
    for heading in ("Goal", "Inputs", "Prerequisites", "Permissions", "Steps", "Observable results", "Failure handling", "References"):
        if not re.search(rf"^## {re.escape(heading)}\s*$", text, re.M | re.I):
            print(f"template:missing-section:{heading.lower().replace(' ', '-')}")
    if re.search(r"dev-flow:", text):
        print("template:depends-on-dev-flow")

guide_path = Path("evals/create-project-skill/README.md")
if not guide_path.is_file():
    print("eval-guide:missing")
else:
    guide = guide_path.read_text()
    if "tools/team/skills" not in guide or "../../../.agents/skills/<name>" not in guide:
        print("eval-guide:missing-nested-parent-case")
    if re.search(r"docs/features/|\.eval/|fixture-run\.py", guide):
        print("eval-guide:references-unshipped-fixture")
    if not re.search(r"self-contained.*?procedures.*?without an external harness", guide, re.I | re.S):
        print("eval-guide:not-standalone")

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
