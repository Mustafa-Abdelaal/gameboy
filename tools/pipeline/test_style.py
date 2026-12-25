#!/usr/bin/env python3
"""Tests for the plain rules of the style step (tools/pipeline/style_fit.py and its place in the pipeline).
Run:  python3 tools/pipeline/test_style.py   (plain unittest, no Godot, no Blender)"""
import json
import os
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import character as C  # noqa: E402
import pipeline as P  # noqa: E402  (changes into the repo folder)
import style_fit as S  # noqa: E402


def write(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w") as f:
        f.write(text)


def read(path):
    with open(path) as f:
        return f.read()


SKIN = ('[gd_resource type="Resource" format=3]\n\n[ext_resource type="PackedScene" path="res://assets/characters/hero/hero_model.tscn" id="m"]\n'
        '\n[resource]\nid = &"hero_default"\n')


class Scratch(unittest.TestCase):
    """style_fit with its repo folder swapped for an empty temp folder."""

    def setUp(self):
        self.real, S.ROOT = S.ROOT, tempfile.mkdtemp()
        self.skin = os.path.join(S.ROOT, "content", "skins", "hero_default.tres")
        write(self.skin, SKIN)
        os.makedirs(os.path.join(S.ROOT, "content", "presentation", "toon"))

    def tearDown(self):
        S.ROOT = self.real

    def test_new_outside_hero_is_styled(self):
        self.assertIsNone(S.skip_reason("hero", {"source": "inbox/hero/hero.glb"}, False))

    def test_star_rail_heroes_are_left_alone(self):
        for manifest in ({"hsr": {}}, {"source": "inbox/x/hsr_export/a.fbx"}):
            self.assertIn("Star Rail", S.skip_reason("hero", manifest, True))

    def test_turned_off_and_turned_on(self):
        self.assertIn("turned off", S.skip_reason("hero", {"style": {"enabled": False}}, True))
        self.assertIsNone(S.skip_reason("hero", {"style": {"enabled": True}, "hsr": {}}, False))

    def test_a_hero_already_in_the_game_needs_asking_by_name(self):
        write(os.path.join(S.ROOT, "assets", "characters", "hero", "hero.glb"), "x")
        self.assertIn("already in the game", S.skip_reason("hero", {}, False))
        self.assertIsNone(S.skip_reason("hero", {}, True))

    def test_another_toon_preset_is_never_replaced(self):
        write(self.skin, SKIN + 'toon_preset = ExtResource("x")\n')
        self.assertIn("already has a toon preset", S.skip_reason("hero", {}, True))

    def test_skin_gets_the_preset_once_and_loses_it_again(self):
        S.set_skin("hero", True)
        once = read(self.skin)
        S.set_skin("hero", True)
        self.assertEqual(read(self.skin), once)
        self.assertIn("hero_toon.tres", once)
        S.set_skin("hero", False)
        self.assertEqual(read(self.skin), SKIN)

    def test_a_hero_without_a_skin_is_not_an_error(self):
        S.set_skin("nobody", True)

    def test_preset_numbers_the_materials_only_when_there_is_more_than_one(self):
        one = {"mesh_name": "Body", "surface_index": -1, "kind": "cloth", "rim": 0.5, "outline": 1.0,
               "base": "a.png", "light_map": "b.png", "ramp_warm": "c.png", "ramp_cool": "d.png"}
        two = dict(one, surface_index=1, kind="mixed", spec_strength=[0.0] * 7 + [0.15])
        settings = {"metal_shine": 0.15, "hair_shine": 0.0, "outline_colour": [0, 0, 0], "outline_width_px": 2.0,
                    "outline_z_push_m": 0.004, "rim_width": 0.25}
        S.write_preset("hero", {"surfaces": [one, two]}, settings)
        text = read(os.path.join(S.ROOT, "content", "presentation", "toon", "hero_toon.tres"))
        self.assertEqual(text.count("surface_index"), 1)
        self.assertIn("surface_index = 1", text)
        self.assertIn("spec_strength = PackedFloat32Array(0, 0, 0, 0, 0, 0, 0, 0.15)", text)

    def test_styled_model_is_made_again_after_a_manifest_change(self):
        for part in (("pipeline", "hero", "work", "hero_styled.glb"), ("content", "presentation", "toon", "hero_toon.tres"),
                     ("pipeline", "hero", "manifest.json")):
            write(os.path.join(S.ROOT, *part), "{}")
        styled = os.path.join(S.ROOT, "pipeline", "hero", "work", "hero_styled.glb")
        os.utime(styled, (2e9, 2e9))
        self.assertFalse(S.stale("hero"))
        os.utime(styled, (1e9, 1e9))
        self.assertTrue(S.stale("hero"))

    def test_remember_writes_enabled_once(self):
        path = os.path.join(S.ROOT, "pipeline", "hero", "manifest.json")
        write(path, '{"style": {"pieces": {}}}')
        S.remember("hero")
        self.assertEqual(json.loads(read(path))["style"], {"pieces": {}, "enabled": True})


class Steps(unittest.TestCase):
    def test_style_sits_before_import_in_both_commands(self):
        for names in (P.STEP_NAMES, C.STEP_NAMES):
            self.assertLess(names.index("style"), names.index("import"))
        self.assertGreater(P.STEP_NAMES.index("style"), P.STEP_NAMES.index("bonemap"))
        self.assertIn("style", P.COMMANDS)
        self.assertIn("style", C.STEP_FUNCS)

    def test_a_hero_imported_before_the_step_existed_counts_as_done(self):
        self.assertTrue(P.step_counts({"steps": {"import": {}}}, "style"))
        self.assertFalse(P.step_counts({"steps": {}}, "style"))


if __name__ == "__main__":
    unittest.main()
