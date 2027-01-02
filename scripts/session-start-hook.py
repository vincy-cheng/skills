#!/usr/bin/env python3
"""Conditional SessionStart hook for dev-flow across Claude Code, Codex, and Antigravity."""

import codecs
import json
import os
import stat
import sys

HOST_CLAUDE_CODEX = "claude-codex"
HOST_ANTIGRAVITY = "antigravity"
VALID_HOSTS = (HOST_CLAUDE_CODEX, HOST_ANTIGRAVITY)
OPT_OUT_ENV = "DEV_FLOW_SESSION_HOOK"
OPT_OUT_VALUES = frozenset({"0", "false", "off", "no"})
MAX_DISPLAYED_RUNS = 5
MAX_STATE_FILE_BYTES = 16384
MAX_STDIN_BYTES = 65536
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

SKILL_ROUTING_LINE = (
    "This repo uses dev-flow. Before acting ad hoc, use the matching dev-flow skill "
    "so outputs keep the standard layout: PR -> dev-flow:open-pr, commit -> dev-flow:commit, "
    "issue -> dev-flow:create-github-issue, review -> dev-flow:review, test -> dev-flow:test, "
    "feature/fix -> dev-flow:new-feature, brainstorm -> dev-flow:brainstorm, "
    "plan -> dev-flow:plan, agent docs -> dev-flow:document-structure. Skip for read-only Q&A."
)


def _non_empty_str(value):
    if isinstance(value, str):
        stripped = value.strip()
        if stripped:
            return stripped
    return None


def _parse_host(argv):
    args = sys.argv[1:] if argv is None else list(argv)
    if len(args) == 2 and args[0] == "--host" and args[1] in VALID_HOSTS:
        return args[1]
    if len(args) == 1 and args[0].startswith("--host="):
        host = args[0][7:]
        if host in VALID_HOSTS:
            return host
    return None


def _read_stdin_payload():
    if sys.stdin is None or sys.stdin.isatty():
        return {}
    try:
        raw = sys.stdin.read(MAX_STDIN_BYTES + 1)
    except Exception:
        return {}
    if not raw or len(raw) > MAX_STDIN_BYTES or not raw.strip():
        return {}
    try:
        parsed = json.loads(raw)
    except Exception:
        return {}
    return parsed if isinstance(parsed, dict) else {}


def _resolve_workspace(host):
    if host == HOST_ANTIGRAVITY:
        payload = _read_stdin_payload()
        cwd = _non_empty_str(payload.get("cwd"))
        if cwd is not None:
            return cwd
        workspace_paths = payload.get("workspacePaths")
        if isinstance(workspace_paths, list) and workspace_paths:
            first_path = _non_empty_str(workspace_paths[0])
            if first_path is not None:
                return first_path
        return None

    env_dir = _non_empty_str(os.environ.get("CLAUDE_PROJECT_DIR", ""))
    if env_dir is not None:
        return env_dir

    payload = _read_stdin_payload()
    cwd = _non_empty_str(payload.get("cwd"))
    if cwd is not None:
        return cwd

    return os.getcwd()


def _is_non_symlink_dir(path):
    try:
        return stat.S_ISDIR(os.lstat(path).st_mode)
    except OSError:
        return False


def _is_non_symlink_file(path):
    try:
        return stat.S_ISREG(os.lstat(path).st_mode)
    except OSError:
        return False


def _is_dev_flow_enabled(workspace):
    cfg_dir = os.path.join(workspace, ".dev-flow")
    if _is_non_symlink_dir(cfg_dir) and _is_non_symlink_file(os.path.join(cfg_dir, "config.json")):
        return True
    docs_dir = os.path.join(workspace, "docs")
    features_dir = os.path.join(docs_dir, "features")
    states_dir = os.path.join(features_dir, ".feature-states")
    return (
        _is_non_symlink_dir(docs_dir)
        and _is_non_symlink_dir(features_dir)
        and _is_non_symlink_dir(states_dir)
    )


def _read_bounded_utf8(path):
    flags = os.O_RDONLY | getattr(os, "O_NOFOLLOW", 0) | getattr(os, "O_NONBLOCK", 0)
    fd = os.open(path, flags)
    try:
        st = os.fstat(fd)
        if not stat.S_ISREG(st.st_mode):
            return None
        chunks = []
        remaining = MAX_STATE_FILE_BYTES
        while remaining > 0:
            chunk = os.read(fd, remaining)
            if not chunk:
                break
            chunks.append(chunk)
            remaining -= len(chunk)
    finally:
        os.close(fd)
    raw = b"".join(chunks)
    decoder = codecs.getincrementaldecoder("utf-8")("strict")
    return decoder.decode(raw, final=len(raw) < MAX_STATE_FILE_BYTES)


