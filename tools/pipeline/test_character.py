#!/usr/bin/env python3
"""Tests for the plain rules of tools/pipeline/character.py (the one command for any model): ids, arguments, junk pieces,
weapon guess and move set, bone map checks, cloth chains found by name.   Run:  python3 tools/pipeline/test_character.py
(plain unittest, no Godot, no Blender)"""
import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import character as C  # noqa: E402
import cloth_setup  # noqa: E402

D = C.load_defaults()
LIM = {
    "cloth_reference_height_m": 1.8, "cloth_end_bone_length": 0.05,
    "cloth_families": [{"name": "skirt", "pattern": "skirt", "stiffness": 0.6, "drag": 0.4, "gravity": 0.3, "radius": 0.02},
                       {"name": "hair", "pattern": "hair", "stiffness": 0.4, "drag": 0.4, "gravity": 0.3, "radius": 0.01}],
    "cloth_colliders": [{"bone": "Hips", "radius": 0.1, "height": 0.3, "offset": [0, 0, 0]}],
}


class Ids(unittest.TestCase):
    def test_slug(self):
        self.assertEqual(C.slug_id("inbox/gintoki/Gintoki Gintama.gltf"), "gintoki_gintama")
        self.assertEqual(C.slug_id("3D-Hero (v2).glb"), "c_3d_hero_v2")
        self.assertEqual(C.slug_id("!!!.glb"), "character")

    def test_valid(self):
        self.assertTrue(C.valid_id("p20_probe"))
        self.assertFalse(C.valid_id("P20"))
        self.assertFalse(C.valid_id("1abc"))
        self.assertFalse(C.valid_id(""))


class Args(unittest.TestCase):
    def test_full(self):
        o = C.parse_args(["a b.glb", "--id", "hero", "--answer", "weapon=sword", "--answer", "drop=none", "--from", "cloth", "--verbose"])
        self.assertEqual((o["target"], o["id"], o["from"], o["verbose"]), ("a b.glb", "hero", "cloth", True))
        self.assertEqual(o["answers"], [("weapon", "sword"), ("drop", "none")])

    def test_errors(self):
        for bad in ([], ["x.glb", "y.glb"], ["x.glb", "--bogus"], ["x.glb", "--answer", "nokey"], ["x.glb", "--answer", "colour=red"],
                    ["x.glb", "--from", "nowhere"], ["x.glb", "--from", "cloth", "--only", "cloth"], ["x.glb", "--id", "Bad Id"], ["x.glb", "--id"]):
            with self.assertRaises(ValueError, msg=str(bad)):
                C.parse_args(bad)

    def test_answer_value_may_hold_equals(self):
        o = C.parse_args(["x.glb", "--answer", "set=sword_basic,ultimate=saber_ultimate"])
        self.assertEqual(o["answers"], [("set", "sword_basic,ultimate=saber_ultimate")])


class Junk(unittest.TestCase):
    INSP = {"below_feet_pieces": [{"name": "S_SKIN.017", "verts": 100}], "far_pieces": [{"name": "S_SKIN.017", "verts": 100}, {"name": "S_SKIN.020", "verts": 5}],
            "side_pieces": [{"name": "S_SKIN.030", "verts": 0}]}

    def test_candidates_deduplicate_and_filter(self):
        c = C.junk_candidates(self.INSP, 1)
        self.assertEqual([x["name"] for x in c], ["S_SKIN.017", "S_SKIN.020"])
        self.assertEqual(c[0]["why"], "floats below the feet")

    def test_none_when_clean(self):
        self.assertEqual(C.junk_candidates({}, 1), [])

    def test_drop_answers(self):
        c = C.junk_candidates(self.INSP, 1)
        self.assertEqual(C.parse_drop_answer("none", c), [])
        self.assertEqual(C.parse_drop_answer("all", c), ["S_SKIN.017", "S_SKIN.020"])
        self.assertEqual(C.parse_drop_answer("S_SKIN.020, 017", c), ["S_SKIN.020", "S_SKIN.017"])
        with self.assertRaises(ValueError):
            C.parse_drop_answer("S_SKIN.999", c)


class Facing(unittest.TestCase):
    def test_turn(self):
        self.assertEqual(C.facing_turn("-Y (front toward the camera in Blender)"), 0)
        self.assertEqual(C.facing_turn("+Y (back toward the camera)"), 180)
        self.assertEqual(C.facing_turn(None), 0)


