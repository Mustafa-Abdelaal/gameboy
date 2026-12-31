"""The angle maths of tools/anim/clip_diff.py. Run: python3 tools/anim/_test/test_clip_diff.py"""
import math
import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import clip_diff as c


def turn(axis, deg):
    s = math.sin(math.radians(deg) / 2)
    return [axis[0] * s, axis[1] * s, axis[2] * s, math.cos(math.radians(deg) / 2)]


def body(yaw=0.0, move=(0.0, 0.0, 0.0)):
    """A standing body facing +z (its left is +x), arms hanging, then turned and moved."""
    pos = {"Hips": [0, 1, 0], "Neck": [0, 1.5, 0], "Head": [0, 1.6, 0]}
    for s, x in (("Left", 0.2), ("Right", -0.2)):
        pos.update({s + "UpperArm": [x, 1.4, 0], s + "LowerArm": [x, 1.1, 0], s + "Hand": [x, 0.8, 0],
                    s + "UpperLeg": [x / 2, 1, 0], s + "LowerLeg": [x / 2, 0.5, 0], s + "Foot": [x / 2, 0, 0]})
    a = math.radians(yaw)
    out = {k: [v[0] * math.cos(a) + v[2] * math.sin(a) + move[0], v[1] + move[1],
               -v[0] * math.sin(a) + v[2] * math.cos(a) + move[2]] for k, v in pos.items()}
    out["ChestTurn"] = turn((0, 1, 0), yaw)
    out["HeadTurn"] = turn((0, 1, 0), yaw)
    return out


class ClipDiffMaths(unittest.TestCase):
    def test_joint_angle(self):
        self.assertAlmostEqual(c.joint_angle([0, 1, 0], [0, 0, 0], [0, -1, 0]), 180)
        self.assertAlmostEqual(c.joint_angle([0, 1, 0], [0, 0, 0], [1, 0, 0]), 90)

    def test_head_angles(self):
        for axis, i in (((0, 1, 0), 0), ((1, 0, 0), 1), ((0, 0, 1), 2)):
            got = c.turn_nod_tilt(turn(axis, 30))
            for k in range(3):
                self.assertAlmostEqual(got[k], 30 if k == i else 0)
        self.assertAlmostEqual(c.difference("deg", 175, -175), 10)

    def test_same_clip_is_zero_and_standing_place_does_not_matter(self):
        rows = c.compare([body()], [body(yaw=70, move=(3, 0, -2))], 1.7, [0], [0])
        for r in rows:
            want = 70 if r["measure"].startswith("body facing") else 0
            self.assertAlmostEqual(r["worst"], want, places=4, msg=r["measure"])

    def test_a_bent_elbow_comes_first(self):
        bent = body()
        bent["LeftHand"] = [0.2, 1.1, 0.3]    # forearm forward
        rows = c.compare([bent], [body()], 1.7, [0], [0])
        by_name = {r["measure"]: r for r in rows}
        self.assertEqual(rows[0]["measure"], "left elbow angle")
        self.assertAlmostEqual(by_name["left elbow angle"]["worst"], 90)
        self.assertIn("in front", c.words(by_name["left hand place"]))


if __name__ == "__main__":
    unittest.main()