def _parse_state_file(state_path, safe_feat_re, goal_status_re, updated_re):
    name = os.path.basename(state_path)
    if name == INDEX_STATE_FILE or not name.endswith(STATE_FILE_SUFFIX):
        return None
    feat = name[: -len(STATE_FILE_SUFFIX)]
    if safe_feat_re.fullmatch(feat) is None:
        return None

    try:
        text = _read_bounded_utf8(state_path)
    except (OSError, UnicodeDecodeError):
        return None
    if text is None:
        return None

    status = ""
    updated = ""
    for raw_line in text.splitlines():
        if raw_line.startswith("## "):
            break
        status_match = goal_status_re.match(raw_line)
        if status_match is not None:
            status = status_match.group(1).strip()
            continue
        updated_match = updated_re.match(raw_line)
        if updated_match is not None:
            updated = updated_match.group(1).strip()

    status_norm = status.lower()
    if status_norm not in ACTIVE_STATUSES:
        return None
    return (feat, status_norm, updated)


def _updated_sort_key(updated):
    from datetime import datetime, timezone

    if updated:
        try:
            dt = datetime.fromisoformat(updated.replace(" ", "T", 1))
            if dt.tzinfo is not None:
                return (1, dt.astimezone(timezone.utc).timestamp(), updated)
        except ValueError:
            pass
    return (0, 0.0, updated)


def _collect_active_runs(workspace):
    docs_dir = os.path.join(workspace, "docs")
    features_dir = os.path.join(docs_dir, "features")
    states_dir = os.path.join(features_dir, ".feature-states")
    if not (
        _is_non_symlink_dir(docs_dir)
        and _is_non_symlink_dir(features_dir)
        and _is_non_symlink_dir(states_dir)
    ):
        return []

    try:
        names = os.listdir(states_dir)
    except OSError:
        return []

    import re

    safe_feat_re = re.compile(r"^[A-Za-z0-9._-]{1,80}$")
    goal_status_re = re.compile(r"^- \*\*Goal status:\*\*\s+(\S+)\s*$")
    updated_re = re.compile(r"^- \*\*Updated:\*\*\s+(.+?)\s*$")

    runs = []
    for name in names:
        if not name.endswith(STATE_FILE_SUFFIX):
            continue
        parsed = _parse_state_file(
            os.path.join(states_dir, name), safe_feat_re, goal_status_re, updated_re
        )
        if parsed is not None:
            runs.append(parsed)

    # Sort tie-breaker ascending by feat name first, then primary key descending by Updated.
    runs.sort(key=lambda run: run[0])
    runs.sort(key=lambda run: _updated_sort_key(run[2]), reverse=True)
    return runs


def _build_message(workspace):
    active_runs = _collect_active_runs(workspace)
    if not active_runs:
        return SKILL_ROUTING_LINE

    shown = active_runs[:MAX_DISPLAYED_RUNS]
    summary = ", ".join(f"{feat} ({status})" for feat, status, _ in shown)
    extra = len(active_runs) - MAX_DISPLAYED_RUNS
    suffix = f" (+{extra} more)" if extra > 0 else ""
    return f"{SKILL_ROUTING_LINE}\nActive dev-flow runs: {summary}{suffix}"


def _format_host_output(host, message):
    if host == HOST_ANTIGRAVITY:
        return {"injectSteps": [{"systemMessage": {"systemMessage": message}}]}
    return {
        "hookSpecificOutput": {
            "hookEventName": "SessionStart",
            "additionalContext": message,
        }
    }


def _run(argv=None):
    host = _parse_host(argv)
    if host is None:
        return {}
    if os.environ.get(OPT_OUT_ENV, "").strip().lower() in OPT_OUT_VALUES:
        return {}

    workspace = _resolve_workspace(host)
    if workspace is None or not _is_dev_flow_enabled(workspace):
        return {}

    message = _build_message(workspace)
    return _format_host_output(host, message)


def main():
    try:
        output = _run()
    except Exception:
        output = {}
    print(json.dumps(output))
    return 0


if __name__ == "__main__":
    sys.exit(main())
