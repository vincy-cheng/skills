#!/usr/bin/env python3
"""Read dev-flow routing preferences without executing any configured tool."""
import argparse
import json
import os
from pathlib import Path
import sys

HOSTS = ("codex", "claude", "antigravity")
ROLES = ("implementer", "tester", "reviewer")
STEPS = ("red_team", "plan_review", "main_review", "focused_review")
LEGACY_GROUPS = {"claude": "reviewers", "codex": "codex_reviewers"}
GLOBAL_KEYS = {"models", "roles", "shared_reviewers", "hosts", *LEGACY_GROUPS.values()}


class ConfigError(ValueError):
    pass


def unique_object(pairs):
    result = {}
    for key, value in pairs:
        if key in result:
            raise ConfigError("duplicate JSON key")
        result[key] = value
    return result


def mapping(value, label, allowed=None):
    if not isinstance(value, dict) or (allowed is not None and set(value).difference(allowed)):
        raise ConfigError(f"invalid {label}")
    return value


def read_config(path, scope):
    try:
        text = path.read_text(encoding="utf-8")
    except FileNotFoundError:
        if not path.is_symlink():
            return {}
        raise ConfigError(f"dangling {scope} config")
    except (OSError, UnicodeError):
        raise ConfigError(f"unreadable {scope} config")
    try:
        return mapping(json.loads(text, object_pairs_hook=unique_object), scope)
    except ConfigError as exc:
        raise ConfigError(f"{scope}: {exc}") from None
    except (ValueError, RecursionError):
        raise ConfigError(f"invalid {scope} JSON") from None


def read_layers(repo):
    project = read_config(repo / ".dev-flow/config.json", "project")
    inherit = project.get("inherit_global", True)
    if not isinstance(inherit, bool):
        raise ConfigError("invalid project.inherit_global")
    defaults = {}
    if inherit:
        directory = Path(os.environ.get("XDG_CONFIG_HOME", ""))
        if not directory.is_absolute():
            directory = Path.home() / ".config"
        defaults = read_config(directory / "dev-flow/config.json", "global")
        mapping(defaults, "global preferences", GLOBAL_KEYS)
    return defaults, project


def preferences(defaults, project, host):
    """Keep shared and host-specific settings separate until route selection."""
    sources = {}
    result = {"sources": sources}

    def merge(section, obj, key, prefix, allowed=None):
        values = mapping(obj.get(key, {}), f"{prefix}.{key}", allowed)
        target = result.setdefault(section, {})
        for name, value in values.items():
            routes = value if allowed == STEPS else [value]
            if not isinstance(routes, list) or not routes or any(
                not isinstance(route, str) or not route or route.strip() != route
                for route in routes
            ):
                raise ConfigError(f"invalid value in {prefix}.{key}")
            target[name] = value
            sources[f"{section}.{name}"] = f"{prefix}.{key}.{name}"

    for scope, layer in (("global", defaults), ("project", project)):
        hosts = mapping(layer.get("hosts", {}), scope + ".hosts", HOSTS)
        prefix = f"{scope}.hosts.{host}"
        active = mapping(hosts.get(host, {}), prefix, ("roles", "models", "reviewers"))
        merge("models", layer, "models", scope)
        merge("roles", layer, "roles", scope, ROLES)
        merge("shared_reviewers", layer, "shared_reviewers", scope, STEPS)
        merge("host_models", active, "models", prefix)
        merge("host_roles", active, "roles", prefix, ROLES)
        merge("reviewers", active, "reviewers", prefix, STEPS)
        key = LEGACY_GROUPS.get(host)
        if key in layer:
            legacy = mapping(layer[key], f"{scope}.{key}", STEPS)
            groups = active.get("reviewers", {})
            for step in legacy.keys() & groups.keys():
                if legacy[step] != groups[step]:
                    raise ConfigError(f"conflicting {scope} groups for {step}")
            merge("reviewers", layer, key, scope, STEPS)
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", choices=("show",))
    parser.add_argument("--repo", required=True, type=Path)
    parser.add_argument("--host", required=True, choices=HOSTS)
    args = parser.parse_args()
    try:
        if not args.repo.is_dir():
            raise ConfigError("missing project directory")
        result = preferences(*read_layers(args.repo), args.host)
    except ConfigError as exc:
        print(exc, file=sys.stderr)
        return 1
    print(json.dumps(result, sort_keys=True))
    return 0


if __name__ == "__main__":
    sys.exit(main())
