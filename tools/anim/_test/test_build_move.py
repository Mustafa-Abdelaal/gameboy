"""Rules of `move.sh <id> build` that need no Godot. Run: python3 tools/anim/_test/test_build_move.py"""
import contextlib
import io
import os
import re
import sys
import tempfile
import unittest
from unittest import mock

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import build_move as bm  # noqa: E402
import find_clip as fc  # noqa: E402
import move  # noqa: E402

BASIC = os.path.join(bm.ROOT, "pipeline/alice/forms/Alice_Basic_TinySpark.form.md")
SKIN = """[gd_resource type="Resource" format=3]

[resource]
anim_attack = &"custom/Old"
anim_hit = &"imported/Hit"
move_anims = {
&"hero_basic": [&"custom/Old"],
&"hero_buff": [&"custom/OldBuff"],
&"hero_light": [&"custom/OldLight"]
}
move_hit_sounds = {
&"hero_basic": &"boom"
}
"""


class Skin(unittest.TestCase):
    def test_basic_changes_its_two_lines_only(self):
        new = bm.skin_with(SKIN, "hero", "basic", "custom/New")
        self.assertEqual(new, SKIN.replace('&"custom/Old"', '&"custom/New"'))

    def test_light_leaves_the_attack_clip_alone(self):
        new = bm.skin_with(SKIN, "hero", "light", "custom/New")
        self.assertEqual(new, SKIN.replace("custom/OldLight", "custom/New"))

    def test_a_missing_line_is_added(self):
        new = bm.skin_with(SKIN, "hero", "heavy", "custom/New")
        self.assertEqual(bm.other_lines(SKIN, new), ['&"hero_heavy": [&"custom/New"]'])
        self.assertIn('&"hero_light": [&"custom/OldLight"],\n&"hero_heavy": [&"custom/New"]\n}', new)

    def test_no_table_and_no_attack_line(self):
        bare = "[resource]\nanim_hit = &\"imported/Hit\"\n"
        new = bm.skin_with(bare, "hero", "basic", "custom/New")
        self.assertIn('anim_attack = &"custom/New"\nmove_anims = {\n&"hero_basic": [&"custom/New"]\n}\n', new)

    def test_twice_is_the_same_as_once(self):
        once = bm.skin_with(SKIN, "hero", "basic", "custom/New")
        self.assertEqual(once, bm.skin_with(once, "hero", "basic", "custom/New"))

    def test_todays_skins_stay_as_they_are(self):
        for cid, moment in (("alice", "basic"), ("alice", "light"), ("alice", "heavy")):
            text = bm.wm.read("content/skins/%s_default.tres" % cid)
            clip = re.search(r'&"([^"]+)"', bm.wm.dict_get(text, "move_anims", "%s_%s" % (cid, moment)))[1]
            self.assertEqual(bm.skin_with(text, cid, moment, clip), text)


class HitSums(unittest.TestCase):
    PARTS = [{"clip": "imported/Wind", "from": 0.1, "to": 0.6, "speed": 2.0}, {"clip": "imported/Hit"}]
    SPANS = [(0.0, 0.25, 0.35, True, "imported/Wind"), (0.35, 1.0, 1.0, True, "imported/Hit")]
    BEATS = [{"verb": "gather", "a": -30, "b": -12}, {"verb": "strike", "a": -12, "b": 0}]

    def sums(self, planned, stops, **more):
        a = {"parts": self.PARTS, "spans": self.SPANS, "all_beats": self.BEATS, "contact": 0, **more}
        return bm.hit_sums(planned, stops, **a)

    def test_near_is_good(self):
        self.assertEqual(self.sums(0.5, [0.1, 0.53, 0.9]), ("planned 0.50 s, measured 0.53 s: good", None))

    def test_late_cuts_the_gather_part_by_the_clips_own_seconds(self):
        words, change = self.sums(0.5, [0.6])
        self.assertIn("0.10 s too late", words)
        self.assertEqual(change, (0, 0.6, 0.4))    # 0.1 s of the move is 0.2 s of a clip at speed 2

    def test_early_makes_it_longer(self):
        words, change = self.sums(0.5, [0.45])
        self.assertIn("0.05 s too early", words)
        self.assertEqual(change, (0, 0.6, 0.7))

    def test_nothing_to_change_is_only_reported(self):
        self.assertIsNone(self.sums(0.5, [])[1])
        self.assertIn("no gather row", self.sums(0.5, [0.7], all_beats=self.BEATS[1:])[0])
        self.assertIsNone(self.sums(0.5, [0.7], parts=[{"clip": "a"}, {"clip": "b"}])[1])
        self.assertIsNone(self.sums(0.5, [0.8])[1])    # the part would end before it starts

    def test_reads_the_tool(self):
        self.assertEqual(bm.stops_of("x\n  hit at 0.433 s  score 1.20\n  hit at 1.100 s  score 0.2\n"), [0.433, 1.1])

    def test_a_vanish_before_the_hit(self):
        rows = {"C": [["0", "", "", "hit"]]}
        beats = [{"verb": "strike", "a": -20, "b": -10}, {"verb": "vanish", "a": -10, "b": -4}, {"verb": "settle", "a": -4, "b": 20}]
        with mock.patch.object(fc, "beats", return_value=beats):
            self.assertTrue(bm.opens_itself(rows))
        with mock.patch.object(fc, "beats", return_value=beats[:1] + beats[2:]):
            self.assertFalse(bm.opens_itself(rows))


