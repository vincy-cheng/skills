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


def preferences(defaults, project, host, explain=False):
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
            field = f"{section}.{name}"
            if explain and field in sources:
                result.setdefault("overrides", {})[field] = sources[field]
            target[name] = value
            sources[field] = f"{prefix}.{key}.{name}"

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


def valid_route(route, role, host):
    if route == "session" or (route == "inline" and role == "implementer"):
        return True
    lane, _, value = route.partition(":")
    if not value or value != value.strip() or not value.isprintable():
        return False
    if lane == "native":
        return host == "antigravity" and value in ("inherit", "flash", "pro")
    if lane == "cli":
        tool, _, model = value.partition("/")
        return bool(tool and model and tool == tool.strip() and model == model.strip())
    return lane == "codex" or (lane == "claude" and host == "claude")


def expand(settings, request, role, source):
    if ".codex_reviewers." in source or source == f"project.codex_{role}_model":
        # These legacy fields hold literal IDs, including embedded colons.
        return "codex:" + request, None
    if not request.startswith("alias:"):
        return request, None
    key = request[6:]
    for section in ("host_models", "models"):
        if key in settings[section] and key and key == key.strip():
            return settings[section][key], settings["sources"][f"{section}.{key}"]
    raise ConfigError(f"invalid alias in {source}")


def candidates(settings, project, host, step, role, saved):
    sources = settings["sources"]
    if role == "reviewer":
        for group in ("reviewers", "shared_reviewers"):
            if step in settings[group]:
                yield "group", sources[f"{group}.{step}"], settings[group][step]
    if saved:
        yield "saved", "run", []
        return
    if role in settings["host_roles"]:
        yield "default", sources[f"host_roles.{role}"], [settings["host_roles"][role]]
    request = settings["roles"].get(role)
    if request and request.startswith(("codex:", "alias:")):
        yield "default", sources[f"roles.{role}"], [request]
    elif request and not valid_route(request, role, "claude"):
        yield "invalid", sources[f"roles.{role}"], [request]
    elif request and (host == "claude" or (
        host == "codex" and role != "reviewer" and
        (request == "inline" or request.startswith("cli:"))
    )):
        yield "legacy", sources[f"roles.{role}"], [request]
    key = f"codex_{role}_model"
    if host == "codex" and key in project:
        yield "legacy", "project." + key, [project[key]]
    yield "default", "session", ["session"]


def resolve(settings, project, host, step, role, saved=False, explain=False):
    options = candidates(settings, project, host, step, role, saved)
    kind, source, requests = next(options)
    routes = []
    sources = [source]
    for request in requests:
        if not isinstance(request, str) or not request or request.strip() != request:
            raise ConfigError(f"invalid selection in {source}")
        route, origin = expand(settings, request, role, source)
        if kind == "invalid" or not valid_route(route, role, host) or route in routes:
            raise ConfigError(f"invalid or duplicate route in {source}")
        routes.append(route)
        if origin:
            sources.append(origin)
    result = dict(role=role, kind=kind, routes=routes, sources=sources)
    if explain:
        result["requests"] = requests
        shadowed = [item[1] for item in options if item[1] != "session"]
        for field, previous in settings.get("overrides", {}).items():
            if settings["sources"][field] in sources + shadowed:
                shadowed.append(previous)
        result["overridden_sources"] = shadowed
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", choices=("show", "resolve"))
    parser.add_argument("--repo", required=True, type=Path)
    parser.add_argument("--host", required=True, choices=HOSTS)
    parser.add_argument("--step", choices=(*STEPS, "execute", "test"))
    parser.add_argument("--role", choices=ROLES)
    parser.add_argument("--saved", action="store_true")
    parser.add_argument("--explain", action="store_true")
    args = parser.parse_args()
    try:
        if not args.repo.is_dir():
            raise ConfigError("missing project directory")
        defaults, project = read_layers(args.repo)
        result = preferences(defaults, project, args.host, args.explain)
        if args.action == "resolve":
            expected = {"execute": "implementer", "test": "tester"}.get(args.step, "reviewer")
            if not args.step or args.role != expected:
                raise ConfigError("invalid step and role")
            result = resolve(result, project, args.host, args.step, args.role,
                             args.saved, args.explain)
    except ConfigError as exc:
        print(exc, file=sys.stderr)
        return 1
    print(json.dumps(result, sort_keys=True))
    return 0


if __name__ == "__main__":
    sys.exit(main())
