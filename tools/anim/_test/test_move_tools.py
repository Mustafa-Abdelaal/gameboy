"""Rules of form, find, plan and try that need no Godot. Run: python3 tools/anim/_test/test_move_tools.py"""
import contextlib
import glob
import io
import json
import math
import os
import re
import sys
import tempfile
import unittest
from unittest import mock

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import calm  # noqa: E402
import check_form  # noqa: E402
import clip_tags as ct  # noqa: E402
import find_clip as fc  # noqa: E402
import gesture_chain as gc  # noqa: E402
import gesture_fit as gf  # noqa: E402
import gesture_words as gw  # noqa: E402
import lint_recipe  # noqa: E402
import move  # noqa: E402
import move_checks as mc  # noqa: E402
import move_look as ml  # noqa: E402
import plan_move as pm  # noqa: E402
import reading  # noqa: E402
import travel  # noqa: E402

ROOT = fc.ROOT
BASIC = os.path.join(ROOT, "pipeline/alice/forms/Alice_Basic_TinySpark.form.md")
HEAVY = os.path.join(ROOT, "tools/anim/_test/forms/bomb_heavy.form.md")    # fixed copies: her real moves may change
NERVOUS = os.path.join(ROOT, "tools/anim/_test/forms/nervous_light.form.md")
CUT = os.path.join(ROOT, "pipeline/gintoki/forms/Gintoki_Light_VanishCut.form.md")
KICK = os.path.join(ROOT, "pipeline/gintoki/forms/Gintoki_Heavy_KickAndSend.form.md")
LIGHT = os.path.join(ROOT, "pipeline/alice/forms/Alice_Light_PrototypeB.form.md")
BUFF = os.path.join(ROOT, "pipeline/alice/forms/Alice_Buff_StandTall.form.md")
CALM = os.path.join(ROOT, "tools/anim/_test/forms/calm_walk_up.form.md")    # a calm hero with bare fists: appears, walks up, cracks his knuckles, one punch


def motion(n=60, jump=None, slide=0.0):
    """A body turning gently for n frames. jump: (bone, frame, degrees). slide: metres the feet move in all."""
    bones = {}
    for b in mc.MAIN:
        rot = []
        for i in range(n):
            deg = 0.5 * i + (jump[2] if jump and b == jump[0] and i >= jump[1] else 0)
            rot.append([math.sin(math.radians(deg / 2)), 0, 0, math.cos(math.radians(deg / 2))])
        foot = "Foot" in b or "Toes" in b
        side = 0.1 if b.startswith("Left") else -0.1 if b.startswith("Right") else 0
        bones[b] = {"rot": rot, "pos": [[side, 0.05 if foot else 1.0, slide * i / n if foot else 0] for i in range(n)]}
    return {"fps": 60, "hip": 1.0, "toe": 0.0, "bones": bones}


def where(real, clip="imported/X", n=60, beats=None):
    return mc.Where([(0.0, n / 60, n / 60, real, clip)], beats)


def form(path):
    return check_form.parse(check_form.forms(path)[0])


class Checks(unittest.TestCase):
    def jumps(self, m, real):
        steps = mc.turns(m)
        return mc.jump_problems(m, "basic", where(real), steps)

    def test_a_jump_fails_only_in_our_own_work(self):
        m = motion(jump=("RightHand", 30, 90))
        self.assertEqual([x[0] for x in self.jumps(m, False)], ["FAIL"])
        self.assertEqual([x[0] for x in self.jumps(m, True)], ["WARN"])

    def test_a_smooth_move_has_no_jump(self):
        self.assertEqual(self.jumps(motion(), False), [])

    def test_same_clip_change_freezes_the_body(self):
        move = {"parts": [{"clip": "imported/A", "to": 0.5, "blend": 0.15}, {"clip": "imported/A", "from": 0.5}]}
        out = mc.join_checks(move, None)
        self.assertEqual([x[0] for x in out], ["FAIL"])
        self.assertIn('"blend": 0 on part 1', out[0][1])

    def test_speed_and_dead_hold(self):
        def levels(**part):
            return [x[0] for x in mc.join_checks({"parts": [dict(clip="imported/A", **part)]}, None)]
        self.assertEqual(levels(speed=1.3), [])
        self.assertEqual(levels(speed=2.5), ["FAIL"])
        self.assertEqual([x[0] for x in mc.join_checks({"parts": [{"clip": "imported/Stock_Cut", "speed": 3}]}, None)], [])
        self.assertEqual(levels(hold=0.4), ["WARN"])
        self.assertEqual(levels(hold=0.4, drift=True), [])

    def test_planted_foot_that_slides_names_its_beat(self):
        beat = dict(a=0, b=60, label="wait 0>60", feet="planted", verb="wait")
        for slide, want in ((0.0, []), (0.8, ["FAIL"])):
            out = mc.foot_problems(motion(slide=slide), "basic", where(False, "Mine_hand", beats=[beat]))
            self.assertEqual([x[0] for x in out], want)
        self.assertIn("beat wait 0>60", out[0][1])


class Drafts(unittest.TestCase):
    """find may run on a draft that has only A rows; form and plan may not."""
    ROWS = "A | -15>-7 | gather | R_hand | up | upright | back | planted | build | hand up |\nA | -7>-3 | strike | R_hand | forward | upright | none | planted | burst | snaps |"

    def fails(self, text, **how):
        return [x for x in check_form.check(text, **how) if x.startswith("FAIL")]

    def test_a_rows_are_enough_to_search_only(self):
        self.assertEqual(self.fails(self.ROWS, search=True), [])
        self.assertTrue(self.fails(self.ROWS))

    def test_a_draft_row_is_still_checked(self):
        self.assertIn("verb not in the list", self.fails(self.ROWS.replace("gather", "clap"), search=True)[0])

    def test_a_form_with_other_rows_is_checked_whole(self):
        self.assertTrue(self.fails(self.ROWS + "\nE | -13>-3 | stand | idle", search=True))


class Effects(unittest.TestCase):
    def test_marked_effects_are_never_swapped_for_another(self):
        self.assertEqual(pm.preset("glint light S", False), ("glint", True))
        self.assertEqual(pm.preset("no_such_effect fire M (missing)", False), ("no_such_effect", False))
        self.assertEqual(pm.preset("missing: smoke and embers", False), (None, False))

    def test_a_v_row_can_say_where(self):
        self.assertEqual(pm.place("glint light S"), {})
        found = pm.place("drops, light, S, on hand at 0.2,-1,0.5")
        self.assertEqual(found, {"on": "hand", "offset": (0.2, -1.0, 0.5)})
        self.assertEqual(pm.place_lines(found), '\non = &"hand"\noffset = Vector3(0.2, -1, 0.5)')
        self.assertEqual(pm.place_lines({}), "")

    def test_a_v_row_can_name_a_foot_or_a_hand(self):
        self.assertEqual(pm.place_lines(pm.place("blade_trail light M on R_foot")), '\nbone = &"RightFoot"')
        self.assertEqual(pm.place("dust_puff light S on L_hand"), {"on": "hand", "bone": "LeftHand"})


class Plan(unittest.TestCase):
    def parts(self, path, cid):
        head, rows = form(path)
        segs, _ = pm.segments(rows, cid, {}, head["WEAPON"], head["MOVE"], fc.load_index(cid))
        parts, table, _ = pm.join(segs)
        pm.mark_swaps(parts, table, head["WEAPON"], fc.beats(rows))
        beats = fc.beats(rows)
        hidden = sum(b["n"] for b in beats if b["verb"] == "vanish")
        return parts, table, (beats[-1]["b"] - beats[0]["a"]) / 60, hidden

    def test_the_move_is_as_long_as_the_form(self):
        for path, cid in ((BASIC, "alice"), (CUT, "gintoki")):
            parts, table, length, _ = self.parts(path, cid)
            self.assertAlmostEqual(table[-1][1] + table[-1][2], length, delta=length * 0.02)
            self.assertNotIn("hold", str([list(p) for p in parts]))

    def test_swords_change_only_where_the_form_says(self):
        self.assertFalse(any("swap" in p for p in self.parts(BASIC, "alice")[0]))
        self.assertTrue(any("swap" in p for p in self.parts(CUT, "gintoki")[0]))

    def test_kept_clips_keep_their_folder(self):
        self.assertEqual(fc.as_part("custom/Alice_Basic"), "custom/Alice_Basic")
        self.assertEqual(fc.as_part("HSR_Idle"), "imported/HSR_Idle")


class Gestures(unittest.TestCase):
    """The recipes plan writes when no clip fits, on Alice's heavy: both hands grow a bomb, then one finger boops it."""
    @classmethod
    def setUpClass(cls):
        head, rows = form(HEAVY)
        segs, _ = pm.segments(rows, "alice", {}, head["WEAPON"], "H", fc.load_index("alice"))
        cls.parts = pm.join(segs)[0]
        made = [s for s in segs if s["kind"] == "recipe"]
        cls.cast, cls.boop = [pm.hand_recipe(s["clip"], s["group"], rows, head["SENTENCE"], s["length"], i == 1) for i, s in enumerate(made)]

    def test_the_cast_uses_both_arms_as_mirror_images(self):
        right, left = self.cast["keys"]["R_UpperArm"], self.cast["keys"]["L_UpperArm"]
        self.assertEqual([[t, x, -y, -z] for t, x, y, z, *_ in right], [k[:4] for k in left])
        self.assertEqual(self.cast["gesture"], "cast")

    def test_the_body_leans_as_the_form_says(self):
        self.assertAlmostEqual(self.boop["keys"]["Spine"][0][1], 4)
        self.assertAlmostEqual(max(k[1] for k in self.boop["keys"]["Spine"]), 8)
        self.assertAlmostEqual(self.cast["keys"]["Chest"][-1][1], -4.5)

    def test_keys_go_forward_in_time_and_the_swing_advice_stays_quiet(self):
        for r in (self.cast, self.boop):
            for line in r["keys"].values():
                self.assertEqual([k[0] for k in line], sorted({k[0] for k in line}))
            self.assertNotIn("strike too slow", "".join(x for x in lint_recipe.lint(r, "heavy", part=True).lines if not x.startswith("NOTE")))

    def test_planted_feet_come_from_the_idle(self):
        self.assertEqual(["legs" in p for p in self.parts], [False, True, True, False])


