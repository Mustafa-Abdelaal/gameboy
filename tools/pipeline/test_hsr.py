#!/usr/bin/env python3
"""Tests for the rules in tools/pipeline/hsr.py that must not break: who may rewrite a manifest value, the progress
file, and the argument parsing.   Run:  python3 tools/pipeline/test_hsr.py     (plain unittest, no Godot, no Blender)"""
import os
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import hsr  # noqa: E402


class ManifestMerge(unittest.TestCase):
    def test_auto_value_is_rewritten(self):
        m = {"hsr": {"hide_meshes": ["Phone"]}, "decided_by": {"hsr.hide_meshes": "auto: known props"}}
        self.assertTrue(hsr.set_auto(m, ["hsr", "hide_meshes"], ["Idleshow", "Phone"], "known props again"))
        self.assertEqual(m["hsr"]["hide_meshes"], ["Idleshow", "Phone"])
        self.assertEqual(m["decided_by"]["hsr.hide_meshes"], "auto: known props again")

    def test_new_key_is_written_and_marked_auto(self):
        m = {}
        self.assertTrue(hsr.set_auto(m, ["hsr", "clips"], ["Ani_StandBy"], "from the export"))
        self.assertEqual(m["hsr"]["clips"], ["Ani_StandBy"])
        self.assertTrue(m["decided_by"]["hsr.clips"].startswith("auto"))

    def test_hand_and_owner_values_are_never_touched(self):
        for who in ("hand", "owner 2026-12-20"):
            m = {"hsr": {"weapon_mesh": "Weapon"}, "decided_by": {"hsr.weapon_mesh": who}}
            self.assertFalse(hsr.set_auto(m, ["hsr", "weapon_mesh"], "none", "guess"))
            self.assertEqual(m["hsr"]["weapon_mesh"], "Weapon")
            self.assertEqual(m["decided_by"]["hsr.weapon_mesh"], who)

    def test_old_file_without_decided_by_counts_as_hand(self):
        m = {"trim": {"Ani_Skill03": "3.4,6.6"}, "in_place": ["Ani_Skill01"]}
        self.assertFalse(hsr.set_auto(m, ["trim", "Ani_Skill03"], "0,1", "camera cut"))
        self.assertFalse(hsr.set_auto(m, ["in_place"], [], "guess"))
        self.assertEqual(m["trim"]["Ani_Skill03"], "3.4,6.6")
        self.assertEqual(m["in_place"], ["Ani_Skill01"])
        self.assertNotIn("decided_by", m)

    def test_other_keys_survive(self):
        m = {"id": "archer", "root_motion": {"Ani_Die": True}, "exclude_bones": ["HairA_01_JNT"]}
        hsr.set_auto(m, ["hsr", "name"], "archer", "x")
        self.assertEqual(m["root_motion"], {"Ani_Die": True})
        self.assertEqual(m["exclude_bones"], ["HairA_01_JNT"])

    def test_default_only_when_missing(self):
        m = {"hsr": {"face": True}}
        self.assertFalse(hsr.set_default(m, ["hsr", "face"], False))
        self.assertTrue(hsr.set_default(m, ["hsr", "data_template"], "archer"))
        self.assertTrue(m["hsr"]["face"])
        self.assertNotIn("decided_by", m)

    def test_owner_answer_beats_auto_and_sticks(self):
        m = {"hsr": {"hide_meshes": ["Phone"]}, "decided_by": {"hsr.hide_meshes": "auto: known props"}}
        hsr.set_owner(m, ["hsr", "hide_meshes"], ["Phone", "Cloak"], "2026-12-20")
        self.assertEqual(m["decided_by"]["hsr.hide_meshes"], "owner 2026-12-20")
        self.assertFalse(hsr.set_auto(m, ["hsr", "hide_meshes"], ["Phone"], "known props"))
        self.assertEqual(m["hsr"]["hide_meshes"], ["Phone", "Cloak"])

    def test_mesh_name_with_dot_is_one_key_part(self):
        m = {}
        hsr.set_owner(m, ["hsr", "texture_map", "Body.001"], "a.png", "2026-12-20")
        self.assertEqual(m["hsr"]["texture_map"]["Body.001"], "a.png")


