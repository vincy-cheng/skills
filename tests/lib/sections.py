"""tests/lib/sections.py — shared section() helper for the python-based checks.

Imported via a sys.path preamble in the heredocs of tests/checks/*.sh
(run with `python3 -B` so no __pycache__ is written).
"""

import re


def section(text, heading):
    """Body of a `## <heading>` section (heading may carry a trailing title,
    e.g. `## Step 5 — Execute tasks (TDD)`), up to the next `## ` heading."""
    m = re.search(rf"^## {re.escape(heading)}\b[^\n]*\n(.*?)(?=^## |\Z)", text, re.M | re.S)
    return m.group(1) if m else ""


# Check the rules reachable through mandatory instructions, in reading order.
# Ordinary cross-references and optional guidance are not part of the entry.
_REQUIRED = re.compile(
    r"^.+?, read and follow \[[^\]]+\]\((references/[a-z-]+\.md)\)\. Stop if unavailable\.$",
    re.M,
)


def read_skill(path):
    text = path.read_text()
    if path.name != "SKILL.md":
        return text

    def load(match):
        target = path.parent / match.group(1)
        header, separator, body = target.read_text().partition("\n\n")
        if not header.startswith("# ") or not separator or not body.strip():
            raise ValueError(f"invalid required reference: {target}")
        return body.rstrip()

    return _REQUIRED.sub(load, text)
