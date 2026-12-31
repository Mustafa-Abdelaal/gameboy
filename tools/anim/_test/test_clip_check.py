"""python3 -m unittest discover -s tools/anim/_test -p test_clip_check.py   (no Godot)"""
import json
import os
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.abspath(os.path.join(os.path.dirname(__file__), "..")))
import clip_check  # noqa: E402

BAD = {"joint": "right elbow bent the wrong way", "level": "FAIL", "value": 40, "limit": 12, "broken": 20, "time": 0.5,
       "ranges": [[0.4, 0.6, 40]]}


def clip(name):
    return {"clip": name, "length": 1.0, "faults": [BAD]}


class Verdicts(unittest.TestCase):
    def test_a_games_own_clip_only_warns(self):
        with tempfile.TemporaryDirectory() as root:
            os.makedirs(os.path.join(root, "pipeline", "x"))
            with open(os.path.join(root, "pipeline", "x", "clips.json"), "w") as f:
                json.dump({"clips": {"Ani_Skill01": {"source_file": "inbox/x/hsr_export/a.anim"},
                                     "Fitted": {"source_file": "pipeline/y/a.glb", "options": {"fit-body": "1"}},
                                     "Dance": {"source_file": "assets/animations/shared/d.json"}}}, f)
            with open(os.path.join(root, "pipeline", "x", "joins.json"), "w") as f:
                json.dump({"joins": {"Ani_Ultimate": {}}}, f)
            test = clip_check.game_clips("x", root)
            self.assertTrue(test("imported/Ani_Skill01"))
            self.assertFalse(test("imported/Fitted", "left wrist bent"))
            self.assertTrue(test("imported/Fitted", "back twisted"))
            for ours in ("custom/Ani_Skill01", "stock/Punch", "imported/Dance", "imported/Ani_Ultimate"):
                self.assertFalse(test(ours), ours)
            with open(os.path.join(root, "pipeline", "x", "fixes.json"), "w") as f:
                json.dump({"clearance": ["Ani_Skill01"]}, f)
            moved = clip_check.game_clips("x", root)
            self.assertFalse(moved("imported/Ani_Skill01", "left elbow bent too far"))
            self.assertTrue(moved("imported/Ani_Skill01", "back twisted"))
            got = {c: level for level, c, _, _ in clip_check.verdicts([clip("imported/Ani_Skill01"), clip("custom/Mine")], test)}
            self.assertEqual(got, {"imported/Ani_Skill01": "WARN", "custom/Mine": "FAIL"})

    def test_the_ready_check_fails_only_a_clip_the_skin_plays(self):
        clips = [clip("custom/Played"), clip("custom/Left_Over")]
        rows = clip_check.ready_rows("nobody", {"custom/Played"}, clips)
        self.assertEqual([(r[0], r[1]) for r in rows], [("FAIL", "joints custom/Played"), ("WARN", "joints, clips not played")])
        self.assertIn("right elbow bent the wrong way 40 deg (limit 12) at 0.50s", rows[0][2])

    def test_something_inside_the_body_only_warns_in_the_ready_check(self):
        sunk = {"check": "inside", "joint": "left hand in the hips or skirt", "level": "FAIL", "value": 9.0, "limit": 3.0,
                "broken": 6.0, "time": 0.5, "ranges": [[0.3, 0.7, 9.0]]}
        rows = clip_check.ready_rows("nobody", {"custom/Mine"}, [{"clip": "custom/Mine", "length": 1.0, "faults": [sunk]}])
        self.assertEqual([(r[0], r[1]) for r in rows], [("PASS", "joint limits"), ("WARN", "inside body custom/Mine")])
        self.assertIn("left hand in the hips or skirt 9 cm deep (limit 3) at 0.50s", rows[1][2])

    def test_a_run_that_did_not_finish_is_not_a_pass(self):
        self.assertIsNone(clip_check.parse("SCRIPT ERROR: x\nCC_DONE 0")[0])
        self.assertIsNone(clip_check.parse("nothing")[0])


if __name__ == "__main__":
    unittest.main()
