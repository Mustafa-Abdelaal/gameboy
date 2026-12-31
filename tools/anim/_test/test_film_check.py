#!/usr/bin/env python3
"""tools/lib_capture.sh must refuse a film on the processor, and not refuse a sheet of stills.
Run: python3 tools/anim/_test/test_film_check.py (no Godot needed: a stand-in "true" is started)."""
import os
import shutil
import subprocess
import unittest

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "../../.."))


def run(engine_args, *args):
    env = {k: v for k, v in os.environ.items() if k not in ("CAPTURE_GPU", "ALLOW_SOFTWARE_FILM", "FILM_SIZE")}
    env["GODOT_CAPTURE_BIN"] = shutil.which("true")
    script = 'source "$1/tools/lib_capture.sh"; shift; capture_run "$@"'
    return subprocess.run(["bash", "-c", script, "_", ROOT, ROOT, engine_args, "--", *args],
                          env=env, capture_output=True, text=True)


@unittest.skipUnless(shutil.which("xvfb-run"), "needs xvfb-run")
class FilmCheck(unittest.TestCase):
    def test_sheet_of_stills_is_allowed(self):
        done = run("--script res://tools/anim/sheet.gd", "--clip=Slash", "--out=/nowhere.png")
        self.assertEqual(done.returncode, 0, done.stderr)

    def test_clip_film_is_refused(self):
        done = run("--fixed-fps 30", "--clip=4")
        self.assertEqual(done.returncode, 2, done.stderr)
        self.assertIn("NOT FILMED", done.stderr)


if __name__ == "__main__":
    unittest.main()
