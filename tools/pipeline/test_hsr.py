#!/usr/bin/env python3
"""Tests for the rules in tools/pipeline/hsr.py that must not break: who may rewrite a manifest value, the progress
file, and the argument parsing.   Run:  python3 tools/pipeline/test_hsr.py     (plain unittest, no Godot, no Blender)"""
import os
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import hsr_cameras  # noqa: E402
import hsr  # noqa: E402
import cloth_propose  # noqa: E402
import compare_library  # noqa: E402
import propose_clip_options as pco  # noqa: E402
import tres_data  # noqa: E402
import write_hsr_skin as ws  # noqa: E402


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


class ExportList(unittest.TestCase):
    """clips_all.md: every exported file, and whether the game uses it (tools/pipeline/hsr_cameras.py)."""
    CAMERA = """%YAML 1.1
AnimationClip:
  m_RotationCurves:
  - curve:
      m_Curve:
      - serializedVersion: 3
        time: 0
        value: {x: 0, y: 0, z: 0, w: 1}
      - serializedVersion: 3
        time: 0.1
        value: {x: 0, y: 0, z: 0, w: 1}
    path: 
  m_PositionCurves:
  - curve:
      m_Curve:
      - serializedVersion: 3
        time: 0
        value: {x: 0, y: 1, z: 2}
      - serializedVersion: 3
        time: 0.1
        value: {x: 0, y: 1, z: 3}
    path: 
"""

    def test_every_file_is_listed_with_its_use(self):
        with tempfile.TemporaryDirectory() as root:
            anim = os.path.join(root, "anim")
            os.makedirs(anim)
            os.makedirs(os.path.join(root, "content", "skins"))
            for f in ("Ani_Skill01", "Ani_Skill02_C01", "Adv_Ani_Talk01"):
                open(os.path.join(anim, "Avatar_A_00_%s.anim" % f), "w").close()
            for f in ("Ani_Skill03_Camera", "Ani_Skill02_C01andC02_Camera", "Ani_Skill02_C02_Camera"):
                with open(os.path.join(anim, "Avatar_A_00_%s.anim" % f), "w") as out:
                    out.write(self.CAMERA)
            with open(os.path.join(root, "content", "skins", "a.tres"), "w") as out:
                out.write('path="res://assets/characters/a/a_model.tscn"\nanim_attack = &"imported/Ani_Skill01"\n')
            path, tracks, n = hsr_cameras.write_list(root, "a", anim)
            text = hsr_cameras.read(path)
            self.assertEqual(n, 6)
            self.assertIn("| Ani_Skill01 | battle clip | USED |", text)
            self.assertIn("| Ani_Skill02_C01 | battle clip | not used: not imported |", text)
            self.assertIn("| Adv_Ani_Talk01 | story clip | not used", text)
            for cam in ("Ani_Skill03_Camera", "Ani_Skill02_C01andC02_Camera", "Ani_Skill02_C02_Camera"):
                self.assertIn("| %s | camera | not used: baked" % cam, text)
            track = hsr_cameras.read(os.path.join(root, hsr_cameras.TRACKS, "a_skill03.tres"))
            self.assertIn('script_class="CameraTrack"', track)
            # a second run leaves the track (and any hand edit) alone
            self.assertEqual({note for _, note in hsr_cameras.bake_cameras(root, "a", anim).values()}, {"kept"})


LIM = tres_data.load_limits()


def rec(clip, yaw=None, pos=None, length=3.0):
    yaw = yaw if yaw is not None else [0] * int(length * 30)
    return {"clip": clip, "length": length, "tracks": 10, "yaw_fps": 30, "pos_step": 0.1, "yaw": yaw, "pos": pos or [[0, 1, 0]] * 31, "pos_end": (pos or [[0, 1, 0]])[-1]}


class GuessData(unittest.TestCase):
    def test_limits_file_reads(self):
        self.assertEqual(LIM["root_motion_prefixes"], ["Die"])
        self.assertIn("skirt", [f["name"] for f in LIM["cloth_families"]])
        self.assertEqual(LIM["standard_moments"]["idle"], "StandBy")

    def test_tres_values(self):
        self.assertEqual(tres_data.parse_value('&"a"'), "a")
        self.assertEqual(tres_data.parse_value('Array[Dictionary]([{"x": 1.5}])'), [{"x": 1.5}])
        self.assertEqual(tres_data.parse_value('PackedStringArray("a", "b")'), ["a", "b"])
        with self.assertRaises(ValueError):
            tres_data.parse_value("ExtResource(\"1\")")


