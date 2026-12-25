#!/usr/bin/env python3
"""Tests for the late steps of the one-command Star Rail import (weapon, toon, marks, data, body, check) and for compare_hero.py.
Run:  python3 tools/pipeline/test_hsr_late.py     (plain unittest, no Godot, no Blender)"""
import math
import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
import compare_hero as ch  # noqa: E402
import hsr_late as hl  # noqa: E402
import skin_text as st  # noqa: E402
import toon_setup as ts  # noqa: E402
import tres_data  # noqa: E402
import weapon_setup as wsu  # noqa: E402

LIM = tres_data.load_limits()


class FaceMap(unittest.TestCase):
    def test_tall_hero_gets_adult_male_map(self):
        self.assertEqual(hl.pick_face_map(1.80, "default", LIM), ("default", None))
        self.assertEqual(hl.pick_face_map(1.75, "default", LIM), ("default", None))

    def test_short_hero_without_choice_is_a_question(self):
        self.assertEqual(hl.pick_face_map(1.60, "default", LIM), ("ask", None))

    def test_named_choice_and_file(self):
        self.assertEqual(hl.pick_face_map(1.60, "girl", LIM)[0], "file")
        self.assertTrue(hl.pick_face_map(1.60, "girl", LIM)[1].endswith("Girl_FaceMap_00.png"))
        self.assertEqual(hl.pick_face_map(1.60, "x/my_map.png", LIM), ("file", "x/my_map.png"))
        self.assertEqual(hl.pick_face_map(1.60, "adult_male", LIM), ("default", None))


class MoveShapes(unittest.TestCase):
    def test_templates_have_shapes(self):
        t = hl.template_shapes()
        self.assertEqual(t["light_flurry"]["hits"], 3)
        self.assertEqual(t["ult_sweep"]["target"], 1)
        self.assertEqual(t["support_attack_aura"]["kind"], 3)

    def test_pick_template_by_hits_and_target(self):
        t = hl.template_shapes()
        self.assertEqual(hl.pick_template("light", {"kind": 0, "hits": 2, "target": 0}, t), "light_double")
        self.assertEqual(hl.pick_template("light", {"kind": 0, "hits": 3, "target": 0}, t), "light_flurry")
        self.assertEqual(hl.pick_template("heavy", {"kind": 0, "hits": 3, "target": 0}, t), "heavy_triple")
        self.assertEqual(hl.pick_template("ultimate", {"kind": 0, "hits": 2, "target": 1}, t), "ult_sweep")
        self.assertEqual(hl.pick_template("support", {"kind": 3, "hits": 1, "target": 0}, t), "support_attack_aura")

    def test_archer_moves_parse(self):
        text = open("content/moves/archer_heavy.tres").read()
        self.assertEqual(hl.parse_move_shape(text)["hits"], 3)

    def test_patch_hits_drops_wrong_weights(self):
        text = "hits = 3\nhit_weights = Array[float]([1.0, 1.0, 1.0])\nx = 1\n"
        out = hl.patch_hits(text, 2)
        self.assertIn("hits = 2", out)
        self.assertNotIn("hit_weights", out)
        self.assertEqual(hl.patch_hits(text, 3), text)
        self.assertEqual(hl.patch_hits(text, 0), text)
        keep = "hits = 2\nhit_weights = Array[float]([1.0, 2.0])\n"
        self.assertEqual(hl.patch_hits(keep, 2), keep)


class Marks(unittest.TestCase):
    def test_parse_and_split(self):
        out = "x\nhit at 0.783 s  score 0.91\nhit at 0.200 s  score 0.31\n"
        hits = hl.parse_hits(out)
        self.assertEqual(hits, [(0.783, 0.91), (0.2, 0.31)])
        marks, weak = hl.split_guesses(hits, LIM["marks_guess_score"])
        self.assertEqual(marks, [0.2, 0.783])
        self.assertEqual(weak, [(0.2, 0.31)])

    def test_ultimate_window(self):
        self.assertTrue(hl.ultimate_window([1.417, 1.833], LIM))
        self.assertFalse(hl.ultimate_window([0.5], LIM))
        self.assertFalse(hl.ultimate_window([2.4], LIM))
        self.assertFalse(hl.ultimate_window([], LIM))


