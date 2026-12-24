"""tools/anim/camera_pick.py: which camera move a form's M rows get. Run: python3 -I tools/anim/_test/test_camera_pick.py"""
import glob
import json
import os
import re
import sys
import unittest

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
sys.path.insert(0, os.path.join(REPO, "tools", "anim"))
import camera_pick  # noqa: E402
import check_form  # noqa: E402

THROWN = [["-14", "R_hand", "spark", "release"], ["0", "spark", "chest", "hit"]]
PUNCH = [["0", "R_hand", "chest", "hit"]]


def rows(m, c=THROWN, a=()):
    return dict(M=[[x.strip() for x in r.split("|")] for r in m], C=c, A=[list(x) for x in a])


class Pick(unittest.TestCase):
    def form(self, name):
        path = os.path.join(REPO, "tools/anim/_test/forms/bomb_heavy.form.md") if name == "Heavy" else glob.glob(os.path.join(REPO, "pipeline/alice/forms/Alice_%s_*.form.md" % name))[0]
        return check_form.parse(check_form.forms(path)[0])[1]

    def test_alices_three_moves(self):
        got = camera_pick.pick("heavy", True, self.form("Heavy"))
        self.assertEqual((got["name"], got["frame"], got["times"]), ("heavy_low_blast", -71, ["release 59", "hit 71", "home 89"]))
        for name, shots in (("Basic", [("face_front", -46, "there 0"), ("flight_follow", -11, "there 9")]),
                            ("Light", [("face_front", -59, "there 0"), ("flight_follow", -30, "there 12")])):
            got = camera_pick.pick(name.lower(), True, self.form(name))    # her face, then behind the thing that flies; no face after the hit
            self.assertIsNone(got["name"])
            self.assertEqual([(s["name"], s["frame"], " ".join(s["times"])) for s in got["shots"]], shots)
            self.assertEqual([w for i, w in got["rows"].items() if w], [], name)

    def test_the_framing_words_count(self):
        got = camera_pick.pick("basic", True, rows(["-42>-20 | hand | push | slow | camera behind her", "-14>0 | target | follow | - | -"]))
        self.assertIsNone(got["name"])
        self.assertIn("behind her", got["rows"][0])
        self.assertTrue(got["rows"][1])

    def test_a_shot_nothing_fits_is_said_never_replaced(self):
        got = camera_pick.pick("basic", True, rows(["-42>-20 | high | orbit | half a turn | -"]))
        self.assertIsNone(got["name"])
        self.assertIn("high orbit", got["rows"][0])

    def test_a_later_row_the_move_does_not_contain_is_said(self):
        got = camera_pick.pick("basic", True, rows(["-42>-20 | hand | push | - | front", "-14>0 | high | orbit | - | -"]))
        self.assertEqual(got["name"], "cast_front_follow")
        self.assertIsNone(got["rows"][0])
        self.assertIn("high orbit", got["rows"][1])

    def test_a_punch_swings_to_the_side_when_the_strike_starts(self):
        got = camera_pick.pick("light", False, rows(["-30>-8 | hand | push | - | -", "20>40 | neutral | return | - | -"], PUNCH,
                                                    [["-30>-12", "windup"], ["-12>0", "strike"], ["0>20", "home"]]))
        self.assertEqual((got["name"], got["frame"], got["times"]), ("strike_side", -15, ["release 9", "hit 15", "home 25"]))

    def test_no_camera_rows_no_camera_move(self):
        self.assertIsNone(camera_pick.pick("basic", True, rows(["8>40 | neutral | return | - | -"]))["name"])

    def test_the_table_names_moves_and_words_that_exist(self):
        with open(camera_pick.TABLE, encoding="utf-8") as f:
            moves = json.load(f)["moves"]
        with open(os.path.join(REPO, "content/presentation/camera/camera_rig.tres"), encoding="utf-8") as f:
            rig = f.read()
        shots, how = [set(check_form.LANE["M"][1][n]) for n in (1, 2)]
        for m in moves:
            self.assertRegex(rig, r'&"%s": ExtResource' % m["name"])
            for shot in m["opens"] + m["also"]:
                self.assertIn(shot.split()[0], shots)
                self.assertIn(shot.split()[1], how)

    def test_every_reaction_shot_exists_and_has_form_words(self):
        with open(camera_pick.TABLE, encoding="utf-8") as f:
            shots = json.load(f)["shots"]
        with open(os.path.join(REPO, "content/presentation/camera/camera_rig.tres"), encoding="utf-8") as f:
            rig = f.read()
        names, how = [set(check_form.LANE["M"][1][n]) for n in (1, 2)]
        for s in shots:
            self.assertRegex(rig, r'&"%s": ExtResource' % s["name"])
            for shot in s["opens"]:
                self.assertIn(shot.split()[0], names)
                self.assertIn(shot.split()[1], how)

    def test_a_face_after_the_hit_gets_a_shot_of_its_own(self):
        got = camera_pick.pick("light", True, rows(["-42>-20 | hand | push | slow | three-quarter front", "-14>0 | target | follow | - | -",
                                                    "30>54 | face | push | slowly | her smile", "60>90 | neutral | return | - | -"]))
        self.assertEqual(got["name"], "cast_front_follow")
        self.assertEqual([(s["name"], s["frame"], s["times"]) for s in got["shots"]], [("face_front", 15, ["there 12"])])
        self.assertEqual([w for w in got["rows"].values() if w], [])

    def test_a_cut_jumps_and_close_up_is_her_face_alone(self):
        got = camera_pick.pick("heavy", True, rows(["-100>-60 | low_wide | push | slow | low, blast to come", "0>60 | wide | cut | - | the whole arena",
                                                    "60>140 | face | cut | - | close-up, soot and all"]))
        self.assertEqual([(s["name"], s["frame"], s["times"]) for s in got["shots"]], [("blast_wide", 0, ["there 0"]), ("face_close", 30, ["there 0"])])


if __name__ == "__main__":
    unittest.main()
