#!/usr/bin/env python3
"""Conditional SessionStart hook for dev-flow across Claude Code, Codex, and Antigravity."""

from __future__ import annotations

import argparse
import json
import os
import re
import stat
import sys
from pathlib import Path
from typing import Any

HOST_CLAUDE_CODEX = "claude-codex"
HOST_ANTIGRAVITY = "antigravity"
OPT_OUT_ENV = "DEV_FLOW_SESSION_HOOK"
OPT_OUT_VALUE = "0"
MAX_DISPLAYED_RUNS = 5
MAX_STATE_FILE_BYTES = 16384
STATE_FILE_SUFFIX = ".state.md"
INDEX_STATE_FILE = ".state.md"
ACTIVE_STATUSES = frozenset(
    {
        "fresh",
        "brainstorm",
        "spec",
        "planning",
        "issue",
        "execute",
        "test",
        "review",
        "doc-fix",
        "pr-review",
        "merged",
    }
)
SAFE_FEAT_RE = re.compile(r"^[A-Za-z0-9._-]{1,80}$")

SKILL_ROUTING_LINE = (
    "This repo uses dev-flow. Before acting ad hoc, use the matching dev-flow skill "
    "so outputs keep the standard layout: PR -> dev-flow:open-pr, commit -> dev-flow:commit, "
    "issue -> dev-flow:create-github-issue, review -> dev-flow:review, test -> dev-flow:test, "
    "feature/fix -> dev-flow:new-feature, brainstorm -> dev-flow:brainstorm, "
    "plan -> dev-flow:plan, agent docs -> dev-flow:document-structure. Skip for read-only Q&A."
)

GOAL_STATUS_RE = re.compile(r"^- \*\*Goal status:\*\*\s+(\S+)\s*$")
UPDATED_RE = re.compile(r"^- \*\*Updated:\*\*\s+(.+?)\s*$")


def _non_empty_str(value: Any) -> str | None:
    if isinstance(value, str):
        stripped = value.strip()
        if stripped:
            return stripped
    return None


def _read_stdin_payload() -> dict[str, Any]:
    if sys.stdin is None or sys.stdin.isatty():
        return {}
    try:
        raw = sys.stdin.read()
    except Exception:
        return {}
    if not raw or not raw.strip():
        return {}
    try:
        parsed = json.loads(raw)
    except Exception:
        return {}
    return parsed if isinstance(parsed, dict) else {}


def _resolve_workspace(host: str, payload: dict[str, Any]) -> Path | None:
    if host == HOST_ANTIGRAVITY:
        cwd = _non_empty_str(payload.get("cwd"))
        if cwd is not None:
            return Path(cwd)
        workspace_paths = payload.get("workspacePaths")
        if isinstance(workspace_paths, list) and workspace_paths:
            first_path = _non_empty_str(workspace_paths[0])
            if first_path is not None:
                return Path(first_path)
        return None

    env_dir = _non_empty_str(os.environ.get("CLAUDE_PROJECT_DIR", ""))
    if env_dir is not None:
        return Path(env_dir)

    cwd = _non_empty_str(payload.get("cwd"))
    if cwd is not None:
        return Path(cwd)

    return Path(os.getcwd())


def _is_dev_flow_enabled(workspace: Path) -> bool:
    config_file = workspace / ".dev-flow" / "config.json"
    states_dir = workspace / "docs" / "features" / ".feature-states"
    try:
        return config_file.is_file() or states_dir.is_dir()
    except OSError:
        return False


def _parse_state_file(state_path: Path) -> tuple[str, str, str] | None:
    name = state_path.name
    if name == INDEX_STATE_FILE or not name.endswith(STATE_FILE_SUFFIX):
        return None
    feat = name[: -len(STATE_FILE_SUFFIX)]
    if SAFE_FEAT_RE.fullmatch(feat) is None:
        return None

    try:
        st = os.lstat(state_path)
        if not stat.S_ISREG(st.st_mode):
            return None
        with state_path.open("rb") as fh:
            raw = fh.read(MAX_STATE_FILE_BYTES)
        text = raw.decode("utf-8", errors="strict")
    except (OSError, UnicodeDecodeError):
        return None

    status = ""
    updated = ""
    for raw_line in text.splitlines():
        status_match = GOAL_STATUS_RE.match(raw_line)
        if status_match is not None:
            status = status_match.group(1).strip()
            continue
        updated_match = UPDATED_RE.match(raw_line)
        if updated_match is not None:
            updated = updated_match.group(1).strip()

    status_norm = status.lower()
    if status_norm not in ACTIVE_STATUSES:
        return None
    return (feat, status_norm, updated)


def _collect_active_runs(workspace: Path) -> list[tuple[str, str, str]]:
    docs_dir = workspace / "docs"
    features_dir = docs_dir / "features"
    states_dir = features_dir / ".feature-states"
    try:
        for ancestor in (docs_dir, features_dir, states_dir):
            if ancestor.is_symlink():
                return []
            st = os.lstat(ancestor)
            if not stat.S_ISDIR(st.st_mode):
                return []
        entries = list(states_dir.glob(f"*{STATE_FILE_SUFFIX}"))
    except OSError:
        return []

    runs: list[tuple[str, str, str]] = []
    for entry in entries:
        parsed = _parse_state_file(entry)
        if parsed is not None:
            runs.append(parsed)

    # Sort tie-breaker ascending by feat name first, then primary key descending by Updated.
    runs.sort(key=lambda run: run[0])
    runs.sort(key=lambda run: run[2], reverse=True)
    return runs


def _build_message(workspace: Path) -> str:
    active_runs = _collect_active_runs(workspace)
    if not active_runs:
        return SKILL_ROUTING_LINE

    shown = active_runs[:MAX_DISPLAYED_RUNS]
    summary = ", ".join(f"{feat} ({status})" for feat, status, _ in shown)
    extra = len(active_runs) - MAX_DISPLAYED_RUNS
    suffix = f" (+{extra} more)" if extra > 0 else ""
    return f"{SKILL_ROUTING_LINE}\nActive dev-flow runs: {summary}{suffix}"


def _format_host_output(host: str, message: str) -> dict[str, Any]:
    if host == HOST_ANTIGRAVITY:
        return {"injectSteps": [{"systemMessage": {"systemMessage": message}}]}
    return {
        "hookSpecificOutput": {
            "hookEventName": "SessionStart",
            "additionalContext": message,
        }
    }


def _parse_args(argv: list[str] | None = None) -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="Conditional dev-flow SessionStart hook")
    parser.add_argument(
        "--host",
        required=True,
        choices=(HOST_CLAUDE_CODEX, HOST_ANTIGRAVITY),
        help="Target host output format",
    )
    return parser.parse_args(argv)


def _run(argv: list[str] | None = None) -> dict[str, Any]:
    args = _parse_args(argv)
    if os.environ.get(OPT_OUT_ENV) == OPT_OUT_VALUE:
        return {}

    payload = _read_stdin_payload()
    workspace = _resolve_workspace(args.host, payload)
    if workspace is None or not _is_dev_flow_enabled(workspace):
        return {}

    message = _build_message(workspace)
    return _format_host_output(args.host, message)


def main() -> int:
    try:
        output = _run()
    except Exception:
        output = {}
    print(json.dumps(output))
    return 0


if __name__ == "__main__":
    sys.exit(main())
