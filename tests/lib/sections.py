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
    r"^.+?, read and follow \[[^\]]+\]\((references/[a-z-]+\.md(?:#[a-z0-9-]+)?)\)\. Stop if unavailable\.$",
    re.M,
)


def _slug(heading):
    return re.sub(r"[^a-z0-9 -]", "", heading.lower()).strip().replace(" ", "-")


def _extract_subsection(text, anchor):
    matches = list(re.finditer(r"^### ([^\n]+)\n", text, re.M))
    for i, m in enumerate(matches):
        slug = re.sub(r"-+", "-", _slug(m.group(1)))
        if slug == anchor:
            start = m.end()
            end = matches[i + 1].start() if i + 1 < len(matches) else len(text)
            body = text[start:end].strip()
            if not body:
                raise ValueError(f"empty required reference section: #{anchor}")
            return body
    raise ValueError(f"missing required reference section: #{anchor}")


def read_skill(path):
    text = path.read_text()
    if path.name != "SKILL.md":
        return text

    def load(match):
        rel_path, _, anchor = match.group(1).partition("#")
        target = path.parent / rel_path
        raw = target.read_text()
        if anchor:
            return _extract_subsection(raw, anchor)
        header, separator, body = raw.partition("\n\n")
        if not header.startswith("# ") or not separator or not body.strip():
            raise ValueError(f"invalid required reference: {target}")
        return body.rstrip()

    return _REQUIRED.sub(load, text)
