import runpy
import subprocess
import sys
import unittest
from unittest.mock import mock_open, patch


class ReleaseTests(unittest.TestCase):
    def run_script(self, version, branches, failure=None):
        commands = []

        def run(command, **kwargs):
            commands.append(command)
            output = next(branches) if "branch" in command else ""
            return subprocess.CompletedProcess(command, int(command.startswith(failure or "!")), output)

        with patch.object(sys, "argv", ["do-release.py", version]), \
                patch("subprocess.run", side_effect=run), \
                patch("builtins.open", mock_open()) as files, \
                patch("builtins.input", return_value="y"), \
                self.assertRaises(SystemExit) as result:
            runpy.run_path("do-release.py", run_name="__main__")
        self.assertEqual(result.exception.code, 1)
        return commands, files

    def test_bad_arguments(self):
        commands, files = self.run_script("bad", iter([]))
        self.assertFalse(commands)
        files.assert_not_called()

    def test_wrong_branch(self):
        commands, files = self.run_script("1.2.3", iter(["topic"]))
        files.assert_not_called()
        self.assertFalse(any(c.startswith("git tag") for c in commands))

    def test_changed_branch(self):
        commands, _ = self.run_script("1.2.3", iter(["main", "topic"]))
        self.assertFalse(any(c.startswith("git tag") for c in commands))

    def test_failed_steps(self):
        for step in ["git branch", "git status", "git commit", "git tag", "git push origin main", "git push origin 1.2.3"]:
            with self.subTest(step=step):
                commands, _ = self.run_script("1.2.3", iter(["main", "main"]), step)
                self.assertTrue(commands[-1].startswith(step))
