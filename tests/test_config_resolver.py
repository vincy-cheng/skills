"""Exercise the resolver in disposable projects without reading user settings."""
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

SCRIPT = Path(__file__).resolve().parents[1] / "scripts" / "config-resolver.py"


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

    def call(self, *args, host="codex", repo=None, error=None):
        proc = subprocess.run(
            [sys.executable, str(SCRIPT), *(args or ["show"]), "--repo",
             str(repo or self.repo), "--host", host],
            env=self.env, capture_output=True, text=True, timeout=5,
        )
        if error:
            self.assertNotEqual(proc.returncode, 0)
            self.assertIn(error, proc.stderr)
            self.assertNotIn("SECRET", proc.stderr + proc.stdout)
            self.assertEqual(proc.stdout, "")
            return
        self.assertEqual(proc.returncode, 0, proc.stderr)
        return json.loads(proc.stdout)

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
            self.resolve(error="invalid")

    def test_explain_identifies_overridden_values(self):
        self.write(self.global_file, {"roles": {"tester": "codex:global"}})
        self.write(self.local, {"roles": {"tester": "codex:local"}, "codex_tester_model": "old"})
        data = self.call("resolve", "--step", "test", "--role", "tester", "--explain")
        self.assertEqual(data["routes"], ["codex:local"])
        self.assertIn("global.roles.tester", data["overridden_sources"])
        self.assertIn("project.codex_tester_model", data["overridden_sources"])


if __name__ == "__main__":
    unittest.main()