class SkinReading(unittest.TestCase):
    TEXT = ('anim_idle = &"imported/Ani_StandBy"\nmove_anims = {\n&"archer_basic": [&"imported/Ani_Skill01"],\n'
            '&"archer_heavy": [&"imported/Ani_Skill02", &"imported/Ani_Skill03"]\n}\n')

    def test_skin_clips(self):
        c = hl.skin_clips(self.TEXT)
        self.assertEqual(c["anim_idle"], "Ani_StandBy")
        self.assertEqual(c["archer_basic"], "Ani_Skill01")

    def test_move_clips(self):
        self.assertEqual(hl.skin_move_clips(self.TEXT, "archer"), {"basic": "Ani_Skill01", "heavy": "Ani_Skill02"})

    def test_parse_ready_and_board(self):
        rows = hl.parse_ready("PASS  model scene  ok\nFAIL  QA imported/Ani_Skill01  stylised\nnoise\n")
        self.assertEqual(rows[1][:2], ("FAIL", "QA imported/Ani_Skill01"))
        self.assertEqual(ch.fail_set(rows), {"QA imported/Ani_Skill01"})
        self.assertEqual(hl.board_row("archer_default O O  TC\nother_default X\n", "archer_default"), "O O TC")
        self.assertIsNone(hl.board_row("other_default X\n", "archer_default"))


class VerifyOpenItems(unittest.TestCase):
    def test_only_the_new_heros_gaps_are_open_items(self):
        mine, other = hl.open_items(["character hero1 must own exactly one signature weapon, has 0", "x: content/characters/hero1.tres has no run row",
                                     "character other must own exactly one signature weapon, has 0", "a real problem"], "hero1")
        self.assertEqual(len(mine), 2)
        self.assertEqual(len(other), 2)


class SkinText(unittest.TestCase):
    def test_set_get_add(self):
        t = '[ext_resource type="Script" path="res://a.gd" id="1"]\n\n[resource]\nx = 1\n'
        t = st.add_ext(t, "Resource", "res://t.tres", "toon")
        self.assertEqual(st.add_ext(t, "Resource", "res://t.tres", "toon"), t)
        t = st.set_field(t, "toon_preset", 'ExtResource("toon")')
        self.assertEqual(st.get_field(t, "toon_preset"), 'ExtResource("toon")')
        t = st.set_field(t, "toon_preset", "null")
        self.assertEqual(st.get_field(t, "toon_preset"), "null")
        self.assertIsNone(st.get_field(t, "nothing"))


class WeaponMath(unittest.TestCase):
    def test_rotation_between_turns_a_onto_b(self):
        r = wsu.rotation_between([0, 1, 0], [1, 0, 0])
        v = wsu.mat_vec(r, [0, 1, 0])
        for got, want in zip(v, [1, 0, 0]):
            self.assertAlmostEqual(got, want, places=6)
        r = wsu.rotation_between([0, 1, 0], [0, -1, 0])
        self.assertAlmostEqual(wsu.mat_vec(r, [0, 1, 0])[1], -1.0, places=6)

    def test_euler_round_trip(self):
        for deg in ([0, 40, -90], [10, -20, 30], [2.36, 2.47, 92.44]):
            back = wsu.euler_yxz_degrees(wsu.basis_from_euler_yxz(deg))
            for a, b in zip(deg, back):
                self.assertAlmostEqual(a, b, places=4)

    def test_shaft_origin_at_hilt_end(self):
        s = wsu.shaft_of([-0.1, 0.0, -0.1], [0.1, 1.9, 0.1], 0.12, 0.1)
        self.assertEqual(s["dir"], [0.0, 1.0, 0.0])
        self.assertAlmostEqual(s["grip"][1], 0.12)

    def test_shaft_origin_in_the_middle_is_the_grip(self):
        s = wsu.shaft_of([-0.1, -0.5, -0.1], [0.1, 1.4, 0.1], 0.12, 0.1)
        self.assertEqual(s["grip"], [0.0, 0.0, 0.0])

    def test_placement_puts_the_grip_on_the_fist(self):
        shaft = wsu.shaft_of([-0.1, 0.0, -0.1], [0.1, 1.0, 0.1], 0.12, 0.1)
        p = wsu.placement([0.0, 0.05, 0.0], [0.0, 0.0, 1.0], shaft)
        gp = wsu.mat_vec(p["matrix"], shaft["grip"])
        for i in range(3):
            self.assertAlmostEqual(p["offset"][i] + gp[i], [0.0, 0.05, 0.0][i], places=6)
        tip = wsu.mat_vec(p["matrix"], shaft["dir"])
        self.assertAlmostEqual(tip[2], 1.0, places=6)

    def test_the_tip_comes_out_at_the_thumb_side(self):
        shaft = wsu.shaft_of([-0.1, 0.0, -0.1], [0.1, 1.0, 0.1], 0.12, 0.1)
        across = wsu.vnorm([0.2, -0.3, -1.0])
        tip = wsu.mat_vec(wsu.placement([0.0, 0.05, 0.0], across, shaft)["matrix"], shaft["dir"])
        for i in range(3):
            self.assertAlmostEqual(tip[i], across[i], places=6)


