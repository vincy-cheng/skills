"""Exercise the resolver in disposable projects without reading user settings."""
import contextlib
import importlib.util
import io
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest
from unittest import mock

SCRIPT = Path(__file__).resolve().parents[1] / "scripts" / "config-resolver.py"
_SPEC = importlib.util.spec_from_file_location("config_resolver", SCRIPT)
RESOLVER = importlib.util.module_from_spec(_SPEC)
_SPEC.loader.exec_module(RESOLVER)


class ResolverTests(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.home = Path(temp.name)
        self.global_file = self.home / "xdg/dev-flow/config.json"
        self.repo = self.home / "project"
        self.local = self.repo / ".dev-flow/config.json"
        self.repo.mkdir()
        self.env = dict(os.environ, HOME=str(self.home), XDG_CONFIG_HOME=str(self.home / "xdg"))

    def write(self, path, data):
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(json.dumps(data), encoding="utf-8")

    def call(self, *args, host="codex", repo=None, error=None, value=None):
        argv = [str(SCRIPT), *(args or ["show"]), "--repo",
                str(repo or self.repo), "--host", host]
        stdout = io.StringIO()
        stderr = io.StringIO()
        stdin = io.StringIO(value or "")
        with mock.patch.dict(os.environ, self.env, clear=True), \
             mock.patch.object(sys, "argv", argv), \
             mock.patch.object(sys, "stdin", stdin), \
             contextlib.redirect_stdout(stdout), \
             contextlib.redirect_stderr(stderr):
            try:
                rc = RESOLVER.main()
            except SystemExit as exc:
                rc = exc.code if isinstance(exc.code, int) else 1
        out = stdout.getvalue()
        err = stderr.getvalue()
        if error:
            self.assertNotEqual(rc, 0)
            self.assertIn(error, err)
            self.assertNotIn("SECRET", err + out)
            self.assertEqual(out, "")
            return
        self.assertEqual(rc, 0, err)
        return json.loads(out)

    def test_layering_and_source(self):
        self.write(self.global_file, {
            "hosts": {"codex": {"reviewers": {
                "main_review": ["codex:a", "codex:b"], "red_team": ["codex:b"]}}},
            "models": {"fast": "codex:a", "slow": "codex:b"},
        })
        self.write(self.local, {"models": {"fast": "codex:c"}, "unknown": "SECRET",
                                "codex_reviewers": {"main_review": ["local"]}})
        before = self.local.read_bytes()
        data = self.call()
        self.assertEqual(data["reviewers"], {"main_review": ["local"], "red_team": ["codex:b"]})
        self.assertEqual(data["sources"]["reviewers.main_review"], "project.codex_reviewers.main_review")
        self.assertEqual(data["models"], {"fast": "codex:c", "slow": "codex:b"})
        self.assertNotIn("SECRET", str(data))
        self.assertEqual(self.local.read_bytes(), before)
        other = self.home / "second"
        other.mkdir()
        self.assertEqual(self.call(repo=other)["models"]["fast"], "codex:a")
        self.assertFalse((other / ".dev-flow").exists())

    def test_global_opt_out_and_xdg(self):
        self.write(self.global_file, [])
        self.write(self.local, {"inherit_global": False})
        self.assertEqual(self.call()["roles"], {})
        self.write(self.local, {})
        self.call(error="global")
        self.write(self.home / ".config/dev-flow/config.json", {"roles": {"tester": "codex:test"}})
        for xdg in ("relative", ""):
            self.env["XDG_CONFIG_HOME"] = xdg
            self.assertEqual(self.call()["roles"]["tester"], "codex:test")

    def test_legacy_group_conflict_and_inactive_host(self):
        self.write(self.local, {
            "codex_reviewers": {"main_review": ["old"]},
            "hosts": {"codex": {"reviewers": {"main_review": ["codex:new"]}}},
            "reviewers": {"main_review": ["claude:one"]},
        })
        self.call(error="main_review")
        self.assertEqual(self.call(host="claude")["reviewers"]["main_review"], ["claude:one"])
        self.assertEqual(self.call(host="antigravity")["reviewers"], {})

    def test_reject_invalid_and_secret_global_keys(self):
        for key in ("main_branch", "permissions", "cli_adapters", "token"):
            self.write(self.global_file, {key: "SECRET"})
            self.call(error="global")
        self.write(self.global_file, {})
        for data in ({"inherit_global": 0}, {"roles": []}, {"models": None},
                     {"hosts": {"codex": 3}}, {"shared_reviewers": {"unknown": []}}):
            self.write(self.local, data)
            self.call(error="project")
        self.local.write_text('{"roles":{},"roles":{"tester":"SECRET"}}')
        self.call(error="duplicate")
        self.local.write_text("SECRET")
        self.call(error="project")

    def test_missing_and_unreadable(self):
        self.assertEqual(self.call()["models"], {})
        self.local.mkdir(parents=True)
        self.call(error="project")

    def test_nested_values_cannot_export_secrets_or_mask_bad_groups(self):
        for data in ({"models": {"bad": {"key": "SECRET"}}},
                     {"roles": {"tester": ["SECRET"]}},
                     {"hosts": {"codex": {"reviewers": {"plan_review": "SECRET"}}}},
                     {"shared_reviewers": {"plan_review": []}}):
            self.write(self.global_file, data)
            self.call(error="global")

    def resolve(self, role="reviewer", step="main_review", **kwargs):
        return self.call("resolve", "--role", role, "--step", step, **kwargs)

    def test_group_selection_and_lossless_alias(self):
        model = "codex:vendor/fast:tag"
        for step in ("red_team", "plan_review", "main_review", "focused_review"):
            self.write(self.global_file, {"models": {"f": model},
                       "shared_reviewers": {step: ["alias:f"]}})
            self.write(self.local, {"codex_reviewers": {step: ["local"]},
                                    "roles": {"reviewer": "codex:legacy"}})
            data = self.resolve(step=step)
            self.assertEqual(data["kind"], "group")
            self.assertEqual(data["routes"], ["codex:local"])
            other = self.resolve(host="claude", step=step)
            self.assertEqual(other["routes"], [model])
            self.assertIn("global.models.f", other["sources"])

    def test_host_alias_and_legacy_defaults(self):
        self.write(self.global_file, {
            "models": {"fast": "codex:vendor/new:tag"},
            "hosts": {"antigravity": {"models": {"fast": "native:flash"},
                                      "roles": {"tester": "alias:fast"}}}})
        self.write(self.local, {"roles": {"implementer": "alias:fast", "tester": "codex:old",
                                          "reviewer": "claude:named"},
                                "codex_reviewer_model": "native-id"})
        self.assertEqual(self.resolve("tester", "test", host="antigravity")["routes"], ["native:flash"])
        self.assertEqual(self.resolve("implementer", "execute")["routes"], ["codex:vendor/new:tag"])
        self.assertEqual(self.resolve()["routes"], ["codex:native-id"])
        self.assertEqual(self.resolve(host="claude")["routes"], ["claude:named"])
        self.assertEqual(self.resolve(host="antigravity")["routes"], ["session"])

    def test_antigravity_exact_model_pinning(self):
        pin = "antigravity:Gemini Neon (High)"
        self.write(self.global_file, {
            "hosts": {
                "antigravity": {
                    "models": {"complex": pin},
                    "roles": {"implementer": pin, "tester": "alias:complex", "reviewer": pin},
                    "reviewers": {"focused_review": ["codex:gpt-6.3-astra", pin]},
                }
            }
        })
        self.assertEqual(self.resolve("implementer", "execute", host="antigravity")["routes"], [pin])
        self.assertEqual(self.resolve("tester", "test", host="antigravity")["routes"], [pin])
        self.assertEqual(self.resolve("reviewer", "reviewer", host="antigravity")["routes"], [pin])
        self.assertEqual(
            self.resolve("reviewer", "focused_review", host="antigravity")["routes"],
            ["codex:gpt-6.3-astra", pin],
        )
        preview = self.call(
            "preview", "--scope", "global", "--set",
            "hosts", "antigravity", "reviewers", "main_review",
            value=f'["codex:gpt-6.3-astra", "{pin}"]',
        )
        self.assertEqual(
            preview["changes"]["antigravity.main_review"]["after"]["routes"],
            ["codex:gpt-6.3-astra", pin],
        )
        for bad in ("antigravity:", "antigravity:  ", "antigravity: foo ", "native:unknown"):
            self.write(self.local, {"hosts": {"antigravity": {"roles": {"reviewer": bad}}}})
            self.resolve(host="antigravity", error="invalid")
        for other_host in ("codex", "claude"):
            self.write(self.local, {"hosts": {other_host: {"roles": {"reviewer": pin}}}})
            self.resolve(host=other_host, error="invalid")

    def test_bad_routes_block(self):
        for routes in (["alias:missing"], ["alias:a", "codex:same"],
                       ["codex:"], ["  "], ["inline"], ["cli:adapter/"], ["native:unknown"]):
            self.write(self.local, {"models": {"a": "codex:same"},
                                    "shared_reviewers": {"main_review": routes}})
            self.resolve(error="invalid")
        self.write(self.local, {"models": {"a": "alias:b", "b": "codex:secret"},
                                "roles": {"reviewer": "alias:a"}})
        self.resolve(error="invalid")

    def test_summary_is_independent_of_unused_aliases(self):
        data = {"models": {"chosen": "codex:exact"}, "roles": {"reviewer": "alias:chosen"}}
        self.write(self.local, data)
        before = self.resolve()
        data["models"].update({f"extra{i}": f"codex:unused{i}" for i in range(1000)})
        self.write(self.local, data)
        self.assertEqual(before, self.resolve())
        self.assertNotIn("unused", str(before))

    def test_saved_role_does_not_need_old_alias(self):
        data = {"roles": {"reviewer": "alias:gone"}}
        self.write(self.local, data)
        args = ("resolve", "--role", "reviewer", "--step", "main_review", "--saved")
        self.assertEqual(self.call(*args)["kind"], "saved")
        data["codex_reviewers"] = {"main_review": ["new-group"]}
        self.write(self.local, data)
        self.assertEqual(self.call(*args)["routes"], ["codex:new-group"])

    def test_invalid_shared_role_is_not_a_legacy_default(self):
        for route in ("bad-lane", "native:flash", "inline", "claude:", "cli:no-model"):
            self.write(self.local, {"roles": {"reviewer": route}})
            self.resolve(host="claude", error="invalid")
        for route in ("codex:", "alias:missing"):
            self.write(self.local, {"roles": {"reviewer": route}})
            self.resolve(error="invalid")

    def test_codex_ignores_malformed_legacy_reviewer(self):
        self.write(self.global_file, {})
        for lane in ("claude:", "cli:no-model", "", None):
            self.write(self.local, {"roles": {"reviewer": lane}, "codex_reviewer_model": "a"})
            self.assertEqual(self.resolve()["routes"], ["codex:a"])

    def test_same_layer_group_conflicts_compare_full_routes(self):
        data = {"codex_reviewers": {"main_review": ["a"]},
                "hosts": {"codex": {"reviewers": {"main_review": ["codex:a"]}}}}
        self.write(self.local, data)
        self.assertEqual(self.resolve()["routes"], ["codex:a"])
        data["codex_reviewers"]["main_review"] = ["codex:a"]
        self.write(self.local, data)
        self.resolve(error="conflicting")

    def test_global_preview_rejects_shadowed_invalid_setting(self):
        self.write(self.local, {"models": {"fast": "codex:a"}})
        self.call("preview", "--scope", "global", "--set", "models", "fast",
                  value='"alias:loop"', error="invalid")

    def test_explain_identifies_overridden_values(self):
        self.write(self.global_file, {"roles": {"tester": "codex:global"}})
        self.write(self.local, {"roles": {"tester": "codex:local"}, "codex_tester_model": "old"})
        data = self.call("resolve", "--step", "test", "--role", "tester", "--explain")
        self.assertEqual(data["routes"], ["codex:local"])
        self.assertEqual(data["overridden_values"]["global.roles.tester"], "codex:global")
        self.assertEqual(data["overridden_values"]["project.codex_tester_model"], "old")
        self.assertNotIn("overridden_values", self.resolve("tester", "test"))
        self.assertIn("global.roles.tester", data["overridden_sources"])
        self.assertIn("project.codex_tester_model", data["overridden_sources"])

    def test_migrate_is_read_only_and_conservative(self):
        self.write(self.global_file, {"models": {"fast": "codex:f"},
                                    "roles": {"tester": "alias:fast"},
                                    "hosts": {"codex": {"reviewers": {"main_review": ["codex:a", "codex:b"]}}}})
        project = {"models": {"fast": "codex:f", "unique": "codex:u"},
                   "roles": {"tester": "codex:f", "reviewer": "codex:project"},
                   "codex_reviewers": {"main_review": ["b", "a"]}, "other": "SECRET"}
        self.write(self.local, project)
        before = self.local.read_bytes()
        data = self.call("preview", "--migrate")
        self.assertEqual(data["remove"], [["models", "fast"], ["roles", "tester"]])
        self.assertTrue(data["equivalent"])
        self.assertNotIn("SECRET", str(data))
        self.assertEqual(before, self.local.read_bytes())
        for section, key in data["remove"]:
            del project[section][key]
        self.write(self.local, project)
        self.assertEqual(self.call("preview", "--migrate")["remove"], [])

    def test_migrate_respects_host_alias_and_opt_out(self):
        self.write(self.global_file, {"models": {"quick": "codex:same"},
                                    "roles": {"tester": "alias:quick"},
                                    "hosts": {"antigravity": {"models": {"quick": "native:flash"}}}})
        self.write(self.local, {"roles": {"tester": "codex:same"}})
        self.assertEqual(self.call("preview", "--migrate")["remove"], [])
        self.write(self.local, {"inherit_global": False, "roles": {"tester": "codex:same"}})
        self.assertEqual(self.call("preview", "--migrate")["remove"], [])
        self.call("preview", "--scope", "global", "--reset", "roles", "tester", error="disabled")

    def test_reset_reports_changes_for_selected_path_only(self):
        self.write(self.global_file, {"roles": {"tester": "codex:default"}})
        self.write(self.local, {"roles": {"tester": "codex:local", "reviewer": "codex:keep"}})
        data = self.call("preview", "--reset", "roles", "tester")
        self.assertEqual(data["remove"], [["roles", "tester"]])
        self.assertFalse(data["equivalent"])
        self.assertEqual(set(data["changes"]), {"codex.test", "claude.test", "antigravity.test"})
        self.assertEqual(data["changes"]["claude.test"]["after"]["routes"], ["codex:default"])
        self.assertEqual(self.call("preview", "--reset", "models", "unknown")["remove"], [])
        self.call("preview", "--reset", "cli_adapters", "local", error="invalid")

    def test_preview_refuses_unresolved_or_shadowed_values(self):
        self.write(self.local, {"roles": {"tester": "alias:missing"}})
        self.call("preview", "--migrate", error="invalid")
        self.write(self.local, {"roles": {"tester": "codex:not-shared"}})
        self.write(self.global_file, {"roles": {"tester": "codex:shared"},
            "hosts": {h: {"roles": {"tester": "codex:specific"}}
                      for h in ("codex", "claude", "antigravity")}})
        self.assertEqual(self.call("preview", "--migrate")["remove"], [])

    def test_setting_preview_uses_stdin_and_never_writes(self):
        self.write(self.global_file, {"roles": {"reviewer": "codex:global"}})
        self.write(self.local, {"unknown": "SECRET"})
        old = self.local.read_bytes()
        args = ("preview", "--set", "hosts", "antigravity", "roles", "reviewer")
        data = self.call(*args, value='"native:flash"')
        self.assertEqual(data["changes"]["antigravity.main_review"]["after"]["routes"],
                         ["native:flash"])
        self.assertNotIn("SECRET", str(data))
        self.assertEqual(self.local.read_bytes(), old)
        self.call(*args, value='"alias:missing"', error="invalid")
        self.call("preview", "--set", "models", "fast", value='"alias:loop"', error="invalid")
        self.call("preview", "--set", "token", "name", value='"SECRET"', error="invalid")

    def test_unused_invalid_preferences_are_not_removed(self):
        bad = {"models": {"slow": "alias:chain"}}
        self.write(self.global_file, bad)
        self.write(self.local, bad)
        self.call("preview", "--migrate", error="invalid")

    def test_preview_distinguishes_unused_edit_from_no_op(self):
        self.write(self.local, {"models": {"fast": "codex:old"}})
        args = ("preview", "--set", "models", "fast")
        self.assertEqual(self.call(*args, value='"codex:old"')["set"], [])
        change = self.call(*args, value='"codex:new"')
        self.assertEqual(change["set"], ["models", "fast"])
        self.assertEqual(change["changes"], {})

    def test_explain_does_not_expose_malformed_legacy_objects(self):
        self.write(self.local, {"roles": {"tester": "codex:local"},
                                "codex_tester_model": {"token": "SECRET"}})
        data = self.call("resolve", "--step", "test", "--role", "tester", "--explain")
        self.assertNotIn("SECRET", str(data))

    def test_global_reset_cannot_leave_dangling_alias(self):
        self.write(self.global_file, {"models": {"fast": "codex:a"},
                                      "roles": {"tester": "alias:fast"}})
        self.write(self.local, {"models": {"fast": "codex:b"}})
        self.call("preview", "--scope", "global", "--reset", "models", "fast", error="invalid")

    def test_explain_includes_shared_alias_hidden_by_host(self):
        self.write(self.global_file, {"models": {"fast": "codex:a", "other": "codex:unused"},
                                      "roles": {"tester": "alias:fast"}})
        self.write(self.local, {"hosts": {"antigravity": {"models": {"fast": "native:flash"}}}})
        data = self.call("resolve", "--step", "test", "--role", "tester",
                         "--explain", host="antigravity")
        self.assertEqual(data["overridden_values"], {"global.models.fast": "codex:a"})

    def test_explain_keeps_all_group_sources_with_equivalent_legacy_key(self):
        def group(route):
            return {"hosts": {"codex": {"reviewers": {"main_review": [route]}}}}
        self.write(self.global_file, group("codex:a"))
        self.write(self.local, dict(group("codex:b"), codex_reviewers={"main_review": ["b"]}))
        data = self.call("resolve", "--role", "reviewer", "--step", "main_review", "--explain")
        self.assertEqual(data["routes"], ["codex:b"])
        self.assertEqual(data["overridden_values"], {
            "global.hosts.codex.reviewers.main_review": ["codex:a"],
            "project.hosts.codex.reviewers.main_review": ["codex:b"]})

    def test_inline_alias_is_valid_only_for_implementation(self):
        config = {"models": {"local": "inline"}, "roles": {"implementer": "alias:local"}}
        self.write(self.local, config)
        self.assertEqual(self.resolve("implementer", "execute")["routes"], ["inline"])
        self.assertTrue(self.call("preview", "--reset", "roles", "tester")["equivalent"])
        for role, step in (("tester", "test"), ("reviewer", "main_review")):
            self.call("preview", "--set", "roles", role, value='"alias:local"', error="invalid")
            self.write(self.local, dict(config, roles={role: "alias:local"}))
            self.resolve(role, step, error="invalid")
            self.write(self.local, config)

    def test_saved_antigravity_tester_after_alias_removal(self):
        data = {"roles": {"tester": "alias:fast"}, "models": {"fast": "native:flash"}}
        self.write(self.local, data)
        args = ("resolve", "--role", "tester", "--step", "test")
        confirmed = self.call(*args, host="antigravity")
        self.assertEqual(confirmed["routes"], ["native:flash"])
        del data["models"]
        self.write(self.local, data)
        self.call(*args, host="antigravity", error="invalid alias")
        resumed = self.call(*args, "--saved", host="antigravity")
        self.assertEqual(resumed["kind"], "saved")
        self.assertEqual(resumed["sources"], ["run"])

    def test_confirm_reviewer_default_independently_of_all_four_groups(self):
        groups = {step: ["codex:" + step]
                  for step in ("red_team", "plan_review", "main_review", "focused_review")}
        self.write(self.global_file, {"shared_reviewers": groups, "models": {"fast": "codex:a"},
                                      "roles": {"reviewer": "alias:fast"}})
        self.write(self.local, {"hosts": {"antigravity": {"models": {"fast": "native:flash"}}}})
        data = self.call("resolve", "--role", "reviewer", "--step", "reviewer",
                         "--explain", host="antigravity")
        self.assertEqual(data["kind"], "default")
        self.assertEqual(data["routes"], ["native:flash"])
        self.assertEqual(data["requests"], ["alias:fast"])
        self.assertEqual(data["sources"], ["global.roles.reviewer",
                                          "project.hosts.antigravity.models.fast"])
        for step, expected in groups.items():
            self.assertEqual(self.resolve(step=step, host="antigravity")["routes"], expected)

    def test_explain_keeps_shared_history_when_legacy_tester_is_inactive(self):
        self.write(self.global_file, {"roles": {"tester": "codex:A", "implementer": "codex:other"}})
        for lane in ("session", "claude:x"):
            with self.subTest(lane=lane):
                self.write(self.local, {"roles": {"tester": lane}, "codex_tester_model": "B"})
                expected = {"project.roles.tester": lane, "global.roles.tester": "codex:A"}
                data = self.call("resolve", "--role", "tester", "--step", "test", "--explain")
                self.assertEqual(data["routes"], ["codex:B"])
                self.assertEqual(data["sources"], ["project.codex_tester_model"])
                self.assertEqual(data["overridden_values"], expected)
                self.assertCountEqual(data["overridden_sources"], expected)
                plain = self.resolve("tester", "test")
                self.assertEqual(plain["routes"], data["routes"])
                self.assertNotIn("overridden_values", plain)

    def test_explain_ignored_reviewer_keeps_history_without_invalid_payloads(self):
        self.write(self.global_file, {"roles": {"reviewer": "codex:A"}})
        for lane in ("claude:x", {"token": "SECRET"}):
            self.write(self.local, {"roles": {"reviewer": lane}, "codex_reviewer_model": "B"})
            data = self.call("resolve", "--role", "reviewer", "--step", "reviewer", "--explain")
            self.assertEqual(data["routes"], ["codex:B"])
            expected = {"global.roles.reviewer": "codex:A"}
            if isinstance(lane, str):
                expected["project.roles.reviewer"] = lane
            self.assertEqual(data["overridden_values"], expected)
            self.assertNotIn("SECRET", str(data))

    def test_reject_config_directory_and_file_links(self):
        outside = self.home / "outside/config.json"
        self.write(outside, {"roles": {"tester": "codex:SECRET"}})
        for scope, path in (("project", self.local), ("global", self.global_file)):
            path.parent.parent.mkdir(parents=True, exist_ok=True)
            path.parent.symlink_to(outside.parent, target_is_directory=True)
            self.resolve("tester", "test", error=scope)
            path.parent.unlink()
            path.parent.mkdir()
            path.symlink_to(outside)
            self.call(error=scope)
            path.unlink()
            path.symlink_to(outside.with_name("missing"))
            self.call("preview", "--migrate", error=scope)
            path.unlink()

    @unittest.skipUnless(hasattr(os, "mkfifo"), "requires a named pipe")
    def test_fifo_is_not_read_as_config(self):
        self.local.parent.mkdir()
        os.mkfifo(self.local)
        self.call(error="unreadable project config")

    def test_show_surfaces_legacy_codex_role_defaults(self):
        self.write(self.local, {
            "codex_implementer_model": "impl-id",
            "codex_reviewer_model": "rev-id",
            "codex_tester_model": {"token": "SECRET"},
        })
        data = self.call("show", "--explain", host="codex")
        self.assertEqual(data["legacy_roles"], {
            "implementer": "impl-id",
            "reviewer": "rev-id",
            "tester": None,
        })
        self.assertEqual(data["sources"]["legacy_roles.implementer"], "project.codex_implementer_model")
        self.assertEqual(data["sources"]["legacy_roles.reviewer"], "project.codex_reviewer_model")
        self.assertEqual(data["sources"]["legacy_roles.tester"], "project.codex_tester_model")
        self.assertNotIn("SECRET", str(data))
        for other in ("claude", "antigravity"):
            self.assertNotIn("legacy_roles", self.call("show", "--explain", host=other))

    def test_codex_reviewer_blocks_cli_lanes(self):
        for cfg in (
            {"hosts": {"codex": {"roles": {"reviewer": "cli:codex/m1"}}}},
            {"hosts": {"codex": {"reviewers": {"main_review": ["cli:gateway/m1"]}}}},
            {"shared_reviewers": {"main_review": ["cli:gateway/m1"]}},
            {"models": {"c": "cli:codex/m1"}, "roles": {"reviewer": "alias:c"}},
        ):
            self.write(self.local, cfg)
            self.resolve(host="codex", error="invalid")

    def test_antigravity_honors_inline_implementer(self):
        self.write(self.local, {"roles": {"implementer": "inline"}})
        self.assertEqual(self.resolve("implementer", "execute", host="antigravity")["routes"], ["inline"])

    def test_global_rejects_custom_cli_routes(self):
        self.write(self.global_file, {"models": {"local": "cli:ollama/llama3"}})
        self.call(error="custom cli")

    def test_show_validates_models_and_legacy_roles(self):
        self.write(self.local, {"models": {"bad": "sk-SECRET"}})
        self.call("show", host="codex", error="invalid model alias")
        self.write(self.local, {"codex_tester_model": "  padded  "})
        self.assertIsNone(self.call("show", host="codex")["legacy_roles"]["tester"])

    def test_top_level_codex_model_and_inherit_global_preview(self):
        self.write(self.local, {"codex_tester_model": "old-id"})
        data = self.call("preview", "--reset", "codex_tester_model")
        self.assertEqual(data["remove"], [["codex_tester_model"]])
        set_data = self.call("preview", "--set", "inherit_global", value="false")
        self.assertEqual(set_data["set"], ["inherit_global"])
        self.call("preview", "--scope", "global", "--set", "inherit_global", value="false", error="invalid")

    def test_migrate_legacy_groups_and_repair_broken_config(self):
        self.write(self.global_file, {
            "hosts": {"codex": {"reviewers": {"main_review": ["codex:a", "codex:b"]}}}
        })
        self.write(self.local, {"codex_reviewers": {"main_review": ["a", "b"]}})
        migrated = self.call("preview", "--migrate")
        self.assertEqual(migrated["remove"], [["codex_reviewers", "main_review"]])
        self.assertTrue(migrated["equivalent"])
        self.write(self.local, {"roles": {"tester": "alias:broken"}})
        repaired = self.call("preview", "--reset", "roles", "tester")
        self.assertEqual(repaired["remove"], [["roles", "tester"]])
        self.assertEqual(repaired["changes"]["codex.test"]["after"]["routes"], ["session"])

    def test_cli_subprocess_smoke(self):
        self.write(self.local, {"roles": {"tester": "codex:smoke"}})
        proc = subprocess.run(
            [sys.executable, "-B", str(SCRIPT), "resolve", "--repo", str(self.repo),
             "--host", "codex", "--role", "tester", "--step", "test"],
            env=self.env, capture_output=True, text=True, timeout=5,
        )
        self.assertEqual(proc.returncode, 0, proc.stderr)
        self.assertEqual(json.loads(proc.stdout)["routes"], ["codex:smoke"])


if __name__ == "__main__":
    unittest.main()