class Weapon(unittest.TestCase):
    def test_detect(self):
        p = D["weapon_name_patterns"]
        self.assertEqual(C.detect_weapon_kind(["Body", "Katana_Mesh"], p), "sword")
        self.assertEqual(C.detect_weapon_kind(["Body", "Bo_Staff"], p), "staff")
        self.assertIsNone(C.detect_weapon_kind(["|model|arm:S_SKIN.012", "Hair"], p))
        self.assertIsNone(C.detect_weapon_kind(["ELBOW_L", "elbow_r", "Hips"], p))  # 'bow' inside 'elbow' is no bow
        self.assertEqual(C.detect_weapon_kind(["elbow_l", "Long_Bow"], p), "bow")

    def test_every_kind_has_a_set_and_an_ultimate(self):
        for kind in C.WEAPON_KINDS:
            spec = C.move_set_spec(kind, D)
            self.assertRegex(spec, r"^\w+,ultimate=\w+$")

    def test_override_and_unknown(self):
        self.assertEqual(C.move_set_spec("sword", D, "brawler_basic"), "brawler_basic")
        with self.assertRaises(ValueError):
            C.move_set_spec("boomerang", D)

    def test_defaults_name_real_sets_and_moves(self):
        root = os.path.join(C.HERE, "..", "..", "content", "shared_moves")
        with open(os.path.join(root, "sets.tres")) as f:
            sets = f.read()
        with open(os.path.join(root, "catalog.tres")) as f:
            catalog = f.read()
        for kind, w in D["weapon_kinds"].items():
            self.assertIn('"%s"' % w["set"], sets, kind)
            self.assertIn(w["ultimate"], catalog, kind)


def body(flip_arms=False, shin=0.45):
    """A little humanoid: {bone: (parent, (x, y, z))} for the bone map tests."""
    return {"Hip": (None, (0, 1.0, 0)), "Head": ("Hip", (0, 1.6, 0)),
            "UL_L": ("Hip", (0.1, 0.95, 0)), "UL_R": ("Hip", (-0.1, 0.95, 0)), "LL_L": ("UL_L", (0.1, 0.5, 0)), "LL_R": ("UL_R", (-0.1, 0.5, 0)),
            "F_L": ("LL_L", (0.1, 0.5 - shin, 0)), "F_R": ("LL_R", (-0.1, 0.5 - shin, 0)),
            "UA_L": ("Hip", (-0.2 if flip_arms else 0.2, 1.4, 0)), "UA_R": ("Hip", (0.2 if flip_arms else -0.2, 1.4, 0))}


MAP = {"Hips": "Hip", "Head": "Head", "LeftUpperLeg": "UL_L", "RightUpperLeg": "UL_R", "LeftLowerLeg": "LL_L", "LeftFoot": "F_L", "LeftUpperArm": "UA_L", "RightUpperArm": "UA_R"}
D2 = dict(D, bonemap_key_bones=list(MAP))


class BoneMap(unittest.TestCase):
    def test_good_map_has_no_problems(self):
        lines, problems = C.bonemap_report(MAP, body(), D2)
        self.assertEqual(problems, [])
        self.assertEqual(len(lines), len(MAP))

    def test_same_side_arms(self):
        bones = body()
        bones["UA_R"] = ("Hip", (0.2, 1.4, 0))
        _, problems = C.bonemap_report(MAP, bones, D2)
        self.assertTrue(any("same side" in p for p in problems), problems)

    def test_missing_bone(self):
        bad = dict(MAP, Head="Nope")
        _, problems = C.bonemap_report(bad, body(), D2)
        self.assertTrue(any("no such bone" in p for p in problems), problems)

    def test_knee_is_an_ankle(self):
        _, problems = C.bonemap_report(MAP, body(shin=0.05), D2)
        self.assertTrue(any("shin is" in p for p in problems), problems)

    def test_broken_hierarchy(self):
        bones = body()
        bones["F_L"] = ("Hip", bones["F_L"][1])
        _, problems = C.bonemap_report(MAP, bones, D2)
        self.assertTrue(any("hierarchy" in p for p in problems), problems)