# every gesture, said the way references/gestures.md of the skill says it
SAID = {
    "flick": "fingers spring open", "flick_beside": "fingers flick open beside her shoulder", "snap": "snaps her fingers", "boop": "pokes it", "palm": "open palm toward the enemy", "point": "points at the enemy",
    "lob": "lobs it underhand", "tip_off": "tips it off the open palm", "throw": "hurls it overarm", "sweep": "sweeps the arm across", "chop": "chops with the edge of the hand",
    "raise": "raises the hand to the sky", "press_down": "presses down", "pull": "yanks it back", "beckon": "beckons her closer", "blow_kiss": "blows a kiss",
    "tap_across": "taps it up", "clap": "claps once", "spread": "spreads her arms wide", "overhead": "hands above the head, then down", "slam": "slams both fists down",
    "hand_on_hip": "hand on her hip", "chin": "hand to her chin", "hold_up": "holds it up on the raised palm", "receive": "catches it in the open palm",
    "hat_nudge": "tips her hat", "shade": "shades her eyes", "wave": "waves", "finger_wag": "wags a finger", "salute": "salutes",
    "shrug": "shrugs", "bow": "bows", "arms_crossed": "crosses her arms", "knuckles": "cracks his knuckles"}


def beat(verb, lead, pose, a=0, b=30, feet="planted", hint="recipe"):
    return {"a": a, "b": b, "n": b - a, "verb": verb, "lead": lead, "way": "none", "stance": "upright", "lean": "none", "feet": feet,
            "speed": "ease", "pose": pose, "hint": hint, "label": "%s %d>%d" % (verb, a, b)}


def made(lines, sentence="", head=None, body=None, lean="none"):
    """The recipes plan writes for a list of A rows (verb, lead, pose, frames[, feet, clip])."""
    _, rows = form(BASIC)
    at, a_rows = -30, []
    for verb, lead, pose, n, *more in lines:
        feet, hint = (more + ["planted", "recipe"][len(more):]) if more else ("planted", "recipe")
        a_rows.append(["%d>%d" % (at, at + n), verb, lead, "none", "upright", lean, feet, "ease", pose, hint])
        at += n
    rows = dict(rows, A=a_rows, H=[])
    segs = pm.segments(rows, "alice", {}, "none", "T", fc.load_index("alice"))[0]
    parts = pm.join(segs)[0]
    head = head or {"FEEL": "playful", "KIND": "light", "SENTENCE": sentence}
    return parts, [pm.hand_recipe(s["clip"], s["group"], rows, sentence, s["length"], False, head, body) for s in segs if s["kind"] == "recipe"]


class GestureLibrary(unittest.TestCase):
    def test_the_words_of_the_skill_page_find_every_gesture(self):
        self.assertEqual(set(SAID) | {"cast"}, set(gw.KNOWN))
        for name, words in SAID.items():
            lead = "both_hands" if gw.KNOWN[name].get("both") else "R_hand"
            self.assertEqual(gw.acts(beat("gesture", lead, words))["R"], name, words)

    def test_each_hand_does_its_own_part(self):
        got = gw.acts(beat("gesture", "L_hand", "taps the orb up once off the left fingertips so it drops into the open right palm at her waist"))
        self.assertEqual(got, {"R": "receive", "L": "tap_across"})
        self.assertEqual(gw.acts(beat("gesture", "L_hand", "taps it off the left fingertips into the open right palm"))["R"], "receive")
        self.assertEqual(gw.acts(beat("toss", "R_hand", "lobs it underhand; left arm loose"))["L"], "rest")

    def test_both_hands_need_a_gesture_each(self):
        fist = beat("gesture", "both_hands", "presses his right fist into the open left palm")
        self.assertEqual(gw.acts(fist), {"R": "knuckles", "L": "knuckles"})
        one = gw.tell({"beats": [beat("gesture", "both_hands", "the left hand catches it in the open palm, the right hand juggles")]}, "")
        self.assertEqual([x[0] for x in one if x[0] == "FAIL"], ["FAIL"], one)
        self.assertIn("leads with both_hands, but only the left hand gets a gesture", " ".join(x[1] for x in one))

    def test_an_unknown_gesture_fails_with_the_two_nearest(self):
        level, text = gw.tell({"beats": [beat("strike", "R_hand", "juggles three knives")]}, "")[0]
        self.assertEqual(level, "FAIL")
        near = text.split("Nearest: ")[1].split(". Fix")[0]
        self.assertEqual(near.count("("), 2)
        self.assertIn("gesture missing", text)
        self.assertEqual(gw.tell({"beats": [beat("strike", "R_hand", "lobs it")]}, ""), [("GESTURE", "strike 0>30: right hand: lob")])

    def test_a_clip_name_with_the_word_recipe_is_a_recipe(self):
        self.assertTrue(fc.says_recipe(beat("cast", "both_hands", "", hint="Stock_Magic_Spell_Casting, arms from a recipe")))
        self.assertTrue(fc.says_recipe(beat("cast", "both_hands", "", hint="recipe, held")))
        self.assertFalse(fc.says_recipe(beat("cast", "both_hands", "", hint="Stock_Magic_Spell_Casting")))
        self.assertFalse(fc.says_recipe(beat("run", "body", "", feet="run", hint="Some_Run, arms from a recipe")))

    def test_every_gesture_makes_a_sound_recipe_on_both_sides(self):
        for name, words in SAID.items():
            both = gw.KNOWN[name].get("both")
            strike = gw.KNOWN[name]["role"] == "strike"
            keys = {}
            for side in "RL":
                lead = "both_hands" if both else side + "_hand"
                rows = [("ready", "none", "stands", 10)]
                rows += [("gather", lead, "", 14), ("wait", lead, "", 8), ("strike", lead, words, 5), ("follow", lead, "", 10), ("hold", "none", "", 20)] if strike else \
                    [("gesture", lead, words, 40)]
                _, (r,) = made(rows + [("settle", "none", "", 40)], words)
                self.assertIsNotNone(r, name)
                for bone, line in r["keys"].items():
                    self.assertEqual([k[0] for k in line], sorted({k[0] for k in line}), "%s %s" % (name, bone))
                    self.assertLessEqual(line[-1][0], r["length"] + 0.001)
                bad = [x for x in lint_recipe.lint(r, "light", part=True).lines if x.startswith("FAIL")]
                with self.subTest(name + side):
                    self.assertEqual(bad, [])
                keys[side] = r["keys"]
            if not both:    # the mirror image; only the slow sway of a held pose goes the same way for both hands
                right, left = [[k[1], -k[2], -k[3]] for k in keys["R"]["R_UpperArm"]], [k[1:4] for k in keys["L"]["L_UpperArm"]]
                self.assertEqual(right[:2], left[:2], name)
                self.assertLess(max(abs(x - y) for r, l in zip(right, left) for x, y in zip(r, l)), 20, name)

    def test_a_hold_that_only_leans_is_a_recipe(self):
        hang = "leans back in the blast wind; right hand hangs loose by her side; left hand hangs loose by her side"
        _, (r,) = made([("ready", "none", "stands", 10), ("hold", "none", hang, 40), ("settle", "none", "", 40)], hang, lean="back")
        self.assertEqual(r["gesture"], "lean")
        self.assertLess(r["keys"]["Spine"][-1][1], r["keys"]["Spine"][0][1], "the back goes back")
        self.assertEqual([x for x in lint_recipe.lint(r, "light", part=True).lines if x.startswith("FAIL")], [])

    def test_several_gestures_flow_in_one_recipe(self):
        parts, recipes = made([("gather", "L_hand", "lifts the left hand", 10), ("wait", "L_hand", "", 6), ("strike", "L_finger", "snaps the left fingers", 4),
                               ("gesture", "L_hand", "taps it across off the left fingertips into the open right palm", 14),
                               ("gesture", "both_hands", "claps once", 20), ("settle", "none", "", 40)])
        self.assertEqual([r["gesture"] for r in recipes], ["snap receive tap_across clap"])
        for side in "RL":
            line = recipes[0]["keys"][side + "_UpperArm"]
            self.assertGreater(len({tuple(k[1:4]) for k in line}), 3)
        # no `ready` row: a moment of the idle comes first, and the move is as long as the rows
        self.assertIn("Idle", parts[0]["clip"])
        self.assertTrue(recipes[0]["hold_end"])

    def test_a_blow_right_after_a_clip_gets_its_wind_up_from_the_clip(self):
        rows = [("ready", "none", "", 10), ("step", "L_foot", "steps", 16, "step_L", "Shared_flame_reaver_Ani_Skill05_Pre"), ("toss", "R_hand", "lobs it", 8), ("follow", "R_hand", "", 10), ("settle", "none", "", 40)]
        parts, (r,) = made(rows)
        self.assertGreater(parts[-3]["blend"], 1.5 / 60)
        self.assertGreater(r["length"], 10 / 60)
        first, last = r["keys"]["R_UpperArm"][0], r["keys"]["R_UpperArm"][-1]
        self.assertGreater(abs(first[1] - last[1]), 40)


