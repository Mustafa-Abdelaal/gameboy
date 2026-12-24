"""tools/anim/watch_move.py: the answers from made-up camera and body positions. Run: python3 -I tools/anim/_test/test_watch_move.py"""
import contextlib
import io
import math
import os
import sys
import unittest

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
sys.path.insert(0, os.path.join(REPO, "tools", "anim"))
import watch_move as wm  # noqa: E402

BODY = {"Hips": (0, 1.0, 0), "Spine": (0, 1.1, 0), "Chest": (0, 1.3, 0), "Neck": (0, 1.45, 0), "Head": (0, 1.55, 0),
        "RightUpperArm": (-0.18, 1.4, 0), "RightLowerArm": (-0.25, 1.3, 0.25), "RightHand": (-0.2, 1.3, 0.5),
        "LeftUpperArm": (0.18, 1.4, 0), "LeftLowerArm": (0.22, 1.15, 0), "LeftHand": (0.24, 0.9, 0)}


def camera(at, look, fov=40.0):
    """at and look: places. The hero stands at the middle and looks along +Z."""
    back = [a - b for a, b in zip(at, look)]
    n = math.hypot(*back)
    back = [x / n for x in back]
    right = [back[2], 0, -back[0]]
    n = math.hypot(*right)
    right = [x / n for x in right]
    up = [back[1] * right[2] - back[2] * right[1], back[2] * right[0] - back[0] * right[2], back[0] * right[1] - back[1] * right[0]]
    return {"at": list(at), "back": back, "right": right, "up": up, "fov": fov}


FRONT = camera((-1.8, 1.4, 1.5), (0, 1.2, 0.5))
BEHIND = camera((1.2, 1.5, -4), (0, 1.2, 4))
HIT = camera((-2.5, 1.5, -2), (0, 1.0, 8), 24)
HOME = camera((-1.9, 1.5, -4.6), (0, 1.3, 6), 38)


HAND = ["-40>-20", "hand", "push", "slowly", "three-quarter front, chest height"]    # M rows of a form
SHOULDER = ["-40>-20", "shoulder", "push", "slowly", "her hand and the orb"]
FOLLOW = ["-14>0", "target", "follow", "pans with the orb", "both bodies in frame"]
RETURN = ["8>40", "neutral", "return", "smooth", "battle view"]


def row(frame, cam, **more):
    return dict(frame=frame, camera=cam, hero={"feet": [0, 0, 0], "bones": {k: list(v) for k, v in BODY.items()}, "face": [0, 0, 1], "hidden": False},
                enemy={"feet": [0, 0, 8], "bones": {}, "hidden": False}, **more)


def data(rows):
    return dict(rows=rows, contact=10, fps=30, aspect=16 / 9, hero_height=1.7, enemy_height=1.8, facing=[0, 0, 1], home=HOME)


def calm(first):
    """A move of 30 frames: `first` until the release at 6, the hit view at 10, home at the end; no jump test."""
    return data([row(i, first if i <= 6 else HIT if i <= 14 else HOME) for i in range(30)])


