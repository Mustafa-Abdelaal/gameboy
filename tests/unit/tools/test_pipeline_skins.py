"""Pure logic of `pipeline.sh add-skin`. Run:  python3 -m unittest discover -s tests/unit/tools -p 'test_pipeline_skins.py'  (not part of verify.sh)."""
import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "..", "..", "tools", "pipeline"))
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
        base = 'id = &"sonic_default"\ndisplay_name = "Sonic (Default)"\npath="res://a/sonic_model.tscn"\nanim_idle = &"custom/Idle"\n'
        t = p.skin_text(base, "sonic", "super", "Super Sonic", "res://a/sonic_model.tscn", "res://a/skins/super/s.tscn")
        self.assertIn('id = &"sonic_super"', t)
        self.assertIn('display_name = "Super Sonic"', t)
        self.assertIn("res://a/skins/super/s.tscn", t)
        self.assertIn("custom/Idle", t)


if __name__ == "__main__":
    unittest.main()