class FittedToTheBody(unittest.TestCase):
    """The hands get to the same place on every measured hero."""
    HEROES = ("alice", "gintoki")

    def one(self, name, side, hero, words=None):
        """-> (the recipe of one gesture, its motion, the picture of its hit or of its held pose)"""
        g, body = gw.KNOWN[name], gf.load(hero)
        lead = "both_hands" if g.get("both") else side + "_hand"
        if g["role"] == "strike":
            rows = [("ready", "none", "", 10), ("gather", lead, "", 20), ("strike", lead, words or SAID[name], 8), ("follow", lead, "", 12), ("settle", "none", "", 40)]
        else:
            rows = [("ready", "none", "", 10), ("gesture", lead, words or SAID[name], 40), ("settle", "none", "", 40)]
        r = made(rows, SAID[name], body=body)[1][0]
        m = gf.motion(body, r)
        return r, m, (8 if g["role"] == "strike" else len(m["bones"]["Neck"]["pos"]) - 1)

    def at(self, m, bone, i):
        return m["bones"][bone]["pos"][i]

    def test_the_palms_meet_on_every_body(self):
        for hero in self.HEROES:
            r, m, i = self.one("clap", "R", hero)
            right, left = self.at(m, "RightHand", i), self.at(m, "LeftHand", i)
            self.assertLess(math.dist(right, left), 0.06, hero)
            self.assertLess(abs(right[0] + left[0]) / 2, 0.06, hero)    # in the middle of the body
            for side in "RL":    # the clip builder must not push these arms apart again
                self.assertTrue(any(a <= i / 60 <= b for a, b in r["touch"][side]), hero)

    def test_a_hand_at_the_face_stays_beside_or_below_it(self):
        for hero in self.HEROES:
            for name in ("chin", "hat_nudge", "salute"):
                seconds, *_ = gf.hidden(gf.load(hero), self.one(name, "R", hero)[0])
                self.assertLessEqual(seconds, fc.LIMITS["look"]["face_s"], "%s %s" % (hero, name))

    def test_the_sweep_stays_below_the_chin_and_the_throw_ends_across_the_body(self):
        for hero in self.HEROES:
            _, m, i = self.one("sweep", "R", hero)
            chin = [h[1] + gf.load(hero).data["chin"][1] for h in m["bones"]["Head"]["pos"]]
            self.assertTrue(all(p[1] < c for p, c in zip(m["bones"]["RightHand"]["pos"][:i + 12], chin)), hero)
            _, m, i = self.one("throw", "R", hero)
            ends = [self.at(m, "RightHand", k)[0] for k in range(i, i + 13)]
            self.assertGreater(max(ends), 0, hero)    # past the middle, on the other side

    def test_a_gesture_goes_to_the_height_its_row_names(self):
        words = "rolls it across the hand %s"
        high, low = [self.one("tap_across", "L", "alice", words % at) for at in ("at head height", "at her waist")]
        self.assertGreater(self.at(high[1], "LeftHand", high[2])[1], self.at(low[1], "LeftHand", low[2])[1] + 0.2)

    def test_the_wrist_stays_within_its_limit(self):
        most = gf.FIT["wrist_most"]
        for hero in self.HEROES:
            r = self.one("tap_across", "L", hero, "rolls it across the hand at her waist")[0]
            self.assertLessEqual(max(abs(v) for k in r["keys"]["L_Hand"] for v in k[1:4]), most + 1, hero)

    def test_a_hero_without_measurements_keeps_the_poses(self):
        self.assertIsNone(gf.load("nobody"))
        r = made([("ready", "none", "", 10), ("gesture", "both_hands", "claps once", 40), ("settle", "none", "", 40)])[1][0]
        self.assertNotIn("touch", r)

    def test_a_hidden_face_is_told_before_any_picture(self):
        body = gf.load("gintoki")
        r = self.one("chin", "L", "gintoki")[0]
        seg = {"length": r["length"], "group": {"beats": [beat("gesture", "L_hand", "", 0, 40)]}}
        lines = pm.face_lines(body, [(seg, r)])
        self.assertEqual(len(lines), 1)
        self.assertRegex(lines[0], r"^WARN  beat gesture 0>40: the left arm .*hides the face.*Fix: ")
        self.assertEqual(pm.face_lines(body, [(seg, self.one("clap", "R", "gintoki")[0])]), [])

    def test_a_hand_before_the_face_is_held_lower(self):
        clear = self.one("palm", "R", "alice")
        with mock.patch.object(gf, "hidden", return_value=(9.0, 0.2, "Right", "front")):
            lower = self.one("palm", "R", "alice")
        self.assertLess(self.at(lower[1], "RightHand", 8)[1], self.at(clear[1], "RightHand", 8)[1] - 0.1)


class Step(unittest.TestCase):
    ROWS = [("ready", "none", "", 10), ("step", "L_foot", "steps", 10, "step_L", "Shared_flame_reaver_Ani_Skill05_Pre"), ("toss", "R_hand", "lobs it", 8), ("settle", "none", "", 40)]

    def test_the_foot_is_down_when_the_step_beat_ends(self):
        parts, (r,) = made(self.ROWS)
        step = next(p for p in parts if p.get("floor"))
        begin = sum((p.get("to", 0) - p.get("from", 0)) / p.get("speed", 1) + p.get("blend", 0) for p in parts[:parts.index(step)])
        end = begin + (step["to"] - step["from"]) / step.get("speed", 1) + step["blend"]
        self.assertAlmostEqual(end, 20 / 60, delta=0.02)
        self.assertAlmostEqual(r["length"], 8 / 60, delta=0.02)    # the toss keeps all its frames

    def test_only_a_step_is_kept_on_the_floor(self):
        self.assertEqual([p["clip"].split("/")[-1] for p in made(self.ROWS)[0] if "floor" in p], ["Shared_flame_reaver_Ani_Skill05_Pre"])


class HitTime(unittest.TestCase):
    def test_a_recipe_takes_the_hit_time_of_the_form(self):
        text = "\n".join(move.hit_note("alice", "Alice_Basic_TinySpark"))
        self.assertIn("from the form, 1.15 s", text)
        self.assertEqual(move.hit_note("alice", "No_Such_Form"), [])

    def test_a_clip_is_measured_and_only_the_nearest_stop_counts(self):
        plain = {"parts": [{"clip": "imported/HSR_Idle", "to": 0.1}, {"clip": "imported/X", "to": 1.0}]}
        _, rows, _ = move.load_form("alice", "Alice_Basic_TinySpark")
        rows = dict(rows, A=[[c.replace("R_finger", "R_hand") for c in r] for r in rows["A"]])
        with mock.patch.object(move, "load_move", return_value=(plain, [], {})), mock.patch.object(move, "load_form", return_value=({}, rows, [])):
            text = "\n".join(move.hit_note("alice", "Alice_Basic_TinySpark"))
        self.assertIn("planned 1.15 s", text)
        self.assertIn("detect_hits.sh", text)
        self.assertIn("nearest to 1.15 s", text)


class Body(unittest.TestCase):
    """The whole body takes part in a gesture that plan writes."""
    def recipe(self, feel="playful", lead="R", kind="basic"):
        head, rows = form(BASIC)
        head = dict(head, FEEL=feel, KIND=kind)
        rows = dict(rows, A=[[c.replace("R_", lead + "_") if i == 2 else c for i, c in enumerate(r)] for r in rows["A"]])
        segs = pm.segments(rows, "alice", {}, head["WEAPON"], "B", fc.load_index("alice"))[0]
        pm.join(segs)    # it writes the lengths
        seg = [s for s in segs if s["kind"] == "recipe"][0]
        return pm.hand_recipe(seg["clip"], seg["group"], rows, head["SENTENCE"], seg["length"], False, head)["keys"]

    def reach(self, line, axis):
        return max(k[axis] for k in line) - min(k[axis] for k in line)

    def test_hips_wind_up_against_the_hand_and_go_through(self):
        k = self.recipe()
        self.assertLess(k["Hips"][0][2], -10)
        self.assertGreater(max(x[2] for x in k["Hips"]), 10)
        self.assertLess(k["Hips_pos"][0][1], 0)
        self.assertGreater(k["Hips_pos"][-1][1], 0)

    def test_words_and_kind_choose_the_size(self):
        calm, playful, forceful = [self.reach(self.recipe(f)["Hips_pos"], 3) for f in ("calm", "playful", "huge")]
        self.assertLess(calm, playful)
        self.assertLess(playful, forceful)
        self.assertGreater(self.reach(self.recipe(kind="heavy")["Hips_pos"], 1), self.reach(self.recipe()["Hips_pos"], 1))

    def test_a_left_hand_gets_the_mirror_image_but_the_head_tilts_to_the_same_side(self):
        right, left = self.recipe(), self.recipe(lead="L")
        self.assertEqual([[t, -x, y, z] for t, x, y, z, *_ in right["Hips_pos"]], [k[:4] for k in left["Hips_pos"]])
        self.assertEqual([[t, x, -y, -z] for t, x, y, z, *_ in right["R_UpperArm"]], [k[:4] for k in left["L_UpperArm"]])
        for k in (right, left):
            tilt = sum(k[b][-1][3] for b in ("Hips", "Spine", "Chest", "Neck", "Head"))
            self.assertGreater(tilt, 6)

    def test_the_hold_keeps_moving_and_two_waves_are_written(self):
        head, rows = form(HEAVY)
        segs = pm.segments(rows, "alice", {}, head["WEAPON"], "H", fc.load_index("alice"))[0]
        pm.join(segs)
        s = [s for s in segs if s["kind"] == "recipe"][1]
        hips = pm.hand_recipe(s["clip"], s["group"], rows, head["SENTENCE"], s["length"], True, head)["keys"]["Hips_pos"]
        self.assertGreater(len({tuple(k[1:4]) for k in hips[-3:]}), 1)
        head, rows = form(BASIC)
        rows["A"][-1][8] = "hand flutters down in two small waves, hips shift back"
        parts = pm.join(pm.segments(rows, "alice", {}, head["WEAPON"], "B", fc.load_index("alice"))[0])[0]
        pm.mark_wave(parts, pm.fc.beats(rows))
        self.assertEqual(parts[-2]["wave"]["times"], 2)
        self.assertEqual(parts[-2]["wave"]["hand"], "R")

    def test_only_the_arm_moves(self):
        m = motion()
        for i, p in enumerate(m["bones"]["RightHand"]["pos"]):
            p[1] += i / 60
        self.assertIn("only the arm moves", mc.body_problems(m, "basic", None)[0][1])
        self.assertEqual(mc.body_problems(m, "idle", None), [])
        self.assertEqual(mc.body_problems(dict(m, companion_strikes=True), "basic", None), [])
        for b in ("Hips", "Chest", "Neck", "Head", "LeftUpperArm", "RightUpperArm", "LeftUpperLeg", "RightUpperLeg"):
            for i, p in enumerate(m["bones"][b]["pos"]):
                p[2] += 0.2 * i / 60
        self.assertEqual(mc.body_problems(m, "basic", None), [])


def stand(n=60):
    """A body that stands still, with arms down: face clear, hands outside the body, feet on the floor."""
    at = {"Hips": (0, 1.0, 0), "Spine": (0, 1.1, 0), "Chest": (0, 1.25, 0), "UpperChest": (0, 1.3, 0),
          "Neck": (0, 1.42, 0), "Head": (0, 1.5, 0)}
    for side, x in (("Left", 1), ("Right", -1)):
        for bone, p in (("Shoulder", (0.05, 1.38, 0)), ("UpperArm", (0.15, 1.36, 0)), ("LowerArm", (0.22, 1.1, 0)),
                        ("Hand", (0.25, 0.85, 0)), ("UpperLeg", (0.1, 0.95, 0)), ("LowerLeg", (0.1, 0.5, 0)),
                        ("Foot", (0.1, 0.08, 0)), ("Toes", (0.1, 0.0, 0.1))):
            at[side + bone] = (p[0] * x, p[1], p[2])
    ident = [0, 0, 0, 1]
    return {"fps": 60, "hip": 1.0, "toe": 0.0, "bones": {b: {"pos": [list(at[b]) for _ in range(n)], "rot": [ident] * n} for b in mc.MAIN}}


def put(m, bone, at, a=0, b=60):
    for i in range(a, b):
        m["bones"][bone]["pos"][i] = list(at)