class Watch(unittest.TestCase):
    def ask(self, d, key, **more):
        """-> the answer with this key; ask = what a form's M rows ask (none: no form)"""
        return next(x for x in wm.answers(d, 0.0, more.pop("release", 6), "RightHand", **more) if x["key"] == key)

    def test_a_point_in_the_middle_of_the_view_is_in_the_middle_of_the_picture(self):
        x, y, scale = wm.on_screen(camera((0, 1, -5), (0, 1, 0), 90), [0, 1, 0], 16 / 9)
        self.assertAlmostEqual(x, 0)
        self.assertAlmostEqual(y, 0)
        self.assertAlmostEqual(scale, 1080 / 10)    # 10 m high at 5 m with a lens of 90 degrees
        self.assertIsNone(wm.on_screen(camera((0, 1, -5), (0, 1, 0)), [0, 1, -9], 16 / 9))

    def test_from_the_front_everything_is_seen(self):
        d = calm(FRONT)
        for key in ("side", "hand", "face", "enemy", "covered", "home"):
            self.assertTrue(self.ask(d, key)["ok"], self.ask(d, key))

    def test_from_behind_the_side_hand_and_face_are_a_no(self):
        d = calm(BEHIND)
        self.assertIn("behind", self.ask(d, "side")["why"])
        for key in ("side", "hand", "face"):
            self.assertFalse(self.ask(d, key)["ok"], key)
        self.assertIn("the body is in front", self.ask(d, "hand")["why"])

    def test_a_small_enemy_and_one_behind_the_hero_are_a_no(self):
        d = data([row(i, HOME) for i in range(30)])
        self.assertFalse(self.ask(d, "enemy")["ok"])
        d = data([row(i, camera((0, 1.4, -2), (0, 1.0, 8))) for i in range(30)])
        self.assertFalse(self.ask(d, "covered")["ok"])

    def test_a_jump_names_its_frame(self):
        found = self.ask(calm(FRONT), "jump")
        self.assertFalse(found["ok"])
        self.assertIn("at frame", found["why"])
        self.assertTrue(self.ask(data([row(i, HOME) for i in range(30)]), "jump")["ok"])

    def test_not_coming_home_is_a_no(self):
        self.assertFalse(self.ask(data([row(i, HIT) for i in range(30)]), "home")["ok"])

    def test_a_thing_that_leaves_the_picture_is_a_no(self):
        rows = [row(i, HOME, **({"verb": "fly", "thing": [0, 1.2, i - 5]} if 6 <= i <= 10 else {})) for i in range(30)]
        self.assertTrue(self.ask(data(rows), "flight")["ok"])
        for r in rows[6:11]:
            r["thing"] = [0, 9, 1]
        self.assertFalse(self.ask(data(rows), "flight")["ok"])
        self.assertFalse([x for x in wm.answers(calm(FRONT), 0.0, 6, None) if x["key"] == "flight"])

    def test_a_shot_of_her_face_need_not_show_what_flies(self):
        rows = [row(i, HOME, **({"verb": "fly", "thing": [0, 9, 1]} if 6 <= i <= 10 else {})) for i in range(30)]
        self.assertFalse(self.ask(data(rows), "flight")["ok"])
        self.assertFalse([x for x in wm.answers(data(rows), 0.0, 6, "RightHand", away=[(5, 11)]) if x["key"] == "flight" and x["ok"] is False])

    def test_the_release_counts_when_its_frame_is_a_hair_late(self):
        d = calm(FRONT)
        d["rows"][6].update(frame=6.0000003, camera=BEHIND)    # as the game writes it
        self.assertIn("behind", self.ask(d, "side")["why"])

    # --- What the form asks

    def test_a_shoulder_shot_is_not_failed_for_a_hidden_face(self):
        ask = wm.asked({"M": [SHOULDER, FOLLOW, RETURN]})
        found = {x["key"]: x["ok"] for x in wm.answers(calm(BEHIND), 0.0, 6, "RightHand", ask)}
        for key in ("side", "face", "size", "mouth"):
            self.assertIsNone(found[key], key)
        for key in ("hand", "enemy", "covered", "jump", "home"):
            self.assertIsNotNone(found[key], key)
        with_face = wm.asked({"M": [SHOULDER[:4] + ["her face and the orb"], FOLLOW, RETURN]})
        self.assertFalse(self.ask(calm(BEHIND), "face", ask=with_face)["ok"])

    def test_a_three_quarter_front_view_is_35_to_55_degrees(self):
        ask = wm.asked({"M": [HAND, FOLLOW, RETURN]})
        for degrees, good in ((25, False), (45, True), (75, False)):
            a = math.radians(degrees)
            found = self.ask(calm(camera((-2.4 * math.sin(a), 1.4, 2.4 * math.cos(a)), (0, 1.2, 0))), "view", ask=ask)
            self.assertEqual(found["ok"], good, found)
            self.assertIn("%d to %d degrees" % (degrees, degrees), found["why"])

    def test_the_view_counts_from_the_end_of_the_opening_shot(self):
        d = calm(camera((-1.7, 1.4, 1.7), (0, 1.2, 0)))
        d["rows"][1]["camera"] = BEHIND    # still on its way
        ask = wm.asked({"M": [HAND, FOLLOW, RETURN]})
        self.assertFalse(self.ask(d, "view", ask=ask)["ok"])
        self.assertTrue(self.ask(d, "view", ask=ask, there=3)["ok"])

    def test_a_small_head_is_a_no_with_its_size(self):
        ask = wm.asked({"M": [HAND, FOLLOW, RETURN]})
        self.assertTrue(self.ask(calm(camera((-1.2, 1.5, 1.2), (0, 1.4, 0))), "size", ask=ask)["ok"])
        found = self.ask(calm(camera((-4, 1.5, 4), (0, 1.4, 0))), "size", ask=ask)
        self.assertFalse(found["ok"])
        self.assertIn("at least 170", found["why"])

    def test_a_hand_or_a_prop_before_the_mouth_is_a_no(self):
        front = camera((0, 1.58, 3), (0, 1.5, 0))
        self.assertTrue(self.ask(calm(front), "mouth")["why"].startswith("free"))
        d = calm(front)
        for r in d["rows"][3:5]:
            r["hero"]["bones"].update(RightLowerArm=[0, 1.35, 0.3], RightHand=[0, 1.5, 0.3])
        self.assertIn("the hand, frames", self.ask(d, "mouth", ask={"mouth": "row"})["why"])
        d = calm(front)
        d["rows"][4].update(thing=[0, 1.58, 0.4], thing_m=0.1)
        self.assertIn("the prop", self.ask(d, "mouth", ask={"mouth": "row"})["why"])

    def test_eyes_under_the_hat_are_a_no_for_the_face(self):
        d = calm(FRONT)
        for r in d["rows"]:
            r["head"] = {"eyes": 1.0, "mouth": 1.0, "tip": 0.0, "reach": []}
        self.assertTrue(self.ask(d, "face", ask=wm.asked({"M": [HAND, FOLLOW, RETURN]}), there=2)["ok"])
        d["rows"][4]["head"]["eyes"] = 0.0
        got = self.ask(d, "face", ask=wm.asked({"M": [HAND, FOLLOW, RETURN]}), there=2)
        self.assertFalse(got["ok"], got)
        self.assertIn("chest height", got["fix"])

    def test_the_measured_mouth_wins_over_the_ball_for_the_hand(self):
        d = calm(FRONT)
        r = d["rows"][4]
        r["hero"]["bones"]["RightHand"] = [a + (b - a) * 0.2 for a, b in zip((0, 1.6, 0.1), FRONT["at"])]
        r["hero"]["bones"]["RightLowerArm"] = [r["hero"]["bones"]["RightHand"][0], 1.4, r["hero"]["bones"]["RightHand"][2]]
        r["head"] = {"mouth": 1.0}
        self.assertEqual(wm.before_mouth(r, d, "RightHand"), "")
        r["head"] = {"mouth": 0.0}
        self.assertIn("hand", wm.before_mouth(r, d, "RightHand"))

    def test_a_hat_outside_the_picture_is_a_no_before_the_release(self):
        d = calm(FRONT)
        for r in d["rows"]:
            r["head"] = {"reach": [[0, 1.6, 0]]}
        asks = wm.asked({"M": [HAND, FOLLOW, RETURN]})
        self.assertTrue(self.ask(d, "head_cut", ask=asks, there=2)["ok"])
        d["rows"][5]["head"]["reach"].append([0, 4.0, 0])
        self.assertFalse(self.ask(d, "head_cut", ask=asks, there=2)["ok"])

    def test_hair_outside_the_picture_at_the_hit_is_a_cut(self):
        ask = wm.asked({"M": [HAND, FOLLOW, RETURN]})
        whole = camera((-7, 1.2, 4), (0, 1, 4), 60)
        d = data([row(i, whole) for i in range(30)])
        self.assertTrue(self.ask(d, "hero_cut", ask=ask)["ok"], self.ask(d, "hero_cut", ask=ask))
        self.assertTrue(self.ask(d, "enemy_cut", ask=ask)["ok"])
        d["rows"][10]["hero"]["all"] = [[0, 1, 0], [0, 6.0, 0]]    # one bone of the hat
        found = self.ask(d, "hero_cut", ask=ask)
        self.assertFalse(found["ok"])
        self.assertIn("cut at the top", found["why"])

    def test_a_no_names_the_row_the_measure_and_one_suggestion(self):
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            good = wm.say(wm.answers(calm(BEHIND), 0.0, 6, "RightHand", wm.asked({"M": [HAND, FOLLOW, RETURN]})))
        self.assertGreater(good, 0)
        lines = [x for x in out.getvalue().splitlines() if x.startswith("  ")]
        self.assertEqual(len(lines), out.getvalue().count(": no ("))
        self.assertEqual(good, sum(x.startswith("  FIX ") for x in lines))
        for x in lines:
            self.assertRegex(x, r"(FIX   answer \d+, M \| .*: measured .+\. Do this|NOTE  answer \d+, M \| .*: measured .+\. Suggestion): .+\.$")
        self.assertNotIn("not asked", out.getvalue())

    def test_only_what_carries_the_idea_forbids_a_pass(self):
        no = lambda key: dict(key=key, question="q", ok=False, why="w", fix="f", row="")
        with contextlib.redirect_stdout(io.StringIO()):
            for key in ("face", "size", "mouth", "hand", "flight", "opens", "enemy", "middle", "shot_front", "shot_thing"):
                self.assertEqual(wm.say([no(key)]), 1, key)
            for key in ("side", "jump", "home", "hero_cut", "head_cut"):
                self.assertEqual(wm.say([no(key)]), 0, key)
            self.assertEqual(wm.say([no("face")], form=False), 0)
            self.assertEqual(wm.say([dict(no("face"), ok=None)]), 0)

    def test_a_cut_that_the_form_asks_for_is_no_jump(self):
        face, follow, back = ["-90>-20", "face", "cut", "still", ""], ["-20>0", "target", "follow", "cuts behind the orb, goes with it", ""], ["30>50", "neutral", "return", "smooth", ""]
        self.assertEqual(wm.meant_cuts([face, follow, back], [face, follow]), [-90, -20, 30])
        follow[3] = "pans with the orb"
        self.assertEqual(wm.meant_cuts([face, follow, back], [face]), [-90])

    def test_an_enemy_at_the_edge_is_a_no(self):
        side = camera((-6, 1.2, 8), (0, 1.0, 8), 40)
        self.assertTrue(self.ask(data([row(i, side) for i in range(30)]), "middle", ask={"middle": "row"})["ok"])
        away = camera((-6, 1.2, 8), (0, 1.0, 11), 40)
        got = self.ask(data([row(i, away) for i in range(30)]), "middle", ask={"middle": "row"})
        self.assertFalse(got["ok"], got)

    def test_what_opens_must_be_seen_with_the_enemy(self):
        side = camera((-6, 1.2, 8), (0, 1.3, 8), 50)
        rows = [row(i, side, **({"verb": "open", "thing": [0, 2.4, 8]} if 4 <= i < 10 else {})) for i in range(30)]
        self.assertTrue(self.ask(data(rows), "opens", ask={"opens": "row"})["ok"])
        for r in rows[4:10]:
            r["camera"] = FRONT
        got = self.ask(data(rows), "opens", ask={"opens": "row"})
        self.assertFalse(got["ok"], got)
        self.assertIn("target | follow", got["fix"])
        for r in rows:
            r["thing"] = [0, 1.2, 0.5]    # it grows in her hand: nothing to see at the enemy
        self.assertFalse([x for x in wm.answers(data(rows), 0.0, 6, "RightHand") if x["key"] == "opens"])

    def test_the_cells_hold_the_release_and_the_hit(self):
        got = wm.cells(0, 48, [14, 21], 16)
        self.assertEqual(len(got), 16)
        self.assertTrue({14, 21} <= set(got))
        self.assertEqual(got, sorted(got))


