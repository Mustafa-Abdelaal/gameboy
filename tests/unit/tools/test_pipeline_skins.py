"""Pure logic of `pipeline.sh add-skin`. Run:  python3 -m unittest discover -s tests/unit/tools -p 'test_pipeline_skins.py'  (not part of verify.sh)."""
import os
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "..", "..", "tools", "pipeline"))
import board  # noqa: E402
import pipeline as p  # noqa: E402


class SkinLogic(unittest.TestCase):
    def test_names(self):
        self.assertEqual(p.skin_id("sonic", "super"), "sonic_super")
        self.assertEqual(p.skin_display_name("Sonic", "super_shadow"), "Sonic (Super Shadow)")
        self.assertEqual(p.skin_display_name("Sonic", "x", "Hyper"), "Hyper")

    def test_compare_bones(self):
        self.assertEqual(p.compare_bones({"a", "b"}, {"a", "b", "c"}), ([], ["c"]))
        self.assertEqual(p.compare_bones({"a", "b"}, {"a"}), (["b"], []))

    def test_skin_text(self):
        t = p.skin_text("sonic", "super", 'The "Super" Sonic', "res://content/skins/sonic_default.tres", "res://a/skins/super/s.tscn")
        self.assertIn('id = &"sonic_super"', t)
        self.assertIn('display_name = "The \\"Super\\" Sonic"', t)
        self.assertIn('path="res://content/skins/sonic_default.tres" id="base"', t)
        self.assertIn('base = ExtResource("base")', t)
        self.assertIn("res://a/skins/super/s.tscn", t)
        self.assertNotIn("anim_", t)  # the moves are not copied: they come from the base


class BoardReadsThroughTheBase(unittest.TestCase):
    """The board (`pipeline.sh board`) must join a skin with its base the way SkinData.worn() does."""

    BASE = """[ext_resource type="PackedScene" path="res://assets/characters/x/x_model.tscn" id="m"]
[resource]
id = &"x_default"
model_scene = ExtResource("m")
anim_idle = &"imported/Idle"
defeat_sound = &"x_die"
move_anims = {
&"x_basic": [&"imported/Punch"],
&"x_light": [&"imported/Kick"]
}
repeat_move_anims = {
&"x_basic": [&"imported/Punch2"]
}
"""
    SKIN = """[ext_resource type="Resource" path="res://x_default.tres" id="b"]
[resource]
id = &"x_red"
base = ExtResource("b")
keep_own = Array[StringName]([&"defeat_sound"])
move_anims = {
&"x_basic": [&"imported/Slap"],
&"x_light": null
}
"""

    def setUp(self):
        self.folder = tempfile.TemporaryDirectory()
        self.addCleanup(self.folder.cleanup)
        self.addCleanup(os.chdir, os.getcwd())
        os.chdir(self.folder.name)
        for name, text in (("x_default", self.BASE), ("x_red", self.SKIN)):
            with open(name + ".tres", "w") as f:
                f.write(text)

    def test_joined(self):
        s = board.Skin("x_red.tres")
        self.assertEqual(s.value("anim_idle"), '&"imported/Idle"')
        self.assertEqual(s.ref("model_scene"), "assets/characters/x/x_model.tscn")
        self.assertEqual(s.table("move_anims"), [("x_basic", '[&"imported/Slap"]')])
        self.assertEqual(s.table("repeat_move_anims"), [])
        self.assertIsNone(s.value("defeat_sound"))

    def test_circle_ends(self):
        with open("x_default.tres", "w") as f:
            f.write(self.SKIN.replace("x_default", "x_red"))
        self.assertEqual(len(board.Skin("x_red.tres").layers), 2)


if __name__ == "__main__":
    unittest.main()
