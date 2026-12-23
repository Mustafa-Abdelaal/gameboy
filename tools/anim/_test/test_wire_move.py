"""tools/anim/wire_move.py. Run: python3 -I tools/anim/_test/test_wire_move.py"""
import glob
import os
import re
import shutil
import sys
import tempfile
import unittest

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
sys.path.insert(0, os.path.join(REPO, "tools", "anim"))
import wire_move as wm  # noqa: E402

NEEDED = ["content/presentation/timelines", "content/presentation/fx_schedules", "content/presentation/fx_presets",
          "content/presentation/fx_picks.tres", "content/presentation/body_cues.tres", "content/skins/alice_default.tres",
          "content/audio/audio.tres", "content/moves", "content/clip_marks/alice.tres", "game/content_types", "game/battle/cue_player.gd"]
ALICE = sorted(glob.glob(os.path.join(REPO, "pipeline/alice/forms/*.form.md")))
EXAMPLES = sorted(glob.glob(os.path.join(REPO, "docs/animation/examples/*.form.md")))
BASIC, HEAVY, LIGHT = ALICE
SKIN = "content/skins/alice_default.tres"
TIMELINE = "content/presentation/timelines/alice_basic.tres"
SCHEDULE = "content/presentation/fx_schedules/alice_basic.tres"


def snapshot(root):
    out = {}
    for folder, _, files in os.walk(os.path.join(root, "content")):
        for f in files:
            with open(os.path.join(folder, f), "rb") as handle:
                out[os.path.relpath(os.path.join(folder, f), root)] = handle.read()
    return out