class ProgressFile(unittest.TestCase):
    def test_resume_and_from(self):
        with tempfile.TemporaryDirectory() as d:
            p = os.path.join(d, "x", "hsr_state.json")
            st = hsr.load_state(p)
            self.assertEqual(st["steps"], {})
            for n in ("export", "model", "bonemap", "textures"):
                hsr.mark_step(st, n, "done", 1.5, ["out"], ["note"])
            hsr.mark_step(st, "scale", "failed", 2, error="boom")
            st["waiting"] = {"step": "scale", "question": "?", "options": [], "key": "hsr.height_ok", "path": ["hsr", "height_ok"], "kind": "choice", "extra": {}}
            hsr.save_state(p, st)
            again = hsr.load_state(p)  # a second run reads what the first one wrote
            self.assertTrue(hsr.step_done(again, "model"))
            self.assertFalse(hsr.step_done(again, "scale"))  # failed is not done
            self.assertEqual(again["waiting"]["key"], "hsr.height_ok")
            hsr.forget_from(again, "model")
            self.assertTrue(hsr.step_done(again, "export"))
            for n in ("model", "bonemap", "textures", "scale"):
                self.assertFalse(hsr.step_done(again, n))
            self.assertIsNone(again["waiting"])

    def test_rewriting_the_model_makes_textures_and_scale_stale(self):
        st = {"steps": {}, "waiting": None, "args": {}}
        for n in ("export", "model", "bonemap", "textures", "scale"):
            hsr.mark_step(st, n, "done", 0)
        hsr.invalidate(st, "model")
        self.assertTrue(hsr.step_done(st, "bonemap"))
        self.assertFalse(hsr.step_done(st, "textures"))
        self.assertFalse(hsr.step_done(st, "scale"))


class Arguments(unittest.TestCase):
    def test_full_line(self):
        o = hsr.parse_args(["phainon", "--id", "phainon_probe", "--from", "model", "--answer", "weapon_mesh=none", "--answer", "a=b=c"])
        self.assertEqual((o["name"], o["id"], o["from"]), ("phainon", "phainon_probe", "model"))
        self.assertEqual(o["answers"], [("weapon_mesh", "none"), ("a", "b=c")])

    def test_bad_input_is_refused(self):
        for bad in (["../x"], ["a", "b"], ["a", "--from", "nope"], ["a", "--from", "model", "--only", "model"], ["a", "--answer", "novalue"],
                    ["a", "--variant", "../../x"], ["a", "--id", "A B"], ["a", "--wat"], []):
            with self.assertRaises(ValueError, msg=str(bad)):
                hsr.parse_args(bad)


class Clips(unittest.TestCase):
    def test_battle_clips_only(self):
        with tempfile.TemporaryDirectory() as d:
            for f in ("Avatar_A_00_Ani_StandBy.anim", "Avatar_A_00_Ani_Skill03_Camera.anim", "Avatar_A_00_Adv_Ani_StandBy.anim",
                      "Avatar_A_00_Ani_Skill03.anim", "Avatar_A_00_Ani_Die_Loop.anim"):
                open(os.path.join(d, f), "w").close()
            self.assertEqual(hsr.clip_list(d), ["Ani_Die_Loop", "Ani_Skill03", "Ani_StandBy"])
        self.assertTrue(hsr.is_battle_clip_file("Avatar_A_00_Ani_StandBy.anim"))
        self.assertFalse(hsr.is_battle_clip_file("Avatar_A_00_Adv_Ani_StandBy.anim"))


if __name__ == "__main__":
    unittest.main()