class Look(unittest.TestCase):
    def test_a_still_body_is_fine(self):
        m = stand()
        self.assertEqual(ml.face_covered(m)[0], 0.0)
        self.assertEqual(ml.longest([ml.in_body(m, i) for i in range(60)])[0], 0.0)
        self.assertEqual(ml.ends_apart(m), 0.0)
        self.assertEqual(ml.off_floor(m, [(0, 60)])[0], 0.0)
        self.assertEqual(ml.pulled(ml.pull_back(m, 30)), [])

    def test_a_hand_before_the_face_hides_it_and_one_beside_it_does_not(self):
        m = stand()
        put(m, "RightHand", (0, 1.55, 0.3))
        t, _, side, view = ml.face_covered(m)
        self.assertEqual((round(t, 1), side), (1.0, "Right"))
        put(m, "RightHand", (-0.35, 1.55, 0.3))
        put(m, "RightLowerArm", (-0.35, 1.25, 0.2))
        self.assertEqual(ml.face_covered(m)[0], 0.0)

    def test_the_battles_own_camera_counts_when_it_is_known(self):
        m = stand()
        put(m, "RightHand", (0, 1.55, 0.3))
        self.assertEqual(ml.covers_face(m, 0, "battle", [[0, 1.6, 4]] * 60), "Right")
        self.assertIsNone(ml.covers_face(m, 0, "battle", [[0, 1.6, -4]] * 60))
        self.assertEqual(ml.covers_face(m, 0, "front", [[0, 1.6, -4]] * 60), "Right")    # the front view stays the front

    def test_finger_tips_are_used_when_the_model_has_them(self):
        m = stand()
        m["tips"] = {"Right": [[0, 1.57, 0.2]] * 60}
        self.assertGreater(ml.face_covered(m)[0], 0.9)

    def test_pull_back_feet_and_body(self):
        m = stand()
        put(m, "Hips", (0, 1.0, -0.1), 10, 30)
        put(m, "Hips", (0, 1.0, 0.1), 30, 60)
        self.assertEqual(ml.pulled(ml.pull_back(m, 30)), ["hips", "hand"])    # the hand is measured from the hips
        put(m, "LeftFoot", (0.1, 0.28, 0))
        put(m, "LeftToes", (0.1, 0.2, 0.1))
        put(m, "LeftFoot", (0.1, 0.08, 0), 0, 1)
        put(m, "LeftToes", (0.1, 0.0, 0.1), 0, 1)
        far, foot, _ = ml.off_floor(m, [(0, 60)])
        self.assertEqual((round(far, 2), foot), (0.2, "Left"))
        self.assertEqual(ml.off_floor(m, [(0, 60, "Left")])[0], 0.0)    # the foot that kicks may leave the floor
        self.assertEqual(ml.off_floor(m, [(0, 60, "Right")])[1], "Left")    # the foot he stands on may not
        put(m, "RightHand", (0, 1.15, 0))
        self.assertEqual(ml.in_body(m, 5), "Right")

    def test_every_question_gets_a_line_and_a_no_says_what_to_change(self):
        m = stand()
        put(m, "RightHand", (0, 1.55, 0.3))
        move = {"parts": [{"clip": "custom/H"}]}
        keys = {"R_UpperArm": [[0, [-30, 0, 0]], [0.5, [-40, 0, 0]], [1.0, [-40, 0, 0]]]}
        w = where(False, "custom/H", 60, [{"verb": "strike", "a": 0.4, "b": 0.5, "feet": "planted", "lead": "R_hand", "pose": "slaps forward"}])
        files = ml.Files(move, "H.move.json", {"custom/H": ("H_hand.json", {"keys": keys})}, w)
        out, problems = ml.answers(m, "basic", files, None)
        self.assertEqual([x.partition("ANSWER ")[2][0] for x in out], ["1", "2", "3", "4", "5", "6"])
        face = [text for level, text in problems if "face" in text]
        self.assertIn("add 20 on x of R_UpperArm", face[0])
        self.assertEqual({level for level, text in problems if "face" in text}, {"WARN"})


class UnknownClip(unittest.TestCase):
    """A form may leave out the folder of a clip; when several clips fit, the choices are printed."""

    def test_it_says_the_full_name(self):
        entries = [{"id": "stock/Stock_Martelo_2"}, {"id": "saber/Attack01"}]
        said = lambda hint: fc.unknown_clip({"beats": [{"hint": hint}]}, "nobody", entries)
        with mock.patch.object(fc, "own_clips", return_value=({}, {"Mix_Mine"})):
            self.assertIsNone(said("Stock_Martelo_2 0.22-0.28"))
            self.assertIsNone(said("imported/Mix_Mine 0.22-0.28"))
            twice = fc.unknown_clip({"beats": [{"hint": "Ani_Run 0.10-0.20"}]}, "nobody", [{"id": "saber/Ani_Run"}, {"id": "welt/Ani_Run"}])
            self.assertIn("write one of saber/Ani_Run, welt/Ani_Run", twice)
            self.assertIn("with its folder", said("Stock_Nothing 0.22-0.28"))
            self.assertIsNone(said("stock/Stock_Martelo_2 0.22-0.28"))
            self.assertIsNone(said("Mix_Mine 0.22-0.28"))
            self.assertIsNone(said("raises the hand slowly"))


class StopLines(unittest.TestCase):
    """Every stop is one line that starts with STOP; only memory gets WAIT and its own exit code."""

    def run_main(self, *args):
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            code = move.main(list(args))
        return code, out.getvalue()

    def test_a_stop_names_the_next_action(self):
        code, said = self.run_main("alice", "form", "pipeline/alice/forms/No_Such.form.md")
        self.assertEqual(code, 2)
        self.assertRegex(said, r"\ASTOP  .*Fix: .*\n\Z")

    def test_no_memory_is_its_own_code_and_word(self):
        with mock.patch("builtins.open", mock.mock_open(read_data="MemAvailable:  1024000 kB\n")):
            with self.assertRaises(move.WaitMemory) as raised:
                move.check_memory()
        with mock.patch.object(move, "do_reindex", side_effect=raised.exception):
            code, said = self.run_main("alice", "reindex")
        self.assertEqual(code, 3)
        self.assertRegex(said, r"\AWAIT memory: .*Next: .*\n\Z")

    def test_a_misspelled_command_stops(self):
        out = io.StringIO()
        with contextlib.redirect_stderr(out), self.assertRaises(SystemExit) as gone:
            move.main(["alice", "kepp"])
        self.assertEqual(gone.exception.code, 2)
        self.assertRegex(out.getvalue(), r"\ASTOP  ")

    def test_a_length_far_from_the_form_fails(self):
        where = mc.Where([(0.0, 2.0, 2.0, True, "imported/X")], [{"a": 0, "b": 120, "label": "x", "verb": "idle"}])
        self.assertEqual(move.length_line(where, 2.1, 3)[0], "PASS")
        self.assertIn('lower "to" of part 3', move.length_line(where, 2.5, 3)[1])


class Hands(unittest.TestCase):
    def lint(self, shape):
        r = {"name": "H", "length": 1.0, "hold_end": True, "keys": {"R_hand_shape": [[0, "flick"], [0.5, shape]]}}
        return "\n".join(lint_recipe.lint(r, "basic", part=True).lines)

    def test_named_hands(self):
        self.assertNotIn("hand_shape", self.lint("open"))
        self.assertIn("FAIL", self.lint("banana"))



class BattleCamera(unittest.TestCase):
    """Which camera the third row of the try pictures gets."""
    def args(self, name, cid="alice"):
        got, words = move.battle_camera(cid, name, move.where_of(cid, name, [])[0])
        return dict(x[2:].split("=", 1) for x in got), words

    def test_a_move_that_is_not_wired_gets_what_wire_would_choose(self):
        with mock.patch.object(move.wire_move, "dict_get", return_value=""):    # as if the skin does not play it yet
            got, words = self.args("Alice_Light_PrototypeB")
        self.assertEqual((got["cam-move"], got["cam-times"]), ("flight_follow", "there 12"))    # of two shots the last before the hit
        self.assertIn("wire will choose", words)
        self.assertEqual(got["cam-height"], "1.956")

    def test_a_wired_move_gets_the_camera_of_its_timeline(self):
        got, words = self.args("Alice_Basic_TinySpark")
        self.assertEqual(got["cam-move"], "face_front")
        self.assertGreaterEqual(float(got["cam-start"]), 0)    # later than 0 while the form is longer than the timeline it was wired to
        self.assertIn("as wired", words)

    def test_a_move_without_a_form_keeps_the_old_view(self):
        self.assertEqual(move.battle_camera("alice", "No_Such_Form", None), ([], None))