class StopLines(unittest.TestCase):
    def test_one_line_with_one_next(self):
        for said in ("STOP  it broke. Next: mend it.", "it broke. Fix: mend it.", "it\nbroke"):
            line = bm.halt("try", said).line
            self.assertRegex(line, r"^STOP try: it broke\. Next: [^\n]+\.$")
            self.assertEqual(line.count("Next:"), 1)
        self.assertIn("mend it, then run the same command again", bm.halt("try", "it broke. Fix: mend it.").line)

    def run_main(self, *argv):
        out = io.StringIO()
        with contextlib.redirect_stdout(out), contextlib.redirect_stderr(out):
            code = bm.main(list(argv))
        return code, out.getvalue().splitlines()

    def test_a_wrong_command(self):
        for argv in (("alice", "build", "Nope"), ("alice", "build", BASIC, "--pick", "two"), ("Alice", "build", BASIC)):
            code, lines = self.run_main(*argv)
            self.assertEqual((code, len(lines)), (2, 1))
            self.assertRegex(lines[0], r"^STOP build: .* Next: ")

    def test_any_stop_inside_ends_as_the_last_line(self):
        for e, code, first in ((move.Stop("no file. Fix: make it."), 2, "STOP build: no file. Next: make it"), (move.WaitMemory("3000 MB free"), 3, "WAIT"),
                               (bm.halt("plan", "a. Next: b"), 1, "STOP plan: a. Next: b.")):
            with mock.patch.object(bm.Build, "run", side_effect=e):
                got, lines = self.run_main("alice", "build", BASIC)
            self.assertEqual(got, code)
            self.assertTrue(lines[-1].startswith(first), lines[-1])

    def build(self):
        with mock.patch.object(bm, "State", return_value=mock.Mock(data={"done": {}, "said": {}, "rounds": 0, "picks": {}, "failed": []})):
            b = bm.Build("alice", BASIC)
        b.log = lambda *a: None
        return b

    def test_memory_is_waited_for_and_then_said(self):
        b, clock = self.build(), [0.0]
        b.began = 0.0
        with mock.patch.object(bm.time, "time", lambda: clock[0]), mock.patch.object(bm.time, "sleep", lambda s: clock.__setitem__(0, clock[0] + s)), \
                mock.patch.object(move, "check_memory", side_effect=move.WaitMemory("little memory")) as looked, contextlib.redirect_stdout(io.StringIO()):
            with self.assertRaises(bm.Halt) as stop:
                b.heavy("keep", lambda: 0)
        self.assertEqual(stop.exception.code, 3)
        self.assertTrue(stop.exception.line.startswith("WAIT"))
        self.assertGreater(looked.call_count, 10)
        self.assertLessEqual(clock[0], bm.PATIENCE_S + bm.LOOK_S)

    def test_no_step_starts_too_late(self):
        b = self.build()
        b.began -= bm.LIMIT_S - 60
        with self.assertRaises(bm.Halt) as stop:
            b.heavy("watch", self.fail)
        self.assertEqual(stop.exception.code, 3)
        self.assertRegex(stop.exception.line, r"^WAIT time: .* Next: run the same command again\.$")


