"""python3 -m unittest discover -s tools/anim/_test -p test_ready_check.py   (no Godot)"""
import contextlib
import io
import json
import os
import sys
import tempfile
import unittest
from unittest import mock

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
for folder in ("tools", "tools/pipeline", "tools/anim"):
    sys.path.insert(0, os.path.join(ROOT, folder))
cwd = os.getcwd()
import calm  # noqa: E402
import pipeline  # noqa: E402  (it changes into the repo folder)
import ready_check  # noqa: E402
os.chdir(cwd)


def write(root, path, text):
    full = os.path.join(root, path)
    os.makedirs(os.path.dirname(full), exist_ok=True)
    with open(full, "w") as f:
        f.write(text)


class Anims(unittest.TestCase):
    def test_building_again_keeps_the_library_with_the_finished_moves(self):
        with tempfile.TemporaryDirectory() as d:
            lib = os.path.join(d, "x_anims.res")
            write(d, "x_anims.res", "finished moves")
            write(d, "x_model.tscn", "")
            seen = []
            with mock.patch.multiple(pipeline, load_manifest=lambda c: {}, adir=lambda c, *p: os.path.join(d, *p),
                                     write_model_scene=lambda c, m: None, run_or_fail=lambda *a, **k: seen.append(os.path.exists(lib)),
                                     tail=lambda *a: "", say=lambda *a: None, mark_done=lambda *a: None, work=lambda *a: d):
                pipeline.cmd_anims("x", [])
            self.assertEqual(seen, [True])
            with open(lib) as f:
                self.assertEqual(f.read(), "finished moves")


class HeroFile(unittest.TestCase):
    def test_defaults_are_written_once(self):
        with tempfile.TemporaryDirectory() as d:
            with mock.patch.multiple(pipeline, pdir=lambda c: os.path.join(d, c), women=lambda: ["mira"], say=lambda *a: None):
                self.assertEqual(pipeline.ensure_hero_json("mira")["run_clips"], "female")
                write(d, "mira/hero.json", '{"temper": "cool"}')
                self.assertEqual(pipeline.ensure_hero_json("mira"), {"temper": "cool"})

    def test_defaults_ask_to_be_checked_and_only_a_sword_has_a_side(self):
        with tempfile.TemporaryDirectory() as d:
            said = []
            with mock.patch.multiple(pipeline, pdir=lambda c: os.path.join(d, c), women=lambda: [], say=said.append):
                hero = pipeline.ensure_hero_json("nobody")
                self.assertNotIn("sword_side", hero)
                self.assertEqual(hero["_defaults"], ["acting_hand", "run_clips"])
                self.assertIn("please check them", said[0])
                write(d, "knight/weapons.json", '{"iron_sword": {}}')
                self.assertEqual(pipeline.ensure_hero_json("knight")["sword_side"], "left")

    def test_its_temper_wins_and_empty_falls_back(self):
        with tempfile.TemporaryDirectory() as d, mock.patch.object(calm.fc, "ROOT", d):
            head = {"HERO": "alice", "FEEL": "-", "KIND": "light"}
            write(d, "pipeline/alice/hero.json", '{"temper": "fierce"}')
            self.assertEqual(calm.temper(head)[0], "fierce")
            write(d, "pipeline/alice/hero.json", '{"temper": ""}')
            self.assertEqual(calm.temper(head)[0], "relaxed")    # move_limits.json


class Moves(unittest.TestCase):
    INFO = {"libs": {"imported": {"clips": [{"name": "Mix_Idle"}]}}}

    def rows(self, root, idle):
        with mock.patch.multiple(ready_check, ROOT=root, idle_rule=lambda c: idle):
            return {r[2]: r for r in ready_check.move_checks("mira", self.INFO, rehearsal=False)}

    def test_a_bare_hero_is_told_what_to_run(self):
        with tempfile.TemporaryDirectory() as d:
            rows = self.rows(d, None)
            self.assertEqual(rows["idle"][:2], ("MISSING", True))
            self.assertIn("tools/pipeline.sh idle mira", rows["idle"][3])
            self.assertIn("content/characters/mira.tres", rows["rehearsal"][3])

    def test_a_set_up_hero_passes_and_the_lines_are_not_counted_as_game_checks(self):
        with tempfile.TemporaryDirectory() as d:
            write(d, "pipeline/mira/hero.json", json.dumps({"temper": "", "acting_hand": "right", "face_can_show": False, "run_clips": "male"}))
            write(d, "tools/anim/bodies/mira.json", "{}")
            write(d, "content/characters/mira.tres", "x")
            rows = self.rows(d, "imported/Mix_Idle")
            self.assertEqual([n for n, r in rows.items() if r[1] and r[0] == "MISSING"], [])
            self.assertEqual(rows["rehearsal"][0], "SKIP")
            out = io.StringIO()
            with contextlib.redirect_stdout(out):
                ready_check.print_moves("mira", list(rows.values()))
            self.assertNotRegex(out.getvalue(), r"(?m)^(PASS|WARN|FAIL)")
            self.assertIn("NOT PROVEN", out.getvalue())

    def test_low_memory_says_try_again(self):
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            ready_check.print_moves("mira", [("OK", True, "idle", "x"), ("SKIP", True, "rehearsal", "not run (%s)" % ready_check.LOW_MEMORY)])
        self.assertIn("not enough memory now, try again (nothing is wrong with the hero)", out.getvalue())

    def test_defaults_and_measured_clips_are_shown(self):
        with tempfile.TemporaryDirectory() as d:
            write(d, "pipeline/mira/hero.json", json.dumps({"acting_hand": "right", "run_clips": "male", "_defaults": ["acting_hand"]}))
            write(d, "tools/anim/index/own_mira.json", "[{}, {}]")
            rows = self.rows(d, None)
            self.assertIn("default, please check", rows["acting hand"][3])
            self.assertIn("2 of his own clips measured, 0 of them kept moves", rows["clip index"][3])


if __name__ == "__main__":
    unittest.main()