class Cloth(unittest.TestCase):
    NAMES = ["Hips", "Skirt_01_JNT", "Skirt_02_JNT", "Skirt_03_JNT", "Skirt_Lone_JNT", "Hair_01_JNT", "Hair_02_JNT", "Collar_01_JNT", "Belt_B_01_JNT", "Belt_B_02_JNT"]

    def test_chains_found_with_two_or_more_bones(self):
        chains = cloth_propose.find_chains(self.NAMES, 2)
        self.assertIn(["Skirt_01_JNT", "Skirt_02_JNT", "Skirt_03_JNT"], chains)
        self.assertIn(["Hair_01_JNT", "Hair_02_JNT"], chains)
        self.assertNotIn(["Collar_01_JNT"], chains)  # a lone bone cannot be sprung

    def test_one_digit_numbers_are_chains_too(self):
        chains = cloth_propose.find_chains(["HairB1_JNT", "HairB2_JNT", "HairLB_1_JNT", "HairLB_2_JNT", "CoatA0_JNT", "CoatA1_JNT"], 2)
        self.assertEqual(chains, [["HairB1_JNT", "HairB2_JNT"], ["HairLB_1_JNT", "HairLB_2_JNT"], ["CoatA0_JNT", "CoatA1_JNT"]])

    def test_no_chains_means_no_proposal(self):
        self.assertIsNone(cloth_propose.propose(["Hips", "Head"], 1.8, LIM))


class HipRules(unittest.TestCase):
    def test_die_keeps_root_motion_others_lose_it(self):
        res = pco.propose([rec("Ani_Die"), rec("Ani_Die_Loop"), rec("Ani_Skill01")], LIM)
        self.assertEqual(res["root_motion"], {"Ani_Die": True, "Ani_Die_Loop": True, "Ani_Skill01": False})

    def test_dash_out_and_back_is_in_place(self):
        out = [[0, 1, 0]] * 5 + [[0, 1, 2.0]] * 15 + [[0, 1, 0.1]] * 11
        res = pco.propose([rec("Ani_Skill01", pos=out)], LIM)
        self.assertEqual(res["in_place"], ["Ani_Skill01"])
        lunge = [[0, 1, 0]] + [[0, 1, 1.0]] * 29 + [[0, 1, 1.4]]  # goes one metre at once and ends a bit further
        self.assertEqual(pco.propose([rec("Ani_MazeAttack01", pos=lunge)], LIM)["in_place"], ["Ani_MazeAttack01"])

    def test_walk_away_is_not_in_place(self):
        walk = [[0, 1, i * 0.1] for i in range(31)]
        self.assertEqual(pco.propose([rec("Ani_Run", pos=walk)], LIM)["in_place"], [])

    def test_start_jump_trims_the_first_frames(self):
        yaw = [40] + [-34] * 89
        res = pco.propose([rec("Ani_State_Stun", yaw=yaw, length=1.83)], LIM)
        self.assertEqual(res["trim"], {"Ani_State_Stun": "0.05,1.83"})

    def test_camera_cut_keeps_the_longer_part_without_blows(self):
        yaw = [0] * 30 + [150] * 60  # a cut at 1.0 s of a 3 s clip
        res = pco.propose([rec("Ani_Skill03", yaw=yaw)], LIM)
        self.assertEqual(res["cuts"], {"Ani_Skill03": [1.0]})
        self.assertEqual(res["trim"], {"Ani_Skill03": "1.05,3"})

    def test_blows_on_both_sides_ask_and_the_answer_decides(self):
        yaw = [0] * 45 + [150] * 45
        r = rec("Ani_Skill03", yaw=yaw)
        res = pco.propose([r], LIM, {"Ani_Skill03": [(0.5, 0.9), (2.0, 0.9)]})
        self.assertEqual(res["ask"][0]["clip"], "Ani_Skill03")
        res = pco.propose([r], LIM, None, {"Ani_Skill03": "B"})
        self.assertEqual(res["ask"], [])
        self.assertEqual(res["trim"], {"Ani_Skill03": "1.55,3"})

    def test_long_clip_is_cut_to_the_action(self):
        r = rec("Ani_Skill03", length=8.13)
        hits = [(0.85, 0.30), (2.07, 0.35), (4.83, 0.36), (5.22, 0.98)]
        self.assertEqual(pco.propose([r], LIM, {"Ani_Skill03": hits})["trim"], {"Ani_Skill03": "3.43,6.62"})
        self.assertEqual(pco.propose([r], LIM, {"Ani_Skill03": hits}, None, set())["trim"], {})  # not played by a move: left whole

    def test_a_spin_is_not_a_cut(self):
        yaw = [i * 100 % 360 - 180 for i in range(90)]
        self.assertEqual(pco.find_cuts(rec("x", yaw=yaw), LIM), [])