class Bring(unittest.TestCase):
    """move.sh <id> bring <hero>/<Clip>: what it refuses, before any Godot run."""

    def setUp(self):
        known = fc_by = {e["id"]: e for e in fc.load_index()}
        self.mine = fc.own_clips("alice")[1]
        self.new = next(c for c in sorted(known) if c.split("/")[0] != "alice" and not ct.raw(fc_by[c]) and fc.fetchable(c) and fc.brought_name(c) not in self.mine)
        self.far = next(c for c in sorted(known) if c.startswith("accad/"))

    def refusal(self, clip):
        with self.assertRaises(move.Stop) as e:
            move.bring_name("alice", clip)
        return str(e.exception)

    def test_a_clip_of_another_hero_in_the_project_is_accepted(self):
        self.assertEqual(move.bring_name("alice", self.new), "Shared_" + self.new.replace("/", "_"))

    def test_unknown_missing_and_brought_clips_are_refused(self):
        for clip in ("", "welt", "welt/No_Such_Clip", "../alice/x", "Shared_x --out=y"):
            self.assertIn("`find` knows", self.refusal(clip), clip)
        self.assertIn("not in the project", self.refusal(self.far))
        self.assertIn("already there", self.refusal("flame_reaver/Ani_Skill05_Pre"))

    def test_a_refusal_ends_with_one_line_and_starts_nothing(self):
        out = io.StringIO()
        with mock.patch.object(move.subprocess, "run") as run, contextlib.redirect_stdout(out):
            self.assertEqual(move.main(["alice", "bring", "welt/No_Such_Clip"]), 2)
        run.assert_not_called()
        self.assertRegex(out.getvalue(), r"\ASTOP  FAILED: .+\n\Z")

    def run_bring(self, cid, clips, ok):
        """do_bring with Godot played by the test. -> (what it printed, exit code, the Godot calls)"""
        calls = []

        def godot(script, *args):
            calls.append(script)
            jobs = json.load(open(os.path.join(ROOT, args[0].split("=res://")[1])))
            if script == "export_clip.gd":
                for e in jobs:
                    open(os.path.join(ROOT, e["out"][6:]), "w").close()
            else:
                rows = [{"name": c["name"], "ok": ok} for j in jobs["jobs"] for c in j["clips"]]
                json.dump({"results": rows}, open(os.path.join(ROOT, args[1].split("=res://")[1]), "w"))
                self.jobs = jobs["jobs"]
            return 0 if ok else 1, "import_clip: no bones"
        out, names = io.StringIO(), {fc.brought_name(c) for c in clips} | self.mine
        with mock.patch.object(move, "godot", side_effect=godot), mock.patch.object(move, "check_memory"), contextlib.redirect_stdout(out), \
                mock.patch.object(fc, "own_clips", side_effect=lambda *a: ({}, names if "import_clips_batch.gd" in calls else self.mine)), mock.patch.object(move, "do_measure"):
            code = move.main([cid, "bring", *clips])
        return out.getvalue(), code, calls

    def tearDown(self):    # the played Godot leaves empty files
        shared = os.path.join(ROOT, "pipeline/alice/work/shared")
        for f in os.listdir(shared) if os.path.isdir(shared) else []:
            if os.path.isfile(os.path.join(shared, f)) and not os.path.getsize(os.path.join(shared, f)):
                os.remove(os.path.join(shared, f))

    def test_a_failed_import_says_failed_and_never_brought(self):
        said, code, _ = self.run_bring("alice", [self.new], False)
        self.assertEqual(code, 2)
        self.assertRegex(said, r"\ASTOP  FAILED: .*no bones .*\n\Z")

    def test_many_clips_take_one_export_and_one_import(self):
        clips = ["saber/Adv_Ani_DrawWeapon01AS", "saber/Adv_Ani_DrawWeapon01BS", "ual1/Sprint_Loop", "stock/Stock_Flying_Kick", "welt/Ani_Skill01"]
        said, code, calls = self.run_bring("alice", clips, True)
        self.assertEqual((code, calls), (0, ["export_clip.gd", "import_clips_batch.gd"]), said)
        self.assertEqual(said.count("BROUGHT imported/Shared_"), 5)
        by = {j["clips"][0]["anim"]: j for j in self.jobs}
        self.assertEqual(len(by["Adv_Ani_DrawWeapon01AS"]["clips"]), 2)    # one file for one hero
        self.assertEqual(by["Adv_Ani_DrawWeapon01AS"]["source_profile"], "saber")
        stock = by["mixamo_com"]    # from its own file: the library it is measured from has no fingers, a fist would arrive open
        self.assertRegex(stock["file"], r"^res://assets/animations/stock/.+\.fbx$")
        self.assertTrue(stock["fingers"])
        self.assertNotIn("source_profile", stock)
        self.assertTrue(by["Sprint_Loop"]["clips"][0]["loop"] and by["Sprint_Loop"]["clips"][0]["no_root_motion"])
        self.assertTrue(all(j["fit_body"] for j in self.jobs))

    def test_a_clip_that_is_there_is_named_and_not_brought_again(self):
        out, hook = io.StringIO(), "stock/Stock_Hook_Punch"
        with mock.patch.object(fc, "own_clips", return_value=({("stock", "Stock_Hook_Punch"): ("Mix_Hook", 0.0, None)}, {"Mix_Hook"})), \
                mock.patch.object(move, "godot") as godot, contextlib.redirect_stdout(out):
            self.assertIn("ALREADY THERE as imported/Mix_Hook", fc.bring("mydei", hook)[0])
            self.assertEqual(move.main(["mydei", "bring", hook]), 0)
        godot.assert_not_called()
        self.assertIn("ALREADY THERE  imported/Mix_Hook", out.getvalue())
        self.assertNotIn("STOP", out.getvalue())

    def test_a_clip_cut_out_of_the_whole_is_not_the_whole_clip(self):
        with mock.patch.object(fc, "own_clips", return_value=({("stock", "Stock_Hook_Punch"): ("Mix_Hook", 0.4, 1.0)}, {"Mix_Hook"})):
            self.assertIsNone(fc.on_hero("mydei", "stock/Stock_Hook_Punch"))

    def test_find_prints_the_one_command(self):
        self.assertIn("tools/anim/move.sh alice bring " + self.new, fc.bring("alice", self.new)[0])
        self.assertIn("NOT IN THE PROJECT", fc.bring("alice", self.far)[0])


class Travel(unittest.TestCase):
    """A beat that covers ground: the way of moving must fit the metres and the frames."""

    def test_distance_and_time_name_the_way_of_moving(self):
        for m, n, way in ((1.0, 20, "step"), (1.5, 80, "walk"), (3.0, 35, "run"), (5.0, 59, "run"), (5.0, 40, "dash"), (6.0, 48, "dash"), (3.0, 12, "leap")):
            self.assertEqual(travel.way(m, n), way, (m, n))
        self.assertIsNone(travel.way(3.0, 80))

    def test_a_walk_is_two_metres_at_most(self):
        said = lambda m, n: travel.problems({"G": [["-%d" % n, "0.0"], ["0", str(m)]]}, [(-n, 0, "walk", "strolls")])
        self.assertEqual(said(1.5, 80), [])
        (level, text), = said(2.6, 130)
        self.assertEqual(level, "WARN")
        self.assertIn("A walk is 2 m at most", text)

    def test_the_table_of_the_skill_is_true(self):
        self.assertEqual([travel.frames_for(w, m) for m in (3, 5, 6) for w in ("run", "dash")], [(29, 49), (20, 28), (47, 83), (32, 46), (57, 99), (39, 56)])

    def test_a_wrong_way_fails_and_names_the_right_one(self):
        def said(m, n, verb):
            rows = {"G": [["-%d" % n, "0.0"], ["0", str(m)]]}
            return travel.problems(rows, [(-n, 0, verb, "stepping")])
        self.assertEqual(said(5.0, 59, "run") + said(5.0, 40, "run") + said(1.0, 20, "step"), [])
        for m, n, verb, word in ((5.0, 20, "step", "leap"), (5.0, 59, "step", "a run"), (0.0, 40, "run", "on the spot"), (3.0, 80, "run", "no way of moving")):
            (level, text), = said(m, n, verb)
            self.assertEqual(level, "FAIL")
            self.assertIn(word, text)

    def test_a_loop_covers_the_distance_and_ends_on_its_last_foot(self):
        e = {"length": 0.7, "cycle": {"speed": 5.0, "step": 1.8}}
        speed, pieces, steps = travel.cycle_pieces(e, 5.4, 60, 1.0)
        self.assertAlmostEqual(speed, 5.4 / 5.0)
        self.assertAlmostEqual(sum(b - a for a, b in pieces) / speed, 1.0, delta=2 / 60)
        self.assertEqual(pieces[-1][1], 0.7)
        self.assertAlmostEqual(steps, 3.0)


class Contacts(unittest.TestCase):
    """The rules of `form` for misses, late wounds and buffs."""

    def fails(self, path, *swaps, level="FAIL"):
        text = check_form.forms(path)[0]
        for a, b in swaps:
            self.assertIn(a, text)
            text = text.replace(a, b)
        return [x for x in check_form.check(text) if x.startswith(level)]

    def test_the_limits_are_those_of_the_reference_pages(self):
        c = check_form.CONTACT
        self.assertEqual((c["miss_gap"], c["evade_lead"], c["misses_apart"]), ([0.08, 0.25], [3, 14], 28))
        for page in ("two-bodies.md", "timing.md"):
            text = open(os.path.join(ROOT, ".claude/skills/animate-moves/references", page), encoding="utf-8").read().replace("\n", " ")
            self.assertRegex(text, r"0\.08 to\s+0\.25 m", page)
            self.assertRegex(text, r"28 ", page)

    def test_the_heavy_with_two_misses_and_the_late_cut_pass(self):
        self.assertEqual(self.fails(KICK) + self.fails(CUT), [])

    def test_a_buff_needs_its_ally(self):
        self.assertEqual(self.fails(BUFF), [])
        self.assertTrue(any("power_up" in x for x in self.fails(BUFF, ("power_up", "receive"))))


class Buff(unittest.TestCase):
    def test_try_and_keep_never_take_the_slot_of_the_light(self):
        self.assertEqual(move.form_kind("alice", "Alice_Buff_StandTall"), "buff")
        self.assertEqual(move.form_kind("alice", "Alice_Light_PrototypeB"), "light")

    def test_wire_writes_nothing(self):
        import wire_move
        skin = os.path.join(ROOT, "content/skins/alice_default.tres")
        before = open(skin, "rb").read()
        with mock.patch.object(wire_move, "save", side_effect=AssertionError("a buff was saved")):
            said = wire_move.wire("alice", BUFF)[1]
        self.assertEqual(open(skin, "rb").read(), before)
        self.assertIn("no slot for a buff", " ".join(said))


class Weapons(unittest.TestCase):
    def test_the_form_line_names_the_kind(self):
        for line, kind in (("none; hands open", "bare"), ("great sword in the right hand, both hands on it", "big"), ("katana: sheathed", "one_hand"), ("a staff", "caster")):
            self.assertEqual(ct.wanted(line), kind)

    def test_a_clip_of_another_weapon_fits_worst(self):
        self.assertEqual([ct.fits(a, b) for a, b in (("bare", "bare"), ("any", "bare"), ("one_hand", "bare"), ("bare", "big"), ("two_hand", "big"))], [1, .5, 0, 0, .5])

    def test_where_each_weapon_is(self):
        line = "bokuto: in the right hand from the run (-84) > hip on the hop home (36); katana stays at the hip"
        places = pm.weapon_places("gintoki", line)
        self.assertEqual(places["bokuto"], [(None, "hip"), (-84, "right_hand"), (36, "hip")])
        self.assertEqual(pm.weapon_places("gintoki", "none")["katana"], [(None, "hip")])
        parts = [{"clip": "imported/A"}, {"clip": "imported/B"}, {"clip": "imported/C"}]
        table = [("a", 0.0, 0.2, 0, None), ("b", 0.3, 1.0, 0, None), ("c", 2.2, 0.5, 0, None)]
        pm.mark_weapons(parts, table, places, [{"a": -96}])
        self.assertEqual([p["weapons"]["bokuto"] for p in parts], ["hip", "right_hand", "hip"])

    def test_drawing_and_putting_back_have_clips(self):
        known = fc.load_index("gintoki")
        for tag in ("draw", "sheathe"):
            self.assertTrue(any(tag in ct.tags(e) and ct.can_fetch(e) for e in known), tag)


