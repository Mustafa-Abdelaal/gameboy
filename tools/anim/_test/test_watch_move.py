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
            self.assertRegex(x, r"(FIX   answer \d+, M \| .*: measured .+\. Do this: .+|NOTE \(nothing to do\): answer \d+, M \| .*: measured .+)\.$")
        self.assertNotIn("not asked", out.getvalue())

    def test_only_what_carries_the_idea_forbids_a_pass(self):
        no = lambda key: dict(key=key, question="q", ok=False, why="w", fix="f", row="")
        with contextlib.redirect_stdout(io.StringIO()):
            for key in ("face", "size", "mouth", "hand", "flight", "opens", "enemy", "middle", "shot_front", "shot_thing",
                        "reach", "touch", "hero_in", "run_in", "slide", "back"):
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
        self.assertEqual(wm.meant_cuts([face, follow, back], [face], [(28, 34)]), [-90, 30])    # nobody sees him go home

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


class Poses(unittest.TestCase):
    """The shots of the whole pose before the blow. Gintoki's light passed with his back to the camera, cut at the bottom and small."""

    def ask(self, cam, turned=False, frames=20, **shot):
        rows = [row(f, cam) for f in range(10, 10 + frames)]
        if turned:    # his back to the front
            for r in rows:
                r["hero"]["bones"] = {k: [-v[0], v[1], -v[2]] for k, v in BODY.items()}
        return {a["key"]: a for a in wm.poses(data(rows), [dict(row="M 1", a=10, b=10 + frames, **shot)])}

    def test_a_whole_hero_from_the_front_is_a_yes(self):
        got = self.ask(camera((-1.8, 1.2, 3.0), (0, 0.9, 0), 45))
        self.assertEqual(set(got), {"shot_turned", "shot_pose"})
        self.assertTrue(all(a["ok"] for a in got.values()), got)

    def test_his_back_is_a_no_whatever_the_row_says(self):
        got = self.ask(camera((-1.8, 1.2, 3.0), (0, 0.9, 0), 45), turned=True)
        self.assertFalse(got["shot_turned"]["ok"])
        self.assertIn("degrees away", got["shot_turned"]["why"])

    def test_small_and_cut_at_the_bottom_is_a_no_but_close_and_cut_is_not(self):
        got = self.ask(camera((-1.8, 1.2, 3.0), (0, 2.25, 0), 45))
        self.assertIn("cut at the bottom and still fills only", got["shot_pose"]["why"])
        self.assertFalse(got["shot_pose"]["ok"])
        self.assertTrue(self.ask(camera((-1.0, 1.3, 1.9), (0, 1.2, 0), 45))["shot_pose"]["ok"])
        self.assertFalse(self.ask(camera((-6, 1.2, 14), (0, 0.9, 0), 45))["shot_pose"]["ok"])    # whole, but far away

    def test_a_no_forbids_the_pass(self):
        with contextlib.redirect_stdout(io.StringIO()):
            self.assertEqual(wm.say(list(self.ask(BEHIND).values())), sum(not a["ok"] for a in self.ask(BEHIND).values()))
            self.assertGreater(wm.say(list(self.ask(BEHIND).values())), 0)

    def test_which_rows_are_asked(self):
        low = ["-86>-44", "low_wide", "cut", "still", "from the front, low"]
        pick = lambda M, blow=-52: [(a, b) for _, a, b in wm.pose_rows(M, blow)]
        self.assertEqual(pick([low, ["-44>34", "target", "cut", "still", "facing us"]]), [(-86, -52)])
        self.assertEqual(pick([["-122>-60", "low_wide", "push", "slow", "from his right side"], low]), [(-98, -86), (-86, -52)])
        for other in (["-86>-44", "face", "cut", "still", "from the front"], ["-86>-44", "low_wide", "follow", "stays low", "both"],
                      ["-86>-44", "wide", "cut", "still", "she stands small, seen from behind"], ["0>40", "wide", "cut", "still", "the blast"]):
            self.assertEqual(pick([other]), [], other)


