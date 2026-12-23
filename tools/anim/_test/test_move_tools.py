"""Rules of form, find, plan and try that need no Godot. Run: python3 tools/anim/_test/test_move_tools.py"""
import contextlib
import io
import math
import os
import sys
import unittest
from unittest import mock

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import check_form  # noqa: E402
import find_clip as fc  # noqa: E402
import lint_recipe  # noqa: E402
import move  # noqa: E402
import move_checks as mc  # noqa: E402
import move_look as ml  # noqa: E402
import plan_move as pm  # noqa: E402

ROOT = fc.ROOT
BASIC = os.path.join(ROOT, "pipeline/alice/forms/Alice_Basic_TinySpark.form.md")
HEAVY = os.path.join(ROOT, "pipeline/alice/forms/Alice_Heavy_TooMuchPowder.form.md")
CUT = os.path.join(ROOT, "docs/animation/examples/Unsheathe_Vanish_Cut.form.md")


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
        put(m, "RightHand", (0, 1.15, 0))
        self.assertEqual(ml.in_body(m, 5), "Right")

    def test_every_question_gets_a_line_and_a_no_says_what_to_change(self):
        m = stand()
        put(m, "RightHand", (0, 1.55, 0.3))
        move = {"parts": [{"clip": "custom/H"}]}
        keys = {"R_UpperArm": [[0, [-30, 0, 0]], [0.5, [-40, 0, 0]], [1.0, [-40, 0, 0]]]}
        w = where(False, "custom/H", 60, [{"verb": "strike", "a": 0.4, "b": 0.5, "feet": "planted"}])
        files = ml.Files(move, "H.move.json", {"custom/H": ("H_hand.json", {"keys": keys})}, w)
        out, problems = ml.answers(m, "basic", files, None)
        self.assertEqual([x.split()[1] for x in out], ["1", "2", "3", "4", "5", "6"])
        face = [text for level, text in problems if "face" in text]
        self.assertIn("add 20 on x of R_UpperArm", face[0])
        self.assertEqual({level for level, text in problems if "face" in text}, {"WARN"})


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
        got, words = self.args("Alice_Heavy_TooMuchPowder")
        self.assertEqual((got["cam-move"], got["cam-times"]), ("heavy_low_blast", "release 26,hit 33,home 58"))
        self.assertIn("wire will choose", words)
        self.assertEqual(got["cam-height"], "1.956")

    def test_a_wired_move_gets_the_camera_of_its_timeline(self):
        got, words = self.args("Alice_Basic_TinySpark")
        self.assertEqual((got["cam-move"], got["cam-start"]), ("cast_front_follow", "0.000"))
        self.assertIn("as wired", words)

    def test_a_move_without_a_form_keeps_the_old_view(self):
        self.assertEqual(move.battle_camera("alice", "No_Such_Form", None), ([], None))


class Bring(unittest.TestCase):
    """move.sh <id> bring <hero>/<Clip>: what it refuses, before any Godot run."""

    def setUp(self):
        known = {e["id"] for e in fc.load_index()}
        self.mine = fc.own_clips("alice")[1]
        self.new = next(c for c in sorted(known) if c.split("/")[0] != "alice" and fc.has_library(c) and fc.brought_name(c) not in self.mine)
        self.far = next(c for c in sorted(known) if not fc.has_library(c))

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
        self.assertRegex(out.getvalue(), r"\AFAILED .+\n\Z")

    def test_a_failed_import_says_failed_and_never_brought(self):
        def run(cmd, **_):
            for x in cmd:
                if x.startswith("--out=res://"):
                    open(os.path.join(ROOT, x[len("--out=res://"):]), "w").close()
            return mock.Mock(returncode=1 if "import_clip.sh" in cmd[0] else 0, stdout="no bones\n", stderr="")
        out = io.StringIO()
        with mock.patch.object(move.subprocess, "run", side_effect=run), mock.patch.object(move, "check_memory"), contextlib.redirect_stdout(out):
            self.assertEqual(move.main(["alice", "bring", self.new]), 2)
        os.remove(os.path.join(ROOT, "pipeline/alice/work/shared", self.new.replace("/", "__") + ".glb"))
        self.assertRegex(out.getvalue(), r"\AFAILED .*no bones\n\Z")

    def test_find_prints_the_one_command(self):
        self.assertIn("tools/anim/move.sh alice bring " + self.new, fc.bring("alice", self.new)[0])
        self.assertIn("NOT IN THE PROJECT", fc.bring("alice", self.far)[0])


if __name__ == "__main__":
    unittest.main()
