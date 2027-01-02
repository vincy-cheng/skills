# tests/checks/03-skill-contracts.sh — skill-contract check dispatcher.
# Sources concern-grouped fragments in original contract order; cwd is repo root.
for contract_fragment in \
  01-core-workflow \
  02-review-pr \
  03-model-routing \
  04-codex-implementation \
  05-status-prose-and-review-gates \
  06-git-safeguards \
  07-context-efficiency \
  08-task-outcomes \
  09-create-project-skill \
  10-config \
  11-recurring-work \
  12-retrospective; do
  contract_path="tests/checks/skill-contracts/$contract_fragment.sh"
  [ -f "$contract_path" ] || { echo "FAIL: missing fragment $contract_path"; exit 1; }
  source "$contract_path"
done

# The run index links each feat name to its sibling state file, and Resume
# follows valid links directly before falling back to index recovery.
if index_link_errs=$(python3 -B - 2>&1 <<'PY'
import re
from pathlib import Path
import sys
sys.path.insert(0, "tests/lib")
from sections import read_skill

text = read_skill(Path("skills/new-feature/SKILL.md"))
sections = re.search(r"^### Index file\n(.*?)^## Resume\n(.*?)^## Preflight\b", text, re.M | re.S)
if sections is None:
    raise SystemExit("index-link-check-missing-required-headings")
template, resume = sections.groups()
if not re.search(r"\| \[<feat-name>\]\(<feat-name>\.state\.md\) \|", template):
    print("index-template-no-relative-state-link")
if not re.search(r"open the linked state file directly", resume, re.I):
    print("resume-does-not-open-linked-state-file")
PY
); then
  [ -z "$index_link_errs" ] && ok "run index links names to sibling state files" || bad "run index links missing:$index_link_errs"
else
  bad "run index link check could not run:$index_link_errs"
fi