class Offers(unittest.TestCase):
    """What find and plan may name."""

    def groups(self, path, cid):
        head, rows = form(path)
        return fc.answers(rows, cid, weapon=head["WEAPON"]), rows

    def test_only_clips_that_bring_can_fetch(self):
        known = {e["id"]: e for e in fc.load_index("gintoki")}
        found = [c["source"] for g in self.groups(KICK, "gintoki")[0] for c in g["found"]]
        self.assertTrue(found)
        for clip in found:
            self.assertTrue(clip not in known or ct.can_fetch(known[clip]), clip)
            self.assertFalse(clip.startswith(("accad/", "cmu/")), clip)

    def test_a_travelling_beat_gets_a_run(self):
        groups, _ = self.groups(KICK, "gintoki")
        known = {e["id"]: e for e in fc.load_index("gintoki")}
        run = next(g for g in groups if g["main"]["verb"] == "run")
        self.assertTrue({"run", "dash"} & set(ct.tags(known[run["found"][0]["source"]])), run["found"][0]["source"])

    def test_every_named_span_is_kept(self):    # the change into the first piece plays over its start; every end is exact
        head, rows = form(KICK)
        segs, _ = pm.segments(rows, "gintoki", {}, head["WEAPON"], head["MOVE"], fc.load_index("gintoki"))
        spans = [(p.get("from"), p.get("to")) for p in pm.join(segs)[0] if "Melee_Hook" in p["clip"]]
        self.assertEqual([b for _, b in spans], [0.17, 0.31, 0.47])
        self.assertGreaterEqual(spans[0][0], 0.04)

    def test_a_man_is_never_offered_a_womans_run(self):
        known = [e for e in fc.load_index() if e["id"].startswith(("hsr_male/", "hsr_maid/"))]
        for hero, own in (("gintoki", "hsr_male"), ("alice", "hsr_maid")):
            self.assertEqual({e["id"].split("/")[0] for e in known if ct.suits(e, hero)}, {own})


class FailedPlan(unittest.TestCase):
    def test_it_writes_nothing(self):
        head, rows = form(KICK)
        with mock.patch.object(pm, "write") as write, mock.patch.object(pm, "recipes_of", side_effect=lambda segs, *_: [(dict(segs[1], clip="No_Such_Gesture", length=0.5), None)]):
            code, said = pm.plan("gintoki", head["MOVE"], head, rows, {})
        write.assert_not_called()
        self.assertEqual(code, 1)
        self.assertIn("Nothing was written", said[0])
        with mock.patch.object(pm, "write") as write, mock.patch.object(pm, "segments", side_effect=pm.CannotPlan("no clip")):
            self.assertEqual(pm.plan("gintoki", head["MOVE"], head, rows, {})[0], 1)
        write.assert_not_called()


class Refresh(unittest.TestCase):
    def test_a_new_plan_replaces_the_old_file_and_keeps_a_copy(self):
        with tempfile.TemporaryDirectory() as root, mock.patch.object(fc, "ROOT", root):
            path = os.path.join(root, "Kick.move.json")
            self.assertTrue(pm.refresh("alice", path, "one").startswith("WROTE"))
            self.assertTrue(pm.refresh("alice", path, "one").startswith("SAME"))
            said = pm.refresh("alice", path, "two")
            self.assertTrue(said.startswith("REPLACED"))
            backup = os.path.join(root, "pipeline", "alice", "work", "before_plan", "Kick.move.json")
            self.assertIn(backup, said)
            with open(path) as new, open(backup) as old:
                self.assertEqual((new.read(), old.read()), ("two", "one"))


class BareHero(unittest.TestCase):
    """A hero without any earlier move: no recipes, no work folder, no clip list of his own, no measured body."""

    def test_the_first_plan_makes_its_own_folders(self):
        with tempfile.TemporaryDirectory() as root, mock.patch.object(fc, "ROOT", root):
            for path in ("recipes/Punch_hand.json", "recipes/Punch.move.json"):
                self.assertTrue(pm.refresh("nobody", os.path.join(root, "pipeline", "nobody", path), "{}").startswith("WROTE"))

    def test_a_form_is_checked_and_planned(self):
        head, rows = form(CALM)
        self.assertEqual([x for x in check_form.check(check_form.forms(CALM)[0]) if x.startswith("FAIL")], [])
        segs = pm.segments(rows, "mydei", {}, "none", "T", fc.load_index("nobody"))[0]    # only his idle is known
        clips = [p["clip"] for p in pm.join(segs)[0]]
        self.assertIn("imported/Shared_stock_Stock_Hook_Punch", clips)
        self.assertIn("imported/Shared_ual1_Walk_Formal_Loop", clips)


class Backups(unittest.TestCase):
    def test_a_second_new_plan_does_not_lose_the_first_old_file(self):
        with tempfile.TemporaryDirectory() as root, mock.patch.object(fc, "ROOT", root):
            path = os.path.join(root, "Kick.move.json")
            for text in ("tuned by hand", "two", "three"):
                pm.refresh("alice", path, text)
            pm.write(path, "two")
            said = pm.refresh("alice", path, "four")    # the same text as the newest copy: no new one
            folder = os.path.join(root, "pipeline", "alice", "work", "before_plan")
            self.assertEqual(sorted(os.listdir(folder)), ["Kick.move.json", "Kick.move.json.2"])
            self.assertIn("Kick.move.json.2", said)
            with open(os.path.join(folder, "Kick.move.json")) as f:
                self.assertEqual(f.read(), "tuned by hand")

    def test_wiring_again_keeps_the_copy_from_before_the_first_wire(self):
        import io
        import contextlib
        import wire_move as wm
        with tempfile.TemporaryDirectory() as root, mock.patch.object(wm, "ROOT", root), contextlib.redirect_stdout(io.StringIO()):
            wm.put("skin.tres", "x")
            wm.put("a/move.tres", "original")
            wm.save("alice", "basic", {"a/move.tres": "wired"}, "skin.tres", "x", {})
            wm.put("a/move.tres", "tuned by hand")
            wm.save("alice", "basic", {"a/move.tres": "wired again"}, "skin.tres", "x", {})
            self.assertEqual(wm.read("pipeline/alice/work/before_wire_older/basic/a__move.tres"), "original")


class LetsGo(unittest.TestCase):
    """A hand that only lets something go is no blow; a hand that rests on the hip is no arm inside the body."""
    TIP, SLAP = "tips her palm, the orb rolls off her fingertips", "slaps the orb forward"

    def beat(self, pose):
        return dict(verb="strike", a=0.4, b=0.5, feet="planted", lead="R_hand", pose=pose, label="A 0>6")

    def test_only_a_gentle_gesture_is_gentle(self):
        self.assertTrue(gw.gentle(self.beat(self.TIP)))
        self.assertFalse(gw.gentle(self.beat(self.SLAP)))

    def test_nobody_asks_it_for_speed_or_a_pull_back(self):
        for pose, asked in ((self.TIP, False), (self.SLAP, True)):
            w = where(False, "custom/H", 60, [self.beat(pose)])
            slow = [text for _, text in mc.strike_problems(stand(), w, [], [{"clip": "custom/H"}]) if "strike too slow" in text]
            self.assertEqual(bool(slow), asked, pose)
            files = ml.Files({"parts": [{"clip": "custom/H"}]}, "H.move.json", {"custom/H": ("H_hand.json", {"keys": {}})}, w)
            line = next(x for x in ml.answers(stand(), "basic", files, None)[0] if "ANSWER 2" in x)
            self.assertEqual("not asked" in line, not asked, line)

    def test_a_resting_hand_may_touch_but_never_sink_in(self):
        text = "arm inside body: 93 of 122 frames, up to %s m (%s)"
        self.assertTrue(move.only_rests(text % ("0.04", "Right hand 93"), {"Right"}))
        self.assertFalse(move.only_rests(text % ("0.09", "Right hand 93"), {"Right"}))    # too deep
        self.assertFalse(move.only_rests(text % ("0.04", "Right hand 93, Right forearm 5"), {"Right"}))    # more than the hand
        self.assertFalse(move.only_rests(text % ("0.04", "Left hand 93"), {"Right"}))    # that hand rests nowhere


class Reindex(unittest.TestCase):
    def test_a_hero_without_kept_clips_is_still_measured(self):
        with mock.patch.object(move.os.path, "isfile", return_value=False), mock.patch.object(move, "do_measure") as measure, contextlib.redirect_stdout(io.StringIO()):
            self.assertEqual(move.do_reindex("phainon"), 0)
        measure.assert_called_once_with("phainon")


class ArmsAndPlace(unittest.TestCase):
    def test_words_ask_for_arms_held_back(self):
        beat = {"verb": "run", "pose": "low run, both arms straight back"}
        self.assertEqual(pm.arms_of(beat), "Arms_Back")
        self.assertIsNone(pm.arms_of(dict(beat, pose="runs, fists pumping")))
        self.assertIsNone(pm.arms_of(dict(beat, verb="strike")))

    def test_a_sword_carried_low_holds_only_a_running_arm(self):
        beat = {"verb": "run", "pose": "an even run, sword low at his side; left arm swings loose"}
        self.assertEqual(pm.arms_of(beat), "Arms_SwordLow")
        self.assertIsNone(pm.arms_of(dict(beat, verb="wait")))
        keys = json.load(open(os.path.join(ROOT, "tools/anim/recipes/Arms_SwordLow.json"), encoding="utf-8"))["keys"]
        self.assertFalse([k for k in keys if k.startswith("L_")], "the left arm keeps the swing of the clip")

    def test_the_last_stride_of_a_run_is_the_whole_change_into_a_standing_clip(self):
        run = {"clip": "imported/Run", "kind": "run", "n": 40, "to": 0.6, "from": 0.0}
        step = {"clip": "imported/Slash", "kind": "step", "n": 12, "from": 0.28, "to": 0.45, "last_stride": True}
        self.assertEqual(pm.blend_frames(run, step), 10)
        self.assertLess(pm.blend_frames(run, dict(step, last_stride=False)), 10)

    def test_a_clip_that_walks_off_is_kept_at_home(self):
        self.assertTrue(pm.leaves({"travel": 1.4, "air": []}) and pm.leaves({"travel": 0.0, "air": [{"t0": 0, "t1": 1}]}))
        self.assertFalse(pm.leaves({"travel": 0.1, "air": []}))