class Validate(unittest.TestCase):
    def test_another_heros_problem_does_not_stop_this_move(self):
        heroes = ["alice", "gintoki", "march"]
        self.assertTrue(bm.not_mine("PROBLEM: MoveTimeline 'gintoki_ultimate' (res://x/gintoki_ultimate.tres): cue", "alice", heroes))
        self.assertFalse(bm.not_mine("PROBLEM: MoveTimeline 'alice_basic': cue", "alice", heroes))
        self.assertFalse(bm.not_mine("PROBLEM: alice_default uses gintoki_basic", "alice", heroes))
        self.assertFalse(bm.not_mine("SCRIPT ERROR: Parse Error in marching.gd", "alice", heroes))    # names nobody: stop


class Rounds(unittest.TestCase):
    def test_three_changes_and_no_more(self):
        with tempfile.TemporaryDirectory() as folder:
            s = bm.State(folder)
            self.assertFalse(s.count("a"))    # nothing was tried yet
            s.data["seen"] = "a"
            self.assertFalse(s.count("a"))    # run again without a change
            for n, change in enumerate("bcd", 1):
                self.assertTrue(s.count(change))
                self.assertFalse(s.count(change))
                s.save()
                s = bm.State(folder)    # the count is kept between runs
                self.assertEqual(s.data["rounds"], n)
            with self.assertRaises(bm.Halt) as stop:
                s.count("e")
            self.assertRegex(stop.exception.line, r"^STOP rounds: all 3 .* Next: stop and report")
            self.assertEqual(s.data["rounds"], 3)

    def test_a_copy_of_the_project_does_the_steps_again(self):
        with tempfile.TemporaryDirectory() as folder:
            s = bm.State(folder)
            s.data.update(done={"try": "x"}, rounds=2, root="/elsewhere")
            s.save()
            s = bm.State(folder)
            self.assertEqual((s.data["done"], s.data["rounds"]), ({}, 2))

    def test_the_stop_says_which_round(self):
        b = StopLines.build(self)
        self.assertIn("It is fix round 1 of 3", b.fix_stop("try", "FIX  lower the hand").line)
        b.data["rounds"] = 3
        self.assertIn("all 3 fix rounds are used; no version passed", b.fix_stop("try", "FIX  lower the hand").line)
        b.data["done"]["keep"] = "x"
        self.assertIn("the last version that was kept stays", b.fix_stop("watch", "FIX  x").line)


class Clips(unittest.TestCase):
    def group(self, *found, use="clip", pose="run"):
        return {"use": use, "beats": [{"label": "A1", "pose": pose}],
                "found": [{"id": i, "clip": None if s else "imported/" + i, "source": s, "there": t} for i, s, t in found]}

    def test_the_first_that_fits(self):
        g = self.group(("x", None, False), ("y", None, True), ("z", None, True))
        self.assertEqual(bm.choose([g], "alice", {}, []), ({}, [], ["beat 1 A1: imported/y"]))

    def test_a_clip_that_cannot_be_fetched_is_passed_over(self):
        g = self.group(("x", "src/x", True), ("y", None, True))
        self.assertEqual(bm.choose([g], "alice", {}, [])[1], ["src/x"])
        self.assertEqual(bm.choose([g], "alice", {}, ["x"])[0], {1: 2})
        with self.assertRaises(bm.Halt) as stop:
            bm.choose([self.group(("x", "src/x", True))], "alice", {}, ["x"])
        self.assertIn("needs import: x", stop.exception.line)

    def test_a_pick_wins_and_a_bad_clip_loses(self):
        g = self.group(("HSR_Resheath", None, True), ("y", None, True))
        self.assertEqual(bm.choose([g], "gintoki", {}, [])[0], {1: 2})
        self.assertEqual(bm.choose([g], "gintoki", {"A1": "HSR_Resheath"}, [])[0], {})
        self.assertEqual(bm.choose([g], "alice", {"A1": "recipe"}, [])[0], {1: "recipe"})


class Weapon(unittest.TestCase):
    def args(self, text, kind="heavy"):
        with mock.patch.object(move.wire_move, "exists", return_value=True), mock.patch.object(move.wire_move, "read", return_value=text), \
                mock.patch.object(move, "form_kind", return_value=kind):
            return move.skin_weapon("hero", "X")

    def test_only_where_the_battle_shows_it(self):
        has = 'weapon_scene = ExtResource("w")\n'
        self.assertEqual(self.args("[resource]\n"), [])
        self.assertEqual(self.args(has), ["--skin=res://content/skins/hero_default.tres"])
        self.assertEqual(self.args(has + "weapon_shown_in = Array[int]([3])\n"), [])
        self.assertEqual(len(self.args(has + "weapon_shown_in = Array[int]([2, 3])\n")), 1)


if __name__ == "__main__":
    unittest.main()