class Wire(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        """One copy of the repo files for all tests: reading them from the Windows disk is the slow part."""
        cls.clean = tempfile.mkdtemp()
        for path in NEEDED:
            source, target = os.path.join(REPO, path), os.path.join(cls.clean, path)
            if os.path.isdir(source):
                shutil.copytree(source, target)
            elif os.path.isfile(source):
                os.makedirs(os.path.dirname(target), exist_ok=True)
                shutil.copy(source, target)

    @classmethod
    def tearDownClass(cls):
        shutil.rmtree(cls.clean)

    def setUp(self):
        self.root = tempfile.mkdtemp()
        shutil.copytree(self.clean, self.root, dirs_exist_ok=True)
        wm.ROOT = self.root

    def tearDown(self):
        wm.ROOT = REPO
        shutil.rmtree(self.root)

    def wire(self, form, **more):
        code, out = wm.wire("alice", form, **more)
        self.assertEqual(code, 0, "\n".join(out))
        return "\n".join(out)

    def cues(self, path):
        return [(c["kind"][2:-1], int(c.get("frame", 0)), int(c.get("scope", 0))) for c in wm.old_cues(wm.read(path))]

    def test_every_row_of_every_form_is_answered(self):
        for form in ALICE + EXAMPLES:
            text = self.wire(form, dry=True)
            _, rows = wm.check_form.parse(wm.check_form.forms(form)[0])
            total = sum(len(rows[lane]) for lane in "AECGFHPVMWTD")
            self.assertIn("(%d in all)" % total, text, form)
            self.assertNotIn("no rule reads", text, form)

    def test_dry_run_changes_nothing(self):
        before = snapshot(self.root)
        for form in ALICE + EXAMPLES:
            self.wire(form, dry=True)
        self.assertEqual(before, snapshot(self.root))
        self.assertFalse(os.path.exists(os.path.join(self.root, "pipeline")))

    def test_basic(self):
        moves = wm.read("content/moves/alice_basic.tres")
        text = self.wire(BASIC)
        found = dict((k, (f, s)) for k, f, s in self.cues(TIMELINE))
        self.assertEqual(found["number"], (0, 1))
        self.assertEqual(found["fx_schedule"], (-21, 0))
        self.assertEqual(found["camera_move"], (-21, 0))
        self.assertEqual(found["camera_shot"], (4, 2))
        self.assertNotIn("vfx", found)
        self.assertNotIn("tell", found)
        self.assertIn("contact_frame = 21\n", wm.read(TIMELINE))
        self.assertIn('preset = &"bolt_small"', wm.read(SCHEDULE))
        self.assertEqual(wm.dict_get(wm.read(SKIN), "move_swing_sounds", "alice_basic"), '&"swing"')
        self.assertEqual(wm.dict_get(wm.read(SKIN), "move_hit_sounds", "alice_basic"), '&"welt_basic_hit"')
        self.assertIn("clip_marks", text)
        self.assertEqual(moves, wm.read("content/moves/alice_basic.tres"))

    def test_only_this_moves_skin_lines_change(self):
        before = wm.read(SKIN).splitlines()
        self.wire(BASIC)
        changed = set(wm.read(SKIN).splitlines()) ^ set(before)
        self.assertTrue(changed)
        self.assertTrue(all("alice_basic" in line for line in changed), changed)

    def test_twice_changes_nothing_and_unwire_puts_back(self):
        before = snapshot(self.root)
        for form in ALICE:
            self.wire(form)
        once = snapshot(self.root)
        for form in ALICE:
            self.assertIn("CHANGED: nothing", self.wire(form))
        self.assertEqual(once, snapshot(self.root))
        for form in ALICE:
            self.wire(form, undo=True)
        self.assertEqual(before, snapshot(self.root))

    def test_move_without_files_is_made_and_unwired(self):
        os.remove(os.path.join(self.root, TIMELINE))
        skin = wm.read(SKIN)
        skin = re.sub(r'^\[ext_resource [^\n]* id="tl_basic"\]\n', "", skin, flags=re.M)
        skin = wm.dict_set(skin, "timelines", "alice_basic", None)
        wm.put(SKIN, skin)
        before = snapshot(self.root)
        self.wire(BASIC)
        self.assertEqual(wm.dict_get(wm.read(SKIN), "timelines", "alice_basic"), 'ExtResource("tl_basic")')
        self.wire(BASIC, undo=True)
        self.assertEqual(before, snapshot(self.root))

    def test_hit_count_warning_and_missing_names(self):
        text = self.wire(HEAVY)
        self.assertIn("alice_heavy.tres has 3", text)
        self.assertIn("Missing effects: blast, charge_gather, ground_slam", text)
        self.assertIn("bomb", text)

    def test_paths_end_at_home(self):
        self.wire(LIGHT)
        text = wm.read(TIMELINE.replace("basic", "light"))
        fighters = [cue for cue in text.split("[sub_resource") if 'kind = &"path"' in cue]  # props have paths too
        paths = [re.search(r"^path = PackedStringArray\((.*)\)$", cue, re.M).group(1) for cue in fighters]
        self.assertEqual(len(paths), 2)
        for path in paths:
            self.assertRegex(path.split(", ")[-1], r'^"\d+ home( \w+)?"$')

    def test_ultimate_writes_nothing(self):
        before = snapshot(self.root)
        text = self.wire([f for f in EXAMPLES if "Pounce" in f][0])
        self.assertIn("NOT WRITTEN", text)
        self.assertEqual(before, snapshot(self.root))

    def test_vanish_hides_and_shows(self):
        self.wire([f for f in EXAMPLES if "Vanish" in f][0])
        kinds = [k for k, _, _ in self.cues(TIMELINE.replace("basic", "heavy"))]
        self.assertEqual((kinds.count("hide"), kinds.count("show"), kinds.count("path")), (1, 1, 1))

    def test_face_and_props_once_the_game_knows_them(self):
        with open(os.path.join(self.root, "game/content_types/timeline_cue.gd"), "a") as f:
            f.write('\n# &"face" &"prop"\n')
        self.wire(BASIC)
        text = wm.read(TIMELINE)
        self.assertIn('name = &"half_smile"', text)
        self.assertIn('name = &"spark"\npath = PackedStringArray("-11.5 appear ', text)


if __name__ == "__main__":
    unittest.main()