class Fight(unittest.TestCase):
    """A hero who hits by himself: he runs to an enemy 8 m away, stands 1.2 m before it, hits at frame 10 and is home at frame 20."""

    ROWS = {"C": [["0", "blade", "chest", "hit"]], "G": [["-20", "0.0", "8.0"], ["-6", "6.8", "8.0"], ["12", "6.8", "8.0"], ["20", "0.0", "8.0"]]}

    def film(self, stand=6.8, tip=8.0, lead="RightHand", bare=False):
        rows = []
        for i in range(30):
            at = stand * min(1, i / 7) if i < 16 else 0.0
            r = row(i, camera((-7, 1.2, 4), (0, 1.0, 4), 70))
            r["hero"]["feet"] = [0, 0, at]
            feet = {"LeftFoot": (0.1, 0.1, 0), "RightFoot": (-0.1, 0.1, 0)}
            r["hero"]["bones"] = {k: [v[0], v[1], v[2] + at] for k, v in dict(BODY, **feet).items()}
            r["enemy"]["bones"] = {k: [v[0], v[1], 8 - v[2]] for k, v in BODY.items() if "Arm" not in k and "Hand" not in k}
            r["hero"]["holds"] = {lead: {"grip": [0, 1.2, at + 0.5], "tip": [0, 1.2, tip if i == 10 else at + 0.6], "bare": bare}}
            rows.append(r)
        return dict(data(rows), end={"off": 0.0, "hidden": False, "clip": "Idle", "idle": True})

    def ask(self, d, key, form=None, planted=(("-4>2 | strike", 8, 11),), more_form=None, **more):
        hits = wm.blows(form or self.ROWS, lambda f: f / 2 + 10)
        return next(x for x in wm.fight(d, hits, planted, form=more_form, **more) if x["key"] == key)

    def test_a_good_blow_is_a_yes_everywhere(self):
        found = wm.fight(self.film(), wm.blows(self.ROWS, lambda f: f / 2 + 10), [("-4>2 | strike", 8, 11)])
        self.assertEqual([x["key"] for x in found if x["ok"]], ["reach", "touch", "hero_in", "run_in", "slide", "back"], found)

    def test_a_thrown_thing_is_not_asked_any_of_this(self):
        self.assertEqual(wm.blows({"C": [["0", "orb", "chest", "hit"], ["-4", "blade", "chest", "miss"]], "G": []}, float), [])
        self.assertEqual(wm.fight(self.film(), []), [])

    def test_a_blade_that_stops_short_is_a_no_with_its_metres(self):
        got = self.ask(self.film(tip=7.3), "touch")
        self.assertFalse(got["ok"])
        self.assertIn("0.46 m away", got["why"])
        self.assertTrue(self.ask(self.film(tip=7.7), "touch")["ok"])

    A = [["-29>-4", "wait", "Slash 0.65-0.78"], ["-4>2", "strike", "Slash 0.78-1.02"], ["2>18", "hold", "Slash 1.02-1.09"]]

    def sweeping(self, late):
        """The blade turns 36 degrees a form frame from his right to his left and points at the enemy `late` form frames after the hit."""
        d = self.film()
        for r in d["rows"]:
            at = r["hero"]["feet"][2]
            w = math.radians(min(90, max(-90, ((r["frame"] - 10) * 2 - late) * 36)))
            r["hero"]["holds"]["RightHand"] = {"bare": False, "grip": [0.5 * math.sin(w), 1.2, at + 0.5 * math.cos(w)], "tip": [1.2 * math.sin(w), 1.2, at + 1.2 * math.cos(w)]}
        return d

    def test_a_blade_that_comes_too_late_says_which_seconds_of_the_clip_to_write(self):
        self.assertTrue(self.ask(self.sweeping(0), "touch", form={"A": self.A} | self.ROWS)["ok"])
        # the pictures beside the hit count too, so only a blow that is later than one picture is a no
        got = self.ask(self.sweeping(4), "touch", more_form={"A": self.A})
        self.assertFalse(got["ok"])
        self.assertIn("gets there 4 frames later", got["why"])
        self.assertIn("A | -4>2 | strike write `Slash 0.94-1.18`", got["fix"])
        self.assertIn("before it wait `Slash 0.65-0.94`", got["fix"])
        self.assertIn("after it hold `Slash 1.18-1.25`", got["fix"])

    def test_a_blade_that_is_too_far_at_every_moment_asks_for_the_place(self):
        d = self.sweeping(0)
        for r in d["rows"]:
            r["enemy"]["bones"] = {k: [v[0], v[1], v[2] + 1] for k, v in r["enemy"]["bones"].items()}
        self.assertIn("m closer in the G row", self.ask(d, "touch")["fix"])

    def test_two_flat_feet_that_move_are_a_glide(self):
        run = (("-20>-6 | run", 0, 7),)
        got = self.ask(self.film(), "glide", on_foot=run)
        self.assertFalse(got["ok"])
        self.assertIn("run row go on", got["fix"])
        stepping = self.film()
        for r in stepping["rows"]:    # one foot is always up
            r["hero"]["bones"]["LeftFoot" if r["frame"] % 2 else "RightFoot"][1] += 0.3
        self.assertTrue(self.ask(stepping, "glide", on_foot=run)["ok"])
        self.assertEqual(self.ask(self.film(), "glide")["skip"], "NOT ASKED")

    def test_the_picture_beside_the_hit_counts_but_no_other(self):
        d = self.film()
        for h, good in ((9.0, True), (12.0, False)):
            d["contact"] = h
            hits = [dict(row="", frame=0, at=h, lead="blade", target="chest", planned=1.2)]
            self.assertEqual(next(x for x in wm.fight(d, hits) if x["key"] == "touch")["ok"], good, h)

    def test_a_hero_who_stands_too_far_does_not_reach(self):
        got = self.ask(self.film(stand=5.0), "reach")
        self.assertFalse(got["ok"])
        self.assertIn("3.0 m before the enemy", got["why"])

    def test_what_cannot_be_measured_is_never_a_pass(self):
        cases = {"no blade in his hand": (self.film(bare=True), "touch"), "no end": (dict(self.film(), end=None), "back")}
        film = self.film()
        film["rows"] = film["rows"][:7]
        cases["the film stopped early"] = (film, "reach")
        boneless = self.film()
        for r in boneless["rows"]:
            r["enemy"]["bones"] = {}
        cases["an enemy without bones"] = (boneless, "touch")
        for name, (d, key) in cases.items():
            got = self.ask(d, key)
            self.assertIsNone(got["ok"], name)
            out = io.StringIO()
            with contextlib.redirect_stdout(out):
                self.assertEqual(wm.say([got]), 1, name)
            self.assertIn("CANNOT SAY", out.getvalue())
            self.assertIn("Do this", out.getvalue())

    def test_a_cut_from_behind_the_enemy_is_not_asked_to_touch(self):
        form = dict(self.ROWS, G=[["-20", "0.0", "8.0"], ["-6", "10.0", "8.0"], ["12", "10.0", "8.0"]])
        got = self.ask(self.film(stand=10.0), "touch", form)
        self.assertEqual(got["skip"], "NOT ASKED")
        self.assertTrue(self.ask(self.film(stand=10.0), "reach", form)["ok"])
        self.assertFalse(self.ask(self.film(stand=6.0), "reach", form)["ok"])
        with contextlib.redirect_stdout(io.StringIO()):
            self.assertEqual(wm.say([got]), 0)

    def test_a_kick_and_a_punch_are_measured_on_their_own_limb(self):
        for lead, limb in (("R_foot", "RightFoot"), ("L_hand", "LeftHand")):
            form = dict(self.ROWS, C=[["0", lead, "chest", "hit"]])
            self.assertTrue(self.ask(self.film(lead=limb, bare=True), "touch", form)["ok"], lead)
            self.assertIsNone(self.ask(self.film(lead="Tail", bare=True), "touch", form)["ok"], lead)

    def test_a_blow_on_the_floor_is_measured_to_the_floor(self):
        form = dict(self.ROWS, C=[["0", "blade", "floor", "hit"]])
        d = self.film()
        self.assertFalse(self.ask(d, "touch", form)["ok"])
        d["rows"][10]["hero"]["holds"]["RightHand"]["tip"] = [0, 0.1, 7.5]
        self.assertTrue(self.ask(d, "touch", form)["ok"])

    def test_a_hero_outside_the_picture_is_a_no(self):
        d = self.film()
        for r in d["rows"][:12]:
            r["camera"] = camera((-7, 1.2, 14), (0, 1.0, 14), 40)
        self.assertFalse(self.ask(d, "hero_in")["ok"])
        self.assertFalse(self.ask(d, "run_in")["ok"])
        self.assertEqual(self.ask(d, "hero_in", away=[(8, 12)])["skip"], "NOT ASKED")

    def test_sliding_feet_are_a_no(self):
        d = self.film()
        for i in (9, 10, 11):
            for foot in ("LeftFoot", "RightFoot"):
                d["rows"][i]["hero"]["bones"][foot][2] += 0.15 * (i - 8)
        got = self.ask(d, "slide")
        self.assertFalse(got["ok"], got)
        self.assertIn("-4>2 | strike", got["row"])
        both = self.ask(d, "slide", planted=(("-4>2 | strike", 8, 11), ("2>4 | hold", 9, 12)))
        self.assertIn("Also too far", both["fix"])    # every row in one go, not one film for each
        self.assertEqual(self.ask(d, "slide", away=[(8, 13)])["skip"], "NOT ASKED")    # only his face is in the picture then

    def test_the_first_picture_of_the_next_row_is_no_slide(self):
        d = self.film()
        for foot in ("LeftFoot", "RightFoot"):
            d["rows"][11]["hero"]["bones"][foot][2] += 0.4
        self.assertTrue(self.ask(d, "slide")["ok"])    # the row ends at picture 11
        self.assertFalse(self.ask(d, "slide", planted=(("-4>4 | strike", 8, 12),))["ok"])

    def test_the_change_into_another_clip_is_no_slide_but_one_inside_the_row_is(self):
        beat = lambda at, verb, clip: [at, verb, "body", "none", "upright", "none", "planted", "ease", "stands", clip]
        other = {"A": [beat("-4>6", "gesture", "recipe"), beat("6>9", "gather", "stock/Punch 0.4-0.7")], "G": self.ROWS["G"]}
        same = {"A": [beat("-4>6", "gesture", "stock/Punch 0.1-0.4"), other["A"][1]], "G": self.ROWS["G"]}
        for at, form, still in ((12, other, True), (12, same, False), (11, other, False)):
            d = self.film()
            for foot in ("LeftFoot", "RightFoot"):
                d["rows"][at]["hero"]["bones"][foot][2] += 0.4
            hits = wm.blows(self.ROWS, lambda f: f / 2 + 10)
            got = next(x for x in wm.fight(d, hits, (("-4>6 | gesture", 8, 13),), form=form) if x["key"] == "slide")
            self.assertEqual(got["ok"], still, (at, got["why"]))

    def test_not_home_hidden_or_still_in_the_blow_is_a_no(self):
        for change in ({"off": 1.0}, {"hidden": True}, {"idle": False}):
            d = self.film()
            d["end"].update(change)
            self.assertFalse(self.ask(d, "back")["ok"], change)

    def test_the_fix_never_asks_for_rows_that_are_there(self):
        d = self.film()
        d["end"]["idle"] = False
        right = {"G": self.ROWS["G"], "A": [["12>20", "ready"]]}
        self.assertIn("stop and report this line", self.ask(d, "back", more_form=right)["fix"])
        wrong = {"G": self.ROWS["G"], "A": [["12>20", "hold"]]}
        self.assertEqual(self.ask(d, "back", more_form=wrong)["fix"], "let the last A row be `ready`")

    def test_the_frames_of_the_form_are_counted_from_its_main_hit(self):
        d = dict(self.film(), form=lambda f: round((f - 20) * 2), main=20)
        self.assertEqual(wm.form_frames(d)(20), 0)
        self.assertEqual(wm.form_frames(self.film())(20), 20)


if __name__ == "__main__":
    unittest.main()
