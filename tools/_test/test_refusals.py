#!/usr/bin/env python3
"""The refusals that keep an agent from opening a window or touching the owner's saved game. Run: python3 tools/_test/test_refusals.py
No Godot: each test runs a copy of the scripts in a temporary folder, with a temporary home and save folder, and GODOT_BIN is a
stand-in that only writes "STARTED" to a file. So a broken refusal starts nothing real."""
import os
import shutil
import subprocess
import tempfile
import unittest

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "../.."))


class Refusals(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.box = os.path.realpath(temp.name)
        tools = os.path.join(self.box, "project", "tools")
        os.makedirs(tools)
        for name in ("screenshot.sh", "godot.sh", "smoke_run.sh"):
            shutil.copy(os.path.join(ROOT, "tools", name), tools)
        self.tools = tools
        self.started = os.path.join(self.box, "started")
        self.env = {k: v for k, v in os.environ.items() if k not in ("OWNER_AT_KEYBOARD", "GODOT_BIN", "GODOT_CAPTURE_BIN")}
        self.env.update(HOME=self.box, XDG_DATA_HOME=os.path.join(self.box, "userdata"))

    def stand_in(self, name):
        path = os.path.join(self.box, name)
        with open(path, "w") as f:
            f.write("#!/bin/sh\necho STARTED >> '%s'\n" % self.started)
        os.chmod(path, 0o755)
        return path

    def refused(self, message, script, *words, godot="stand_in_godot"):
        binary = godot if os.path.isabs(godot) else self.stand_in(godot)
        done = subprocess.run(["bash", os.path.join(self.tools, script), *words], env=dict(self.env, GODOT_BIN=binary),
                              stdin=subprocess.DEVNULL, capture_output=True, text=True, timeout=60)
        self.assertFalse(os.path.exists(self.started), "Godot was started")
        self.assertIn(message, done.stderr)
        self.assertEqual(done.returncode, 2, done.stderr)

    def test_a_windowed_screenshot_is_refused_without_a_terminal(self):
        self.refused("screenshot.sh: REFUSED", "screenshot.sh", "--windowed", os.path.join(self.box, "shot.png"))

    def test_the_editor_is_refused_without_a_terminal(self):
        self.refused("godot.sh: REFUSED: 'editor'", "godot.sh", "editor")

    def test_running_the_game_is_refused_without_a_terminal(self):
        self.refused("godot.sh: REFUSED: 'run'", "godot.sh", "run")

    def test_the_smoke_run_refuses_a_windows_godot(self):
        self.refused("smoke_run: REFUSED", "smoke_run.sh", godot="Godot.exe")

    def test_the_smoke_run_refuses_a_link_to_a_windows_godot(self):
        link = os.path.join(self.box, "godot")
        os.symlink(self.stand_in("Godot.exe"), link)
        self.refused("smoke_run: REFUSED", "smoke_run.sh", godot=link)


if __name__ == "__main__":
    unittest.main()