class SkinWriter(unittest.TestCase):
    CLIPS = ["Ani_" + c for c in ("StandBy", "Skill01", "Skill02", "Skill03", "Hit_L", "Hit_H", "Die", "Skill01_Ready", "TeamStandBy", "Revive")]

    def want(self):
        w = ws.plan(LIM["standard_moments"], None, None, self.CLIPS, LIM["borrowed_moment_keys"])
        w["move_prefix"] = "zed"
        return w

    def test_plan_leaves_out_missing_clips_and_borrows(self):
        w = self.want()
        self.assertEqual(w["anims"]["anim_idle"], "Ani_StandBy")
        self.assertEqual(w["borrowed"], {"entrance": "Ani_Skill01_Ready", "victory": "Ani_TeamStandBy"})
        self.assertIn(("light", "Ani_MazeAttack01"), w["missing"])
        self.assertNotIn("light", w["moves"])

    def test_override_wins(self):
        w = ws.plan(LIM["standard_moments"], {"basic": "Skill02"}, None, self.CLIPS, [])
        self.assertEqual(w["moves"]["basic"], "Ani_Skill02")

    def test_new_skin_text_has_the_fields(self):
        t = ws.render_new("zed", "Zed", self.want(), {}, {})
        self.assertIn('id = &"zed_default"', t)
        self.assertIn('&"zed_basic": [&"imported/Ani_Skill01"]', t)
        self.assertIn('&"victory": &"imported/Ani_TeamStandBy"', t)

    def test_existing_skin_is_only_filled(self):
        t = ws.render_new("zed", "Zed", self.want(), {}, {})
        t = t.replace('anim_hit = &"imported/Ani_Hit_L"\n', 'anim_hit = &"imported/Ani_Hit_H"\n').replace('&"stagger_start"', '&"stagger_start_x"')
        t = t.replace('&"zed_basic": [&"imported/Ani_Skill01"],\n', "")
        t2, filled, diffs = ws.fill_existing(t, self.want(), {}, {})
        self.assertTrue(any("anim_hit" in d for d in diffs))  # a different value stays and is listed
        self.assertIn('anim_hit = &"imported/Ani_Hit_H"', t2)
        self.assertTrue(any("basic" in f for f in filled))
        self.assertIn('&"zed_basic": [&"imported/Ani_Skill01"]', t2)
        self.assertEqual(ws.fill_existing(t2, self.want(), {}, {})[1], [])  # a second run fills nothing

    def test_comparison_by_move_suffix(self):
        ref = {"a": {"clip": "Ani_A", "length": 1.0, "tracks": 5}}
        res = compare_library.compare(ref, {"a": {"clip": "Ani_A", "length": 1.01, "tracks": 5}}, {"fields": {}, "moments": {}, "moves": {"basic": "Ani_A"}},
                                      {"fields": {}, "moments": {}, "moves": {"basic": "Ani_A"}})
        self.assertEqual(res["bad"], 0)
        res = compare_library.compare(ref, {"a": {"clip": "Ani_A", "length": 1.5, "tracks": 5}}, {"fields": {}, "moments": {}, "moves": {}},
                                      {"fields": {}, "moments": {}, "moves": {}})
        self.assertEqual(res["bad"], 1)


if __name__ == "__main__":
    unittest.main()
