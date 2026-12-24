"""python3 tools/anim/_test/test_stumbles.py   (no Godot): what stopped a small model that followed animate-moves for Phainon."""
import contextlib
import io
import json
import os
import sys
import tempfile
import unittest
from unittest import mock

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import watch_move
import build_move as bm  # noqa: E402
import find_clip as fc  # noqa: E402
import move  # noqa: E402
import move_checks as mc  # noqa: E402
import move_look as ml  # noqa: E402

SCENE = """[gd_scene format=3]

[ext_resource type="AnimationLibrary" path="res://assets/characters/x/x_imported.res" id="9_imported"]

[node name="AnimationPlayer" type="AnimationPlayer" parent="Wrap/Rig"]
libraries/ = ExtResource("9_reset")
deterministic = true
libraries/imported = ExtResource("9_imported")
"""


def beat(verb, a, b, feet, hint=""):
    return {"verb": verb, "a": a, "b": b, "n": b - a, "feet": feet, "label": "%s %d>%d" % (verb, a, b), "hint": hint}


class OwnLibrary(unittest.TestCase):
    def test_two_lines_are_added_and_no_other_changes(self):
        new = move.with_custom(SCENE, "x")
        self.assertEqual(bm.other_lines(SCENE, new), ['[ext_resource type="AnimationLibrary" path="res://assets/characters/x/x_anims.res" id="custom_lib"]',
                                                      'libraries/custom = ExtResource("custom_lib")'])
        self.assertIn('libraries/custom = ExtResource("custom_lib")\nlibraries/imported', new)

    def test_another_custom_library_stops(self):
        with self.assertRaises(move.Stop):
            move.with_custom(SCENE + 'libraries/custom = ExtResource("1")\n', "x")


class StaleJoinFile(unittest.TestCase):
    def build(self, folder, form_rows):
        b = bm.Build.__new__(bm.Build)
        b.cid, b.kind, b.rows = "nobody", "heavy", {"A": [["0>10", "ready"] + [""] * 8]}
        b.data = {} if form_rows is None else {"form_rows": form_rows}
        b.join_file = lambda: os.path.join(folder, "m.move.json")
        open(b.join_file(), "w").close()
        return b

    def test_no_record_or_changed_rows_plans_again_and_the_same_rows_do_not(self):
        with tempfile.TemporaryDirectory() as folder, mock.patch.object(fc, "beats", lambda rows: []):
            self.assertIn("no record", self.build(folder, None).stale())
            self.assertIn("changed", self.build(folder, "old").stale())
            b = self.build(folder, "x")
            b.data["form_rows"] = b.rows_mark()
            self.assertIsNone(b.stale())    # a join file that a fix round edited stays


class PartNames(unittest.TestCase):
    def test_number_rows_frames_and_clip(self):
        where = mc.Where([(0.0, 0.5, 0.6, True, "Run"), (0.6, 1.0, 1.0, True, "Slam")], [beat("run", -30, 0, "run"), beat("strike", 0, 30, "planted")])
        parts = [{"clip": "imported/Run"}, {"clip": "imported/Slam"}]
        said = move.name_parts('"to" on part 2 (now 0.51); part 1 (imported/Run) is slow', parts, where)
        self.assertEqual(said, '"to" on part 2 (strike 0>30, imported/Slam) (now 0.51); part 1 (run -30>0, imported/Run) is slow')


class Floor(unittest.TestCase):
    def test_the_change_out_of_a_leap_is_not_counted(self):
        where = mc.Where([], [beat("pounce", 0, 60, "off_floor"), beat("land", 60, 90, "planted"), beat("gather", 90, 120, "planted")])
        self.assertEqual([p[:2] for p in ml.planted_pieces(where, {})], [(64, 90), (90, 120)])

    def test_the_blend_out_of_a_leap_is_not_counted(self):
        where = mc.Where([(0.0, 0.9, 1.2, True, "Leap"), (1.2, 2.0, 2.0, True, "Land")], [beat("pounce", 0, 60, "off_floor"), beat("land", 60, 120, "planted")])
        self.assertEqual(ml.planted_pieces(where, {})[0][0], 72)


class Speed(unittest.TestCase):
    def test_only_a_failing_speed_is_said_and_the_length_stays(self):
        def said(speed):
            return mc.join_checks({"parts": [{"clip": "imported/A", "from": 0.2, "to": 0.6, "speed": speed}]}, None)
        self.assertEqual(said(0.67), [])
        self.assertIn('"speed": 0.50 and "to": 0.700', said(0.4)[0][1])    # 0.4 s of clip at 0.4 = 1 s = 0.5 s of clip at 0.5