class Reactions(unittest.TestCase):
    """The shots of a face after (or before) the blow."""
    CLOSE = camera((0.3, 1.55, 1.0), (0, 1.55, 0), 30)

    def ask(self, cam, face="surprised", burnt=0.0, frames=30):
        rows = [row(f, cam, expression=face, burnt=burnt) for f in range(20, 20 + frames)]
        return {a["key"]: a["ok"] for a in wm.reactions(data(rows), [dict(row="M 3", a=20, b=20 + frames, faces=["surprised"])])}

    def test_a_close_face_reads(self):
        got = self.ask(self.CLOSE)
        self.assertEqual(set(got), {"shot_eyes", "shot_mouth", "shot_size", "shot_light", "shot_face"})
        self.assertTrue(all(got.values()), got)

    def test_the_shot_asks_for_what_its_row_names(self):
        def ask(cam, **more):
            rows = [row(f, cam, expression="surprised", burnt=0.0, verb="held", thing=[0.1, 1.5, 0.2]) for f in range(20, 50)]
            return {a["key"]: a["ok"] for a in wm.reactions(data(rows), [dict(row="M 3", a=20, b=50, faces=[], **more)])}
        aside = camera((1.0, 1.55, 0.4), (0, 1.55, 0), 30)
        self.assertTrue(ask(self.CLOSE, front=True)["shot_front"])
        self.assertFalse(ask(aside, front=True)["shot_front"])
        self.assertNotIn("shot_front", ask(aside))
        self.assertTrue(ask(self.CLOSE, thing="orb")["shot_thing"])
        self.assertFalse(ask(camera((0.3, 1.55, 1.0), (0, 2.5, 0), 30), thing="orb")["shot_thing"])
        self.assertTrue(ask(camera((-1.6, 1.4, 1.6), (0, 1.3, 0.2)), hand=("RightHand", 24))["shot_hand"])
        self.assertFalse(ask(BEHIND, hand=("RightHand", 24))["shot_hand"])

    def test_what_is_wrong_is_named(self):
        self.assertFalse(self.ask(BEHIND)["shot_eyes"])
        self.assertFalse(self.ask(HOME)["shot_size"])
        self.assertFalse(self.ask(self.CLOSE, burnt=0.9)["shot_light"])
        self.assertFalse(self.ask(self.CLOSE, face="neutral")["shot_face"])
        self.assertFalse(self.ask(self.CLOSE, frames=8)["shot_face"])
        self.assertFalse(wm.reactions(data([row(1, self.CLOSE)]), [dict(row="M 3", a=20, b=40, faces=[])])[0]["ok"])


if __name__ == "__main__":
    unittest.main()