class ToonExtras(unittest.TestCase):
    def test_extra_part_found(self):
        names = ["Phainon_00_Body_Color.png", "Phainon_00_Cloak_Color.png", "Phainon_00_Cloak_LightMap.png",
                 "Phainon_00_Face_Color.png", "Phainon_LookAtPhone_00_Tex_Phone_Color.png"]
        self.assertEqual(ts.extra_parts(names, {}), ["Cloak"])

    def test_known_parts_ignored(self):
        names = ["A_00_Weapon_Color.png", "A_00_Weapon_LightMap.png", "A_00_Idleshow_Color.png", "A_00_Idleshow_LightMap.png"]
        self.assertEqual(ts.extra_parts(names, {}), [])

    def test_colour_without_lightmap_ignored(self):
        self.assertEqual(ts.extra_parts(["A_00_Cloak_Color.png"], {}), [])


class CompareHero(unittest.TestCase):
    def test_normalise_swaps_both_ids_longest_first(self):
        t = 'path = "res://assets/characters/archer_p15/archer_p15_model.tscn"\nname = "archer"\n[x uid="uid://abc12"]'
        n = ch.normalise(t, "archer", "archer_p15")
        self.assertIn("characters/<ID>/<ID>_model", n)
        self.assertNotIn("uid", n)
        self.assertNotIn("p15", n)

    def test_text_diff(self):
        self.assertEqual(ch.text_diff("a\nb", "a\nb"), [])
        self.assertEqual(ch.text_diff("a\nb", "a\nc"), [(2, "b", "c")])
        self.assertEqual(ch.text_diff("a", "a\nb"), [(2, "<missing>", "b")])

    def test_marks_within_tolerance(self):
        ref = {"c": [0.783], "d": [1.0, 1.283]}
        self.assertEqual(ch.compare_marks(ref, {"c": [0.80], "d": [1.02, 1.26]}, 0.05), [])
        self.assertEqual(len(ch.compare_marks(ref, {"c": [0.9], "d": [1.0, 1.283]}, 0.05)), 1)
        self.assertEqual(len(ch.compare_marks(ref, {"c": [0.783]}, 0.05)), 1)
        self.assertEqual(len(ch.compare_marks(ref, {"c": [0.783, 1.0], "d": [1.0, 1.283]}, 0.05)), 1)
        self.assertEqual(len(ch.compare_marks(ref, {"c": [0.783], "d": [1.0, 1.283], "e": [1.0]}, 0.05)), 1)

    def test_allowed_rules_are_narrow(self):
        self.assertIsNotNone(ch.allowed_reason("clips", "extra clips only in b (3): x"))
        self.assertIsNone(ch.allowed_reason("clips", "Ani_Skill01 DIFF: 1 / 2"))
        self.assertIsNone(ch.allowed_reason("marks", "extra clips"))
        self.assertIsNone(ch.allowed_reason("bonemap", "Hips: a vs b"))
        self.assertIsNone(ch.allowed_reason("manifest", "trim differs: {} vs {}"))

    def test_norm_board(self):
        self.assertEqual(ch.norm_board("TC 3 unused clip(s)"), ch.norm_board("TC 15 unused clip(s)"))
        self.assertNotEqual(ch.norm_board("TC 1"), ch.norm_board(".C 1"))

    def test_compare_dicts(self):
        self.assertEqual(ch.compare_dicts({"a": 1}, {"a": 1}, ("a", "b")), [])
        self.assertEqual(len(ch.compare_dicts({"a": 1}, {"a": 2}, ("a",))), 1)


if __name__ == "__main__":
    unittest.main()