class TheToolDecides(unittest.TestCase):
    def said(self, problems):
        with contextlib.redirect_stdout(io.StringIO()) as out:
            move.report("m", problems)
        return out.getvalue().splitlines()

    def test_after_a_pass_nothing_reads_like_a_task(self):
        lines = self.said([("WARN", "thing %d is 24 cm up.  Fix: \"to\": 0.1 on part 1." % i) for i in range(7)])
        self.assertTrue(lines[0].startswith("PASS") and "Next:" in lines[0])
        self.assertEqual(sum(x.startswith("  LOOK") for x in lines), 5)
        self.assertNotRegex("\n".join(lines), "FIX|Fix:")

    def test_a_no_is_a_task_only_when_it_fails_the_run(self):
        for check, start, fix in (("inside", "ANSWER 6 q: no", True), ("floor", "NOTE (nothing to do): ANSWER 5 q: no", False)):
            out = [start.replace("NOTE (nothing to do): ", "")]
            ml.settle(out, check, "do it")
            self.assertTrue(out[0].startswith(start))
            self.assertEqual("FIX" in out[0], fix)

    def test_a_blend_names_one_number(self):
        problems = []
        out = "FAIL  m  Head bend 90 deg (at 0.55s)\nSUMMARY: 1"
        with mock.patch.object(move, "godot", lambda *a: (0, out)), mock.patch.object(move, "res", str):
            move.qa("x", "m", "lib", [(0.0, 0.5, 0.6, False, "a"), (0.6, 1.0, 1.0, False, "b")], problems)
        self.assertIn('"blend": 0.20 on part 1 (now 0.10)', problems[0][1])

    def test_the_last_frame_of_a_real_clip_is_the_clips_own_pose(self):
        for at, level in ((0.51, "WARN"), (0.55, "FAIL")):
            problems = []
            out = "FAIL  m  Head bend 90 deg (111 deg at %.2fs)\nSUMMARY: 1" % at
            with mock.patch.object(move, "godot", lambda *a: (0, out)), mock.patch.object(move, "res", str):
                move.qa("x", "m", "lib", [(0.0, 0.5, 0.6, True, "a"), (0.6, 1.0, 1.0, True, "b")], problems)
            self.assertEqual(problems[0][0], level)


class PlannedSlow(unittest.TestCase):
    def test_a_longer_blend_does_not_fail_what_plan_wrote(self):
        beats = [beat("gather", 0, 30, "planted"), beat("wait", 30, 60, "planted")]
        parts = [{"clip": "imported/A", "from": 0.2, "to": 0.6, "speed": 0.43}]
        for span in ((0.0, 0.9), (0.05, 0.6), (0.3, 0.75)):    # the middle of the part on the gather or on the wait row
            self.assertEqual(mc.join_checks({"parts": parts}, mc.Where([span + (span[1], True, "A")], beats)), [], span)
        only_gather = mc.Where([(0.0, 0.5, 0.5, True, "A")], beats)
        self.assertEqual(mc.join_checks({"parts": parts}, only_gather)[0][0], "FAIL")
        self.assertEqual(mc.join_checks({"parts": [dict(parts[0], planned_speed=0.43)]}, only_gather), [])
        self.assertEqual(mc.join_checks({"parts": [dict(parts[0], speed=0.3, planned_speed=0.43)]}, only_gather)[0][0], "FAIL")


class UnknownNames(unittest.TestCase):
    ENTRIES = [{"id": "hsr_male/Run"}, {"id": "hsr_male/FastRun"}]

    def said(self, hint):
        return fc.unknown_clip({"beats": [{"hint": hint, "feet": "run"}]}, "nobody", self.ENTRIES)

    def test_a_name_in_no_list_is_said_with_the_closest(self):
        for hint in ("Shared_hsr_male_Rnu", "Ani_Fly", "hsr_male/Runn 0.1-0.2"):
            self.assertIn("which no list knows", self.said(hint))
        self.assertIn("hsr_male/Run", self.said("hsr_male/Runn 0.1-0.2"))

    def test_the_name_a_fetched_clip_gets_is_known(self):
        self.assertEqual(fc.resolve("Shared_hsr_male_Run", [e["id"] for e in self.ENTRIES], set()), ("hsr_male/Run", []))
        for hint in ("Shared_hsr_male_Run", "recipe", "recipe over idle", "idle, slow", "and/or", ""):
            self.assertIsNone(self.said(hint))


class FloorBlow(unittest.TestCase):
    def test_nearest_picture_with_the_blade_down(self):
        row = lambda f, y: {"frame": f, "enemy": {"feet": [0, 0, 0]}, "hero": {"hidden": False, "bones": {}, "holds": {"RightHand": {"bare": False, "grip": [0, 1, 0], "tip": [0, y, 1]}}}}
        rows = [row(-2, 1.7), row(0, 0.5), row(8, 0.5), row(10, -0.1)]
        self.assertEqual(watch_move.floor_frames(rows, 0, "blade", 0.3), 10)
        self.assertEqual(watch_move.floor_frames(rows[:3], 0, "blade", 0.3), 0)


class UnderTheFloor(unittest.TestCase):
    def test_a_coat_tail_below_the_floor_is_not_a_cut_body(self):
        cam = {"at": [0, 1, 3], "right": [1, 0, 0], "up": [0, 1, 0], "back": [0, 0, 1], "fov": 42.0}
        row = {"camera": cam, "hero": {"all": [[0, 1, 0], [0, -0.3, 0]], "bones": {}}}
        self.assertEqual(watch_move.cut_at(row, "hero", {"aspect": 16 / 9}), "")
        row["hero"]["all"].append([0, 3, 0])
        self.assertIn("top", watch_move.cut_at(row, "hero", {"aspect": 16 / 9}))


if __name__ == "__main__":
    unittest.main()