class Reading(unittest.TestCase):
    """The reading time: whoever sees a move once, at normal speed, can take in every new thing."""
    FORMS = [BASIC, LIGHT, HEAVY, BUFF, KICK, CUT] + [os.path.join(ROOT, "pipeline", p) for p in
             ("gintoki/forms/Gintoki_Basic_OneCut.form.md", "phainon/forms/Phainon_Heavy_Skyfall.form.md")]

    def check(self, path, *swaps):
        text = check_form.forms(path)[0]
        for a, b in swaps:
            self.assertRegex(text, a)
            text = re.sub(a, b, text)
        return check_form.check(text)

    def fails(self, path, *swaps):
        return [x for x in self.check(path, *swaps) if x.startswith("FAIL")]

    def test_our_moves_can_be_read_and_say_what_the_viewer_sees(self):
        for path in self.FORMS:
            out = self.check(path)
            self.assertEqual([x for x in out if x.startswith("FAIL")], [], path)
            self.assertEqual(sum(x.startswith("What the viewer sees: ") for x in out), 1, path)

    def test_the_line_lists_each_thing_with_its_seconds(self):
        line = next(x for x in self.check(BASIC) if x.startswith("What the viewer"))
        for part in ("smug 0.50 s > spark: folds itself like paper 0.50 s > [fingers flick open beside her shoulder] > spark: rises 0.25 m 0.40 s > THE HIT", "After the last hit: 0.60 s"):
            self.assertIn(part, line)

    def test_a_slow_walk_right_after_the_vanish_is_time_to_see_him(self):
        self.assertEqual(self.fails(CALM), [])
        _, rows = form(CALM)
        self.assertEqual(reading.problems("basic", rows, {0: 12}), [])
        next(r for r in rows["A"] if r[1] == "walk")[1] = "run"    # a run does not count
        (level, text), = reading.problems("basic", rows, {0: 12})
        self.assertEqual(level, "FAIL")
        self.assertIn("the time counts from the end of the vanish. Write this row as -182>-178; everything before it moves 30 earlier", text)

    def test_a_prop_that_appears_too_late_says_how_far_to_move(self):
        out = self.fails(BASIC, (r"P \| -57>-39 \| spark \| appear", "P | -45>-39 | spark | appear"))
        self.assertEqual(len(out), 1)
        self.assertIn("P -45>-39 spark appear", out[0])
        self.assertIn("start this at -57; everything before it moves 12 earlier", out[0])

    def test_a_flight_that_is_too_quick(self):
        _, rows = check_form.parse(check_form.forms(BASIC)[0])
        rows["P"][2][0] = "-16>0"
        out = [x[1] for x in reading.problems("basic", rows, {0: 4}, 180)]
        self.assertTrue(any("P -16>0 spark fly" in x and "start at -24" in x for x in out), out)

    def test_a_pose_before_the_blow_must_stand(self):
        out = self.fails(BASIC, (r"-87>-57 \| gather", "-87>-47 | gather"), (r"-57>-27 \| wait", "-47>-27 | wait"))
        self.assertEqual(out, [])
        out = self.fails(BASIC, (r"-87>-57 \| gather", "-87>-47 | gather"), (r"-57>-27 \| wait", "-47>-37 | wait"), (r"A \| -27>-23 \| strike", "A | -37>-33 | strike"), (r"A \| -23>-13", "A | -33>-23"),
                         (r"A \| -13>8 ", "A | -23>8 "), (r"C \| -24 ", "C | -34 "), (r"-39>-24 ", "-39>-34 "), (r"P \| -24>0", "P | -34>0"))
        self.assertTrue(any("the pose before the blow stands 0.17 s" in x and "start at -52" in x for x in out), out)

    def test_no_fast_camera_while_something_must_be_read(self):
        for row, word in ((r"face    \| cut    \| still   ", "hand | push | quick, 10% closer"), (r"M \| -93>-12 \| face    \| cut ", "M | -85>-70 | hand | push ")):
            out = self.fails(BASIC, (row, word))
            self.assertTrue(out and all("a fast camera move while" in x for x in out), out)
        self.assertEqual(self.fails(BASIC, (r"face    \| cut    \| still   ", "hand | push | 10% closer, never quick")), [])

    def test_a_whip_during_a_flight_is_over_before_the_blast(self):
        self.assertEqual(self.fails(HEAVY), [])
        out = self.fails(HEAVY, (r"M \| -24>-12", "M | -14>-2"))
        self.assertTrue(any("a fast camera move" in x for x in out), out)

    def test_the_enemy_answers_after_the_thing_and_long_enough(self):
        self.assertIn("two new things in two places. Fix: start it at -24", self.fails(LIGHT, (r"-118>-20 \| stand", "-118>-34 | stand"), (r"-20>0    \| notice", "-34>0 | brace"))[0])
        self.assertIn("start at -20", self.fails(LIGHT, (r"-118>-20 \| stand", "-118>-12 | stand"), (r"-20>0    \| notice", "-12>0 | notice"))[0])

    def test_the_move_is_not_over_right_after_the_hit(self):
        kind, rows = check_form.parse(check_form.forms(HEAVY)[0])
        self.assertEqual(reading.problems("heavy", rows, {0: 10}, 240), [])
        rows["A"][-1][0] = "62>70"
        self.assertIn("after the last hit; a heavy needs 1.40 s. Fix: let it end at 74.", reading.problems("heavy", rows, {0: 10}, 240)[0][1])

    def test_a_form_with_too_many_ideas_is_told_so(self):
        _, rows = check_form.parse(check_form.forms(HEAVY)[0])
        rows["P"][1][0] = "-120>-58"
        out = reading.problems("heavy", rows, {0: 10}, 240)
        self.assertEqual([x[0] for x in out], ["FAIL", "FAIL", "WARN"])
        self.assertIn("Join or drop one", out[-1][1])
        with open(os.path.join(ROOT, ".claude/skills/describe-move/SKILL.md"), encoding="utf-8") as f:
            self.assertIn("The idea is too big", f.read())

    def test_a_blink_is_no_new_face_and_a_second_jump_reads_faster(self):
        rows = dict(P=[["-90>-80", "bomb", "grow", "L_hand", "1", ""], ["-80>-60", "bomb", "rattle", "L_hand", "1", ""], ["-60>-50", "bomb", "grow", "beside_hero", "2", ""]],
                    F=[["-90>-40", "half_smile"], ["-70>-60", "blink"], ["-40>0", "surprised"]])
        self.assertEqual([(t["kind"], t["need"], t["place"]) for t in reading.prop_things(rows)], [("change", 30, "hero"), ("again", 20, "hero")])
        self.assertEqual([t["name"] for t in reading.face_things(rows)], ["face: surprised"])

    def test_a_camera_cut_is_one_instant(self):
        rows = dict(M=[["0>60", "wide", "cut", "", ""], ["-60>-50", "face", "push", "", ""]])
        self.assertEqual([(a, b) for a, b, _ in reading.fast_rows(rows)], [(0, 0), (-60, -50)])

    def test_the_blow_stays_fast(self):
        self.assertEqual(check_form.VERB["strike"], (3, 8))
        found, _, _ = reading.all_things(check_form.parse(check_form.forms(LIGHT)[0])[1], {})
        self.assertEqual({t["need"] for t in found if t["kind"] == "blow"}, {0})

    def test_a_cinematic_has_its_own_rules(self):
        self.assertFalse(any(x.startswith("What the viewer") for x in self.check(HEAVY, (r"KIND: heavy", "KIND: ultimate"))))

    def test_the_page_has_the_numbers_of_the_checker(self):
        with open(os.path.join(ROOT, ".claude/skills/animate-moves/references/timing.md"), encoding="utf-8") as f:
            text = f.read()
        rows = dict((a.strip(), b.strip()) for a, b in re.findall(r"^\|([^|]+)\|([^|]+)\|[^|]+\|$", text, re.M))
        need = reading.NEED
        for start, value in (("getting ready", need["windup"]), ("the same, straight", need["chain"]), ("the still pose", reading.R["still_before_blow"]), ("a gesture", need["gesture"]), ("a prop that appears", need["appear"]),
                             ("a prop that grows", need["change"]), ("a prop in flight", need["flight"]), ("the run in", need["run"]), ("the hero is gone", need["elsewhere"]), ("a new face", need["face"]),
                             ("the hit and", need["hit"]), ("the enemy looks", need["answer"])):
            self.assertEqual([v for k, v in rows.items() if k.startswith(start)], [str(value)], start)
        after = next(v for k, v in rows.items() if k.startswith("from the last hit"))
        for kind, value in reading.R["after_hit"].items():
            self.assertIn("%s %d" % (kind.replace("followup", "follow-up"), value), after)