class GlbBones(unittest.TestCase):
    def test_positions_and_parents(self):
        gltf = {"nodes": [{"name": "root", "translation": [1, 0, 0], "children": [1]}, {"name": "mid", "translation": [0, 2, 0], "children": [2]},
                          {"name": "tip", "translation": [0, 0, 3]}], "skins": [{"joints": [0, 2]}]}
        b = C.glb_bones(gltf)
        self.assertEqual(b["root"], (None, (1, 0, 0)))
        self.assertEqual(b["tip"], ("root", (1, 2, 3)))  # the parent skips the non-joint node between them

    def test_rotated_parent(self):
        s = 0.7071067811865476  # 90 degrees round z: the child's +x offset lands on +y
        gltf = {"nodes": [{"name": "a", "rotation": [0, 0, s, s], "children": [1]}, {"name": "b", "translation": [1, 0, 0]}], "skins": [{"joints": [0, 1]}]}
        x, y, z = C.glb_bones(gltf)["b"][1]
        self.assertAlmostEqual(x, 0, places=5)
        self.assertAlmostEqual(y, 1, places=5)


def hair_bones():
    names = {"Hips": None, "Head": "Hips", "Hair_A": "Head", "Hair_B": "Hair_A", "Hair_C": "Hair_B", "Skirt_Front": "Hips", "Skirt_Front2": "Skirt_Front",
             "Hair_Single": "Head", "Hair_Fork": "Head", "Hair_ForkL": "Hair_Fork", "Hair_ForkR": "Hair_Fork", "ForkL2": "Hair_ForkL", "ForkR2": "Hair_ForkR"}
    return {n: (p, (0, 0, 0)) for n, p in names.items()}


class Cloth(unittest.TestCase):
    def test_roots_by_name(self):
        roots = C.cloth_roots(hair_bones(), LIM["cloth_families"], 2)
        self.assertEqual(roots["skirt"], ["Skirt_Front"])
        # Hair_A starts a chain (its child Hair_B also matches but its parent does too); the fork gives each child; a lone bone is no chain
        self.assertIn("Hair_A", roots["hair"])
        self.assertIn("Hair_ForkL", roots["hair"])
        self.assertIn("Hair_ForkR", roots["hair"])
        self.assertNotIn("Hair_Single", roots["hair"])
        self.assertNotIn("Hair_B", roots["hair"])

    def test_nothing_found(self):
        self.assertEqual(C.cloth_roots({"Hips": (None, (0, 0, 0)), "Head": ("Hips", (0, 0, 0))}, LIM["cloth_families"], 2), {})
        self.assertIsNone(C.build_cloth_cfg({}, 1.8, LIM))

    def test_config_scaled_by_height(self):
        cfg = C.build_cloth_cfg({"skirt": ["Skirt_Front"]}, 0.9, LIM)
        self.assertEqual([g["name"] for g in cfg["groups"]], ["skirt"])
        self.assertEqual(cfg["groups"][0]["roots"], "^(Skirt_Front)$")
        self.assertAlmostEqual(cfg["groups"][0]["radius"], 0.01)
        self.assertAlmostEqual(cfg["colliders"][0]["radius"], 0.05)

    def test_cloth_setup_walks_own_names_down_the_hierarchy(self):
        parents = {n: (p or "") for n, (p, _) in hair_bones().items()}
        self.assertEqual(cloth_setup.follow("Hair_A", set(parents), parents), ["Hair_A", "Hair_B", "Hair_C"])
        self.assertEqual(cloth_setup.follow("Hair_Fork", set(parents), parents), ["Hair_Fork"])  # a fork ends the chain
        # numbered Star Rail chains behave as before
        names = {"skirt_00_JNT", "skirt_01_JNT", "skirt_02_JNT"}
        self.assertEqual(cloth_setup.follow("skirt_00_JNT", names), ["skirt_00_JNT", "skirt_01_JNT", "skirt_02_JNT"])


class CharacterText(unittest.TestCase):
    def test_pending_roster_is_added_once(self):
        t = '[resource]\nid = &"x"\ndisplay_name = "X"\n'
        a = C.patch_pending_roster(t)
        self.assertIn('id = &"x"\npending_roster = true\n', a)
        self.assertEqual(C.patch_pending_roster(a), a)
        self.assertIn("pending_roster = true", C.patch_pending_roster(a.replace("true", "false")))


if __name__ == "__main__":
    unittest.main()
