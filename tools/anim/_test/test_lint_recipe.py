"""Run: python3 tools/anim/_test/test_lint_recipe.py"""
import copy
import json
import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import lint_recipe  # noqa: E402

# A small attack that should pass: wind up, hold, fast strike, hold, settle.
GOOD = {
    "name": "Good", "length": 1.4, "base": "stance_relaxed",
    "keys": {
        "R_UpperArm": [[0.3, -20, 0, -40, "out"], [0.45, -20, 0, -40], [0.55, -50, 40, 10, "in"],
                       [0.9, -50, 40, 10]],
    },
}


def messages(recipe, moment="basic"):
    return "\n".join(lint_recipe.lint(recipe, moment).lines)


class LintTest(unittest.TestCase):
    def test_good_attack_has_no_fail(self):
        self.assertEqual(lint_recipe.lint(GOOD, "basic").fails, 0, messages(GOOD))

    def test_bad_ease(self):
        r = copy.deepcopy(GOOD)
        r["keys"]["R_UpperArm"][0][4] = "fast"
        self.assertIn("unknown ease", messages(r))

    def test_slow_strike(self):
        r = {"name": "Slow", "length": 1.4, "keys": {"R_UpperArm": [[1.0, -50, 0, 20, "inout"]]}}
        self.assertIn("strike too slow", messages(r))

    def test_no_wind_up(self):
        r = {"name": "Jab", "length": 1.4, "keys": {"R_UpperArm": [
            [0.3, -4, 0, 54], [0.4, -50, 40, 10, "in"], [0.8, -50, 40, 10]]}}
        self.assertIn("no wind-up", messages(r))

    def test_pop(self):
        r = copy.deepcopy(GOOD)
        r["keys"]["R_LowerArm"] = [[0.45, -10, 0, 0], [0.47, -140, 0, 0, "hold"]]
        self.assertIn("pop", messages(r))

    def test_does_not_return(self):
        r = copy.deepcopy(GOOD)
        r["keys"]["R_UpperArm"].append([1.4, -50, 40, 10])
        self.assertIn("do not return", messages(r))

    def test_loop_seam_and_limits(self):
        r = {"name": "Idle", "length": 2.0, "loop": True,
             "keys": {"Spine": [[0.0, 0, 0, 0], [2.0, 90, 0, 0]]}}
        out = messages(r, "idle")
        self.assertIn("loop jumps", out)
        self.assertIn("lean forward", out)

    def test_half_turn(self):
        r = copy.deepcopy(GOOD)
        r["keys"]["Hips"] = [[0.3, 0, -100, 0], [0.9, 0, 100, 0]]
        self.assertIn("180 degrees", messages(r))

    def test_motion_words(self):
        r = copy.deepcopy(GOOD)
        r["keys"]["R_UpperArm"][0][4] = "drift"
        r["keys"]["R_UpperArm"][2][4] = "heavy"
        self.assertIn("unknown ease", messages(r))
        r["motion"] = False
        self.assertIn("unknown ease", messages(r))
        for asks in (True, {"on_time": "LowerArm"}):
            r["motion"] = asks
            self.assertEqual(lint_recipe.lint(r, "basic").fails, 0, messages(r))
            self.assertIn("do not apply", messages(r))
        r["keys"]["R_HandPos"] = [[0.5, 0.1, 1.0, 0.3, "heavy"]]
        self.assertIn("does nothing on a hand placed by position", messages(r))

    def test_motion_on_time(self):
        r = copy.deepcopy(GOOD)
        r["motion"] = True
        self.assertIn("arrives a few frames late", messages(r))
        r["motion"] = {"on_time": "LowerArm"}
        self.assertNotIn("arrives a few frames late", messages(r))
        for wrong in ("R_LowerArm", "Fist"):
            r["motion"] = {"on_time": wrong}
            self.assertIn("unknown on_time", messages(r))
            self.assertGreater(lint_recipe.lint(r, "basic").fails, 0)

    def test_motion_demo_passes(self):
        path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "motion_demo.json")
        with open(path, encoding="utf-8") as f:
            r = json.load(f)
        self.assertEqual(lint_recipe.lint(r, "basic").fails, 0, messages(r))


if __name__ == "__main__":
    unittest.main()