class Quick(unittest.TestCase):
    """The owner's rule for new moves: a light hits several times, and a basic or light is over right after its last hit."""
    def said(self, path, *swaps):
        text = check_form.forms(path)[0]
        for a, b in swaps:
            self.assertRegex(text, a)
            text = re.sub(a, b, text)
        return check_form.check(text)

    def rule(self, hits, end, kind="light", hero="alice", M=(), X=()):
        rows = {"A": [["%d>%d" % (hits[-1], end), "settle"]], "M": [list(m) for m in M], "X": [list(x) for x in X]}
        return check_form.quick({"KIND": kind, "HERO": hero}, rows, list(hits), lambda r: tuple(map(int, r[0].split(">"))))

    def test_a_new_light_with_one_hit_is_refused_and_hears_how_to_get_more(self):
        ((level, text),) = self.rule([0], 30)
        self.assertEqual(level, "FAIL")
        for part in ("a light has 2 to 5 hits, this one has 1", "FIX: write one C row per hit, at 0, 14 and 28"):
            self.assertIn(part, text)
        self.assertEqual(self.rule([0, 14, 28], 60), [])
        self.assertEqual(self.rule([0, 14, 28, 42, 56, 70], 100)[0][0], "FAIL")

    def test_a_reason_in_an_x_row_lets_it_through(self):
        self.assertEqual(self.rule([0], 30, X=[["hits", "the owner wants one cut"]]), [])
        self.assertEqual([x for x in self.said(NERVOUS) if "a light has" in x], [])
        self.assertTrue(any("a light has 2 to 5 hits" in x for x in self.said(NERVOUS, (r"X \| hits[^\n]*\n", ""))))
        for row in ("X | hits | because", "X | shots | the owner wants it so"):
            self.assertTrue(any(x.startswith("FAIL X ") for x in self.said(NERVOUS, (r"X \| hits[^\n]*", row))), row)

    def test_the_hits_keep_one_even_beat(self):
        self.assertIn("FIX: put them at 0, 14, 28", self.rule([0, 14, 30], 60)[0][1])
        self.assertIn("FIX: put them at 0, 14, 28", self.rule([0, 13, 26], 60)[0][1])
        self.assertIn("FIX: put them at 0, 10", self.rule([0, 6], 30)[0][1])
        self.assertIn("FIX: move every row +14", self.rule([-14, 0], 30)[0][1])

    def test_a_basic_and_a_light_end_quickly_without_a_look_at_the_face(self):
        for kind, hits in (("basic", [0]), ("light", [0, 14, 28])):
            last = hits[-1]
            self.assertEqual(self.rule(hits, last + 36, kind), [])
            self.assertIn("FIX: let every lane end at %d or earlier" % (last + 36), self.rule(hits, last + 40, kind)[0][1])
            self.assertIn("ends without a look at the face", self.rule(hits, last + 30, kind, M=[["%d>%d" % (last + 6, last + 30), "face"]])[0][1])
            self.assertEqual(self.rule(hits, last + 30, kind, M=[["-60>-20", "face"]]), [])

    def test_a_heavy_with_more_hits_is_only_a_hint(self):
        self.assertEqual([x[0] for x in self.rule([0, 14], 120, "heavy", M=[["40>100", "face"]])], ["WARN"])
        self.assertEqual(self.rule([0], 120, "heavy", M=[["40>100", "face"]]), [])

    def test_nothing_changes_for_finished_heroes(self):
        """Single old forms are let through by name; the next form of the same hero is checked."""
        for path in glob.glob(os.path.join(ROOT, "pipeline/*/forms/*.form.md")):
            head, rows = check_form.parse(check_form.forms(path)[0])
            if head["MOVE"] in check_form.QUICK["finished"]:
                self.assertEqual([x for x in check_form.check(check_form.forms(path)[0], path=path) if x.startswith("FAIL")], [], path)
                new = check_form.forms(path)[0].replace(head["MOVE"], "Gintoki_Light_Next")
                self.assertTrue(any("FIX: put them at" in x for x in check_form.check(new, path=path)))
                break
        else:
            self.fail("no form of the list was found")
        self.assertEqual(self.rule([0], 30, hero="gintoki")[0][0], "FAIL")

    def test_a_heros_form_plans_the_battles_own_distance(self):
        path = os.path.join(ROOT, "pipeline/gintoki/forms/Gintoki_Heavy_KickAndSend.form.md")
        text = check_form.forms(path)[0]
        said = lambda t, p: [x for x in check_form.check(t, path=p) if "in the battle it is" in x]
        self.assertEqual(said(text, path), [])
        near = re.sub(r"(?m)^(G \|[^|]*\|[^|]*\|)([^|]*)\|", lambda m: "%s %.2f |" % (m[1], float(m[2]) - 5.2), text)
        self.assertNotEqual(near, text)
        (line,) = said(near, path)
        self.assertRegex(line, r"^FAIL G .*stands 6\.3 m away, in the battle it is 11\.5 m\. Fix: add 5\.2 to the enemy's place in every G row")
        self.assertEqual(said(near, os.path.join(ROOT, "docs/animation/examples/x.form.md")), [])    # an example may say what it likes
        alice = os.path.join(ROOT, "pipeline/alice/forms/Alice_Basic_TinySpark.form.md")
        self.assertEqual(said(check_form.forms(alice)[0], alice), [])                                 # a thrown thing finds the enemy itself

    def test_the_stamps_of_a_string_read_faster_than_a_first_hit(self):
        found, _, _ = reading.all_things(check_form.parse(check_form.forms(LIGHT)[0])[1], {})
        self.assertEqual([t["need"] for t in found if t["kind"] == "stamp"], [reading.NEED["stamp"]] * 2)


class CalmBody(unittest.TestCase):
    """A relaxed hero uses one arm and rests the other; the form says so and the recipe does it."""
    def arms(self, path, *swaps):
        text = check_form.forms(path)[0]
        for a, b in swaps:
            self.assertIn(a, text)
            text = text.replace(a, b)
        return [x for x in check_form.check(text) if "Arms: " in x]

    def test_the_nervous_light_fails_and_hears_what_to_drop(self):
        out = "\n".join(self.arms(NERVOUS))
        for part in ("FAIL Arms: 5 separate arm actions; a relaxed hero makes at most 3", "gestures before the blow", "both hands are busy", "Fix: drop", "brings both hands together"):
            self.assertIn(part, out)

    def test_the_new_light_is_one_hand_and_a_hand_on_the_hip(self):
        self.assertEqual(self.arms(LIGHT), ["Arms: 1 action (relaxed hero, at most 3), right hand rests on the hip 100%"])

    def test_temper_comes_from_the_hero_then_from_feel(self):
        self.assertEqual(calm.temper({"HERO": "alice (no weapon)", "FEEL": "wild", "KIND": "light"})[0], "relaxed")
        self.assertEqual(calm.temper({"HERO": "saber", "FEEL": "wild, sharp", "KIND": "light"})[0], "fierce")
        self.assertEqual(calm.temper({"HERO": "saber", "FEEL": "-", "KIND": "light"})[0], "cool")
        self.assertEqual(calm.temper({"HERO": "alice", "FEEL": "-", "KIND": "heavy"})[1]["actions"], calm.C["tempers"]["relaxed"]["actions"] + 1)

    def test_small_waves_and_a_busy_second_hand_fail(self):
        self.assertIn("repeats a small hand movement", self.arms(BASIC, ("hand sinks to her side", "hand flutters down in two small waves"))[0])
        out = self.arms(LIGHT, ("A | -46>28   | hold ", "A | -46>0 | gesture | both_hands | none | upright | none | planted | drift | claps once | recipe\nA | 0>28 | hold "))
        self.assertTrue(any("both hands are busy" in x for x in out), out)

    def test_the_resting_hand_does_not_leave_the_hip(self):
        head, rows = form(LIGHT)
        body = gf.load("alice")
        segs = pm.segments(rows, "alice", {}, head["WEAPON"], head["MOVE"], fc.load_index("alice"))[0]
        pm.join(segs)
        (r,) = [pm.hand_recipe(s["clip"], s["group"], rows, head["SENTENCE"], s["length"], True, head, body) for s in segs if s["kind"] == "recipe"]
        m = gf.motion(body, r)
        right, left = [calm.path(calm.from_shoulder(m["bones"], m["hip"], s)) for s in ("Right", "Left")]
        self.assertEqual((right["strokes"], left["turns"]), (0, 0))
        self.assertLess(right["path"], 0.15)
        self.assertLess(left["path"], 1.0)
        self.assertEqual(r["touch"]["R"], [[0, r["length"]]])

    def test_a_waving_hand_is_counted(self):
        wave = [[0.3 * math.sin(i / 60 * math.tau), 0, 0] for i in range(121)]
        got = calm.path(wave)
        self.assertGreaterEqual(got["turns"], 3)
        self.assertGreater(got["path"], 1.5)
        self.assertEqual(calm.path([[0, 0, 0]] * 60)["still"], 1.0)

    def test_the_page_has_the_numbers_of_the_rule(self):
        with open(os.path.join(ROOT, ".claude/skills/animate-moves/references/timing.md"), encoding="utf-8") as f:
            rows = {x[0].strip(): [y.strip() for y in x[1:]] for x in (line.strip("|\n").split("|") for line in f if line.startswith("|"))}
        for name, t in calm.C["tempers"].items():
            self.assertEqual(rows[name][:3], [str(t["actions"]), "%d%%" % round(100 * t["rest"]), "%g" % t["path"]], name)


class FaceFreeAndFollow(unittest.TestCase):
    """A thing held in front of a face that is shown, and a camera that cannot keep up with a flight."""
    SPAN = staticmethod(lambda r: tuple(map(int, r[0].split(">"))))

    def rows(self, gather, camera=("target", "follow"), seen="-22>-4"):
        arm = lambda f, verb, lead, pose: [f, verb, lead, "up", "upright", "none", "planted", "drift", pose, "recipe"]
        return {"A": [arm("-87>-57", "gather", "R_hand", gather), arm("-57>-27", "wait", "R_finger", "she smirks")],
                "P": [["-57>-27", "spark", "held", "R_hand", "0.1 m", "turns"], ["-24>0", "spark", "fly", "low_arc", "0.15 m", "spins"]],
                "M": [["-93>-30", "face", "cut", "still", "her face"], [seen, *camera, "smooth", "the spark"]],
                "G": [["0", "0", "6.3", "1.8"]]}

    def test_a_thing_held_in_front_of_the_face_fails_with_a_fix(self):
        found = check_form.face_free(self.rows("hand floats up in front of the collarbone"), self.SPAN)
        self.assertEqual([x[0] for x in found], ["FAIL"])
        self.assertIn("FIX:", found[0][1])

    def test_a_hand_beside_the_shoulder_is_free(self):
        self.assertEqual(check_form.face_free(self.rows("hand floats up beside her shoulder"), self.SPAN), [])

    def test_a_follow_row_too_short_for_the_flight_fails(self):
        found = check_form.follow_reach(self.rows("x"), self.SPAN)
        self.assertEqual([x[0] for x in found], ["FAIL"])
        self.assertIn("needs 24", found[0][1])

    def test_a_long_enough_follow_or_a_cut_passes(self):
        self.assertEqual(check_form.follow_reach(self.rows("x", seen="-24>0"), self.SPAN), [])
        self.assertEqual(check_form.follow_reach(self.rows("x", camera=("target", "cut")), self.SPAN), [])

    def test_a_moving_camera_across_a_far_vanish_is_warned_about(self):
        rows = {"A": [["-152>-148", "vanish", *[""] * 8]], "G": [["-152", "0.0", "11.5"], ["-148", "9.1", "11.5"]]}
        said = lambda *m: check_form.follow_vanish(dict(rows, M=[list(m)]), self.SPAN)
        (level, text), = said("-158>18", "target", "follow", "smooth", "both")
        self.assertEqual(level, "WARN")
        self.assertIn('FIX: start the row when he is back, with a cut: "M | -148>18 | target | cut', text)
        self.assertEqual(said("-148>18", "target", "follow", "smooth", "both") + said("-158>18", "target", "cut", "still", "both"), [])
        rows["G"][1][1] = "2.0"    # a short way: the camera keeps up
        self.assertEqual(said("-158>18", "target", "follow", "smooth", "both"), [])

    def test_an_H_row_on_a_clip_is_warned_about(self):
        _, rows = form(CALM)
        on_clip, on_recipe = (dict(rows, H=[[f, "R_hand", "fist"]]) for f in ("-23>1", "-60>-45"))
        self.assertIn("no effect where a clip plays", " ".join(fc.hand_rows(on_clip, "alice")))
        self.assertEqual(fc.hand_rows(on_recipe, "alice"), [])


if __name__ == "__main__":
    unittest.main()
