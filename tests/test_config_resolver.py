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


if __name__ == "__main__":
    unittest.main()
