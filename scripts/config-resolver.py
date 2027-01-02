#!/usr/bin/env python3
"""Read dev-flow routing preferences without executing any configured tool."""
import argparse
import json
import os
from pathlib import Path
import stat
import sys

HOSTS = ("codex", "claude", "antigravity")
ROLES = ("implementer", "tester", "reviewer")
STEPS = ("red_team", "plan_review", "main_review", "focused_review")
LEGACY_GROUPS = {"claude": "reviewers", "codex": "codex_reviewers"}
LEGACY_ROLE_KEYS = frozenset(f"codex_{role}_model" for role in ROLES)
GLOBAL_KEYS = {"models", "roles", "shared_reviewers", "hosts", *LEGACY_GROUPS.values()}
MAX_CONFIG_BYTES = 262144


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
    if not hasattr(os, "O_NOFOLLOW") or os.open not in os.supports_dir_fd:
        raise ConfigError(f"safe {scope} config access unavailable")
    try:
        # Pin the config directory so a rename cannot redirect the file lookup.
        directory = os.open(path.parent, os.O_RDONLY | os.O_DIRECTORY | os.O_NOFOLLOW)
        try:
            before = os.stat(path.name, dir_fd=directory, follow_symlinks=False)
            if not stat.S_ISREG(before.st_mode):
                raise ConfigError(f"unreadable {scope} config")
            flags = os.O_RDONLY | os.O_NOFOLLOW | os.O_NONBLOCK
            try:
                fd = os.open(path.name, flags, dir_fd=directory)
            except FileNotFoundError:
                raise ConfigError(f"changed {scope} config") from None
            with os.fdopen(fd, encoding="utf-8") as stream:
                opened = os.fstat(stream.fileno())
                if (not stat.S_ISREG(opened.st_mode)
                        or not os.path.samestat(before, opened)
                        or opened.st_size > MAX_CONFIG_BYTES):
                    raise ConfigError(f"changed {scope} config")
                text = stream.read(MAX_CONFIG_BYTES + 1)
                if len(text) > MAX_CONFIG_BYTES:
                    raise ConfigError(f"unreadable {scope} config")
        finally:
            os.close(directory)
    except FileNotFoundError:
        return {}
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
            field = f"{section}.{name}"
            history = None
            if explain and field in sources:
                history = result.setdefault("overrides", {}).setdefault(field, {})
                history[sources[field]] = target[name]
            if (host == "codex" and section == "roles" and name == "reviewer"
                    and not (isinstance(value, str) and value.startswith(("codex:", "alias:")))):
                # Legacy Claude reviewer lanes, even malformed ones, never select Codex.
                if history and isinstance(value, str) and valid_route(value, name, "claude"):
                    history[f"{prefix}.{key}.{name}"] = value
                target.pop(name, None)
                sources.pop(field, None)
                continue
            routes = value if allowed == STEPS else [value]
            if not isinstance(routes, list) or not routes or any(
                not isinstance(route, str) or not route or route.strip() != route
                for route in routes
            ):
                raise ConfigError(f"invalid value in {prefix}.{key}")
            if scope == "global":
                for route in routes:
                    if route.startswith("cli:"):
                        tool = route[4:].partition("/")[0]
                        if tool != "codex":
                            raise ConfigError(f"custom cli route not allowed in {prefix}.{key}")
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
            merge("reviewers", layer, key, scope, STEPS)
            for step in legacy.keys() & groups.keys():
                routes = legacy[step]
                if host == "codex":
                    routes = ["codex:" + model for model in routes]
                if routes != groups[step]:
                    raise ConfigError(f"conflicting {scope} groups for {step}")
    for section in ("models", "host_models"):
        for name, route in result.get(section, {}).items():
            if not name.strip() or name != name.strip() or not any(
                valid_route(route, role, h)
                for h in (HOSTS if section == "models" else (host,))
                for role in ROLES
            ):
                raise ConfigError("invalid model alias definition")
    if host == "codex":
        legacy_roles = {}
        for role in ROLES:
            key = f"codex_{role}_model"
            if key in project:
                value = project[key]
                valid_legacy = (isinstance(value, str) and bool(value)
                                and value == value.strip() and value.isprintable())
                legacy_roles[role] = value if valid_legacy else None
                sources[f"legacy_roles.{role}"] = f"project.{key}"
        if legacy_roles:
            result["legacy_roles"] = legacy_roles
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
        if host == "codex" and role == "reviewer":
            return False
        tool, _, model = value.partition("/")
        return bool(tool and model and tool == tool.strip() and model == model.strip()
                    and not any(c.isspace() for c in tool))
    return (lane == "codex"
            or (lane == "claude" and host == "claude")
            or (lane == "antigravity" and host == "antigravity"))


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
    ) or (
        host == "antigravity" and role == "implementer" and request == "inline"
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
    shadowed = {}
    for request in requests:
        if not isinstance(request, str) or not request or request.strip() != request:
            raise ConfigError(f"invalid selection in {source}")
        route, origin = expand(settings, request, role, source)
        if kind == "invalid" or not valid_route(route, role, host) or route in routes:
            raise ConfigError(f"invalid or duplicate route in {source}")
        routes.append(route)
        if origin:
            sources.append(origin)
            if explain:
                name = request[6:]
                shared = settings["sources"].get(f"models.{name}")
                if shared and shared != origin:
                    shadowed[shared] = settings["models"][name]
    result = dict(role=role, kind=kind, routes=routes, sources=sources)
    if explain:
        result["requests"] = requests
        for option, key, values in options:
            if key in ("session", "run"):
                continue
            value = values if option == "group" else values[0]
            if option == "legacy" and not isinstance(value, str):
                value = None
            shadowed[key] = value
        for field, history in settings.get("overrides", {}).items():
            current = settings["sources"].get(field)
            # A project lane can mask a shared default without being a host candidate.
            if field == f"roles.{role}" and not saved and current not in sources:
                if current:
                    shadowed[current] = settings["roles"][role]
                shadowed.update(history)
                continue
            if current in sources or current in shadowed:
                shadowed.update(history)
        result["overridden_sources"] = list(shadowed)
        result["overridden_values"] = shadowed
    return result


def matrix(defaults, project):
    """Return all role defaults (including the fallback reviewer) and groups."""
    rows = {}
    for host in HOSTS:
        settings = preferences(defaults, project, host)
        for section in ("models", "host_models"):
            for name, route in settings[section].items():
                if not name.strip() or name != name.strip() or not any(
                    valid_route(route, role, h)
                    for h in (HOSTS if section == "models" else (host,))
                    for role in ROLES
                ):
                    raise ConfigError("invalid model alias definition")
        for step, role in (("execute", "implementer"), ("test", "tester"),
                           ("reviewer", "reviewer"), *((s, "reviewer") for s in STEPS)):
            rows[f"{host}.{step}"] = resolve(settings, project, host, step, role)
    return rows


def same_selection(before, after):
    return all(row["routes"] == after[key]["routes"] and
               row["kind"] == after[key]["kind"] for key, row in before.items())


def preference_paths(config):
    for key in sorted(LEGACY_ROLE_KEYS):
        if key in config:
            yield [key]
    for section in ("models", "roles", "shared_reviewers", "codex_reviewers", "reviewers"):
        for key in config.get(section, {}):
            yield [section, key]
    for host, obj in config.get("hosts", {}).items():
        for section in ("models", "roles", "reviewers"):
            for key in obj.get(section, {}):
                yield ["hosts", host, section, key]


def get_parent(config, path):
    for key in path[:-1]:
        config = config.get(key, {})
    return config


def validate_path(path, scope="project"):
    if len(path) == 1:
        if scope == "project" and (path[0] in LEGACY_ROLE_KEYS or path[0] == "inherit_global"):
            return
        raise ConfigError("invalid preference path")
    shared = len(path) == 2 and path[0] in GLOBAL_KEYS - {"hosts"}
    specific = (len(path) == 4 and path[0] == "hosts" and path[1] in HOSTS
                and path[2] in ("models", "roles", "reviewers"))
    if not (shared or specific) or not path[-1] or path[-1] != path[-1].strip():
        raise ConfigError("invalid preference path")
    section, key = path[-2:]
    if section != "models" and key not in (ROLES if section == "roles" else STEPS):
        raise ConfigError("invalid preference field")


def apply_set(defaults, project, target, setting, scope="project"):
    validate_path(setting, scope)
    parent = target
    for key in setting[:-1]:
        parent = parent.setdefault(key, {})
    try:
        raw = sys.stdin.read(MAX_CONFIG_BYTES + 1)
        if len(raw) > MAX_CONFIG_BYTES:
            raise ConfigError("invalid setting JSON")
        value = json.loads(raw, object_pairs_hook=unique_object)
    except (ValueError, RecursionError):
        raise ConfigError("invalid setting JSON") from None
    if len(setting) == 1:
        if setting[0] == "inherit_global" and not isinstance(value, bool):
            raise ConfigError("invalid project.inherit_global")
        if setting[0] in LEGACY_ROLE_KEYS and (
            not isinstance(value, str) or not value or value != value.strip() or not value.isprintable()
        ):
            raise ConfigError(f"invalid value in project.{setting[0]}")
    changed = []
    if setting[-1] not in parent or parent[setting[-1]] != value:
        changed = setting
        parent[setting[-1]] = value
    effective_defaults = defaults if project.get("inherit_global", True) else {}
    return changed, [], matrix(effective_defaults, project)


def apply_reset(defaults, project, target, reset, before, scope="project"):
    validate_path(reset, scope)
    parent = get_parent(target, reset)
    key = reset[-1]
    if key not in parent:
        if before is None:
            raise ConfigError("invalid existing configuration")
        return [], [], before
    old = parent.pop(key)
    try:
        effective_defaults = defaults if project.get("inherit_global", True) else {}
        after = matrix(effective_defaults, project)
    except ConfigError:
        parent[key] = old
        raise
    return [], [reset], after


def _has_inherited_equivalent(defaults, path):
    key = path[-1]
    if len(path) == 1 and key in LEGACY_ROLE_KEYS:
        role = key[len("codex_"):-len("_model")]
        return (role in defaults.get("roles", {})
                or role in defaults.get("hosts", {}).get("codex", {}).get("roles", {}))
    if len(path) == 2 and path[0] in LEGACY_GROUPS.values():
        host = "codex" if path[0] == "codex_reviewers" else "claude"
        return (key in defaults.get(path[0], {})
                or key in defaults.get("hosts", {}).get(host, {}).get("reviewers", {})
                or key in defaults.get("shared_reviewers", {}))
    return key in get_parent(defaults, path)


def apply_migrate(defaults, project, target, before):
    after = before
    removed = []
    for path in list(preference_paths(target)):
        parent = get_parent(target, path)
        key = path[-1]
        if key not in parent or not _has_inherited_equivalent(defaults, path):
            continue
        inherited = get_parent(defaults, path)
        # Don't infer equivalence from a hidden or unused project choice.
        source = "project." + ".".join(path)
        active = any(source in row["sources"] for row in after.values())
        same_raw = key in inherited and parent[key] == inherited[key]
        if not same_raw and (not active or (len(path) >= 2 and path[-2] == "models")):
            continue
        old = parent.pop(key)
        try:
            proposed = matrix(defaults, project)
        except ConfigError:
            parent[key] = old
            continue
        if same_selection(before, proposed):
            removed.append(path)
            after = proposed
        else:
            parent[key] = old
    return [], removed, after


def preview(defaults, project, scope, reset, setting):
    if scope == "global" and not project.get("inherit_global", True):
        raise ConfigError("global inheritance disabled")
    if scope == "global" and not (reset or setting):
        raise ConfigError("migrate applies to project settings only")
    if setting or reset:
        try:
            before = matrix(defaults, project)
        except ConfigError:
            before = None
    else:
        before = matrix(defaults, project)
    target = project if scope == "project" else defaults
    if setting:
        changed, removed, after = apply_set(defaults, project, target, setting, scope)
    elif reset:
        changed, removed, after = apply_reset(defaults, project, target, reset, before, scope)
    else:
        changed, removed, after = apply_migrate(defaults, project, target, before)
    if scope == "global" and (changed or removed):
        # Project overrides must not hide invalid defaults from other projects.
        matrix(defaults, {})
    if before is None:
        changes = {k: {"before": None, "after": v} for k, v in after.items()}
        equivalent = False
    else:
        changes = {k: {"before": v, "after": after[k]} for k, v in before.items()
                   if v != after[k]}
        equivalent = same_selection(before, after)
    return dict(scope=scope, set=changed, remove=removed, equivalent=equivalent,
                changes=changes)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", choices=("show", "resolve", "preview"))
    parser.add_argument("--repo", required=True, type=Path)
    parser.add_argument("--host", choices=HOSTS)
    parser.add_argument("--scope", choices=("project", "global"), default="project")
    edits = parser.add_mutually_exclusive_group()
    edits.add_argument("--migrate", action="store_true")
    edits.add_argument("--reset", nargs="+")
    edits.add_argument("--set", dest="setting", nargs="+")
    parser.add_argument("--step", choices=(*STEPS, "execute", "test", "reviewer"))
    parser.add_argument("--role", choices=ROLES)
    parser.add_argument("--saved", action="store_true")
    parser.add_argument("--explain", action="store_true")
    args = parser.parse_args()
    try:
        if not args.repo.is_dir():
            raise ConfigError("missing project directory")
        defaults, project = read_layers(args.repo)
        if args.action == "preview":
            if not (args.migrate or args.reset or args.setting):
                raise ConfigError("preview requires --migrate, --reset or --set")
            result = preview(defaults, project, args.scope, args.reset, args.setting)
        else:
            if not args.host or args.migrate or args.reset or args.setting:
                raise ConfigError("select a host and omit edit options")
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
