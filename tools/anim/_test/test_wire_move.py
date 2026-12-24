"""tools/anim/wire_move.py. Run: python3 -I tools/anim/_test/test_wire_move.py"""
import glob
import os
import re
import shutil
import sys
import tempfile
import unittest
from unittest import mock

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
sys.path.insert(0, os.path.join(REPO, "tools", "anim"))
import wire_move as wm  # noqa: E402

NEEDED = ["content/presentation/timelines", "content/presentation/fx_schedules", "content/presentation/fx_presets",
          "content/presentation/fx_picks.tres", "content/presentation/body_cues.tres", "content/presentation/prop_cues.tres", "content/skins/alice_default.tres",
          "content/audio/audio.tres", "content/moves", "content/clip_marks/alice.tres", "game/content_types", "game/battle/cue_player.gd"]
ALICE = [os.path.join(REPO, n + ".form.md") for n in ("pipeline/alice/forms/Alice_Basic_TinySpark", "tools/anim/_test/forms/bomb_heavy", "pipeline/alice/forms/Alice_Light_PrototypeB")]    # the heavy is a fixed copy
EXAMPLES = [os.path.join(REPO, "docs/animation/examples/Pounce_Swipes_Launch_Punch.form.md")] + sorted(
    f for hero in ("gintoki", "phainon") for f in glob.glob(os.path.join(REPO, "pipeline", hero, "forms", "*.form.md")))
BASIC, HEAVY, LIGHT = ALICE
SKIN = "content/skins/alice_default.tres"
TIMELINE = "content/presentation/timelines/alice_basic.tres"
MARKS = "content/clip_marks/alice.tres"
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
        skin = wm.read(SKIN)    # as after `keep`: the skin plays each form's own clip
        for form in ALICE:
            head = wm.check_form.parse(wm.check_form.forms(form)[0])[0]
            skin = wm.dict_set(skin, "move_anims", "alice_" + head["KIND"], '[&"custom/%s"]' % head["MOVE"])
        wm.put(SKIN, skin)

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
        self.wire(BASIC)
        found = dict((k, (f, s)) for k, f, s in self.cues(TIMELINE))
        self.assertEqual(found["number"], (0, 1))
        self.assertEqual(found["fx_schedule"], (-46, 0))
        self.assertEqual([f for k, f, _ in self.cues(TIMELINE) if k == "camera_move"], [-46, -11])    # her face, then behind the spark; no face after the hit
        self.assertEqual(found["camera_shot"], (6, 3))  # from the form's contact, also when the move has more hits
        self.assertIn('name = &"flight_follow"\npath = PackedStringArray("there 9")', wm.read(TIMELINE))
        self.assertNotIn("vfx", found)
        self.assertNotIn("tell", found)
        self.assertIn("contact_frame = 46\n", wm.read(TIMELINE))
        self.assertIn('preset = &"bolt_small"', wm.read(SCHEDULE))
        self.assertEqual(wm.dict_get(wm.read(SKIN), "move_swing_sounds", "alice_basic"), '&"swing"')
        self.assertEqual(wm.dict_get(wm.read(SKIN), "move_hit_sounds", "alice_basic"), '&"welt_basic_hit"')
        self.assertEqual(moves, wm.read("content/moves/alice_basic.tres"))

    def test_a_sound_that_is_not_in_the_library_is_reported(self):
        self.assertNotIn("WARN  the sound", self.wire(BASIC, dry=True))
        path = "content/audio/audio.tres"
        wm.put(path, wm.read(path).replace('key = &"swing"', 'key = &"swing_old"').replace('key = &"welt_basic_hit"', 'key = &"gone"').replace('key = &"hit_light"', 'key = &"gone_too"'))
        said = self.wire(BASIC, dry=True)
        self.assertIn("WARN  the sound swing (skin, move_swing_sounds)", said)
        self.assertIn("WARN  the sound hit_light (skin, move_hit_sounds)", said)

    def test_heavy_writes_the_stage_cues(self):
        text = self.wire(HEAVY)
        missing = [x for x in text.splitlines() if "NOT IN THE GAME YET" in x]
        self.assertEqual(missing, [])
        cues = {}
        for c in wm.old_cues(wm.read("content/presentation/timelines/alice_heavy.tres")):
            cues.setdefault(c["kind"][2:-1], []).append(c)
        first = str(3)
        drawing = cues["impact"][0]
        self.assertEqual((len(cues["impact"]), int(drawing["frame"]), drawing["scope"], drawing["frames"]), (1, 0, first, "5"))
        self.assertEqual((cues["hitstop"][0]["scope"], cues["hitstop"][0]["frames"]), (first, "5"))
        self.assertEqual([int(cues[k][0]["frame"]) for k in ("sfx", "shake")], [5, 5])    # after the drawing
        light = cues["light"][0]
        self.assertEqual((light["name"], light["path"]), ('&"crimson"', 'PackedStringArray("in 2", "hold 2", "out 6")'))
        self.assertEqual([c["name"] for c in cues["gust"]], ['&"away"', '&"toward"'])
        braces = [c for c in cues["react"] if c["name"] == '&"brace"']
        self.assertEqual((len(braces), int(braces[0]["frame"])), (1, -23))
        self.assertEqual(cues["path"][0]["scope"], first)

    def test_a_freeze_without_a_number_is_no_freeze(self):
        text = self.wire(BASIC)
        self.assertNotIn("impact at", text)
        path = os.path.join(self.root, "dash.form.md")
        with open(BASIC) as handle:
            lines = [re.sub(r"\| L1 \| 4 \|", "| L1 | - |", line) for line in handle]
        with open(path, "w") as handle:
            handle.writelines(lines)
        self.assertNotIn("frames = 0", self.wire(path) and wm.read(TIMELINE))

    def test_notice_looks_at_the_thing_the_row_names(self):
        props = [["-90>-20", "alice_bomb", "appear", "hand", "0.2"], ["-60>0", "alice_card", "fly", "enemy", "1"]]
        self.assertEqual(wm.noticed(["-60>0", "notice", "looks up at the bomb"], props), "alice_bomb")
        self.assertEqual(wm.noticed(["-60>0", "notice", "looks up"], props), "")    # two things and no name: the hero
        self.assertEqual(wm.noticed(["-60>0", "notice", "looks up"], props[:1]), "alice_bomb")
        self.assertEqual(wm.noticed(["-60>0", "notice", "looks at the hero"], props[:1]), "")

    def test_soot_and_hat_are_gone_at_the_end_of_their_row(self):
        for part, what, name in (("soot", "on her cheeks", "soot"), ("hat", "sits crooked", "crooked_hat")):
            self.assertEqual(wm.worn_by(["40>160", part, what]), (name, ["in 2", "hold 46", "out 12"]))
        self.assertIsNone(wm.worn_by(["40>160", "hat brim, hair", "pushed back"]))

    def test_the_head_turns_to_the_player_only_in_a_face_shot(self):
        rows = {"M": [["0>46", "wide", "cut", "", ""], ["46>164", "face", "cut", "", "from the front"], ["164>192", "neutral", "return", "", ""]],
                "F": [["-20>76", "surprised", "target", ""], ["76>110", "neutral", "camera", ""], ["110>192", "innocent", "camera", ""]]}
        shots = [{"row": 0}, {"row": 1}]
        self.assertEqual(wm.looks_at_camera(rows, shots), [(76, 164)])
        rows["F"] = [["0>40", "half_smile", "camera", ""]]
        self.assertEqual(wm.looks_at_camera(rows, shots), [])

    def test_a_cut_on_the_hit_comes_a_frame_before_the_number(self):
        self.wire(os.path.join(REPO, "pipeline/alice/forms/Alice_Heavy_TooMuchPowder.form.md"))
        text = wm.read(TIMELINE.replace("basic", "heavy"))
        frames = {c.get("name", ""): int(c.get("frame", 0)) for c in wm.old_cues(text) if "camera_move" in c["kind"]}
        self.assertEqual(frames['&"blast_wide"'], -1)
        self.assertIn(("number", 0, 1), self.cues(TIMELINE.replace("basic", "heavy")))

    def test_a_jolt_row_shakes_the_arena(self):
        more, _ = wm.surroundings(["0>90", "jolt", "strong", ""], ["fire"], 6)
        self.assertEqual((more["what"], more["frame"], more["frames"], more["amount"]), ("jolt", 0, 39, 1.4))

    def not_wired_yet(self):
        """Alice's light as before its first wire: another swing sound, another camera at the end."""
        wm.put(SKIN, re.sub(r'(&"alice_light": &)"swing"', r'\1"welt_skill_swing"', wm.read(SKIN)))
        light = TIMELINE.replace("basic", "light")
        wm.put(light, wm.read(light).replace('name = &"idle"', 'name = &"attack_track"'))

    def test_only_this_moves_skin_lines_change(self):
        self.not_wired_yet()
        before = wm.read(SKIN).splitlines()
        self.wire(LIGHT)
        changed = set(wm.read(SKIN).splitlines()) ^ set(before)
        self.assertTrue(changed)
        self.assertTrue(all("alice_light" in line for line in changed), changed)

    def test_twice_changes_nothing_and_unwire_puts_back(self):
        self.not_wired_yet()
        before = snapshot(self.root)
        # a move the repo already plays from its form has nothing to put back
        fresh = [form for form in ALICE if "CHANGED: nothing" not in self.wire(form)]
        self.assertTrue(fresh)
        once = snapshot(self.root)
        for form in ALICE:
            self.assertIn("CHANGED: nothing", self.wire(form))
        self.assertEqual(once, snapshot(self.root))
        for form in fresh:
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
        with mock.patch.object(wm.plan_move, "preset", lambda text, thrown: (text.split()[0], False)):
            self.assertIn("Missing effects: blast, bolt_small", self.wire(HEAVY, dry=True))
        move = "content/moves/alice_heavy.tres"
        wm.put(move, re.sub(r"(?m)^hits = \d+", "hits = 3", wm.read(move)))
        text = self.wire(HEAVY)
        self.assertIn("alice_heavy.tres has 3", text)
        self.assertIn("bomb", text)

    def test_paths_end_at_home(self):
        self.wire(HEAVY)
        text = wm.read(TIMELINE.replace("basic", "heavy"))
        fighters = [cue for cue in text.split("[sub_resource") if 'kind = &"path"' in cue]  # props have paths too
        paths = [re.search(r"^path = PackedStringArray\((.*)\)$", cue, re.M).group(1) for cue in fighters]
        self.assertTrue(paths)
        for path in paths:
            self.assertRegex(path.split(", ")[-1], r'^"\d+ home( \w+)?"$')

    def test_a_light_with_three_hits_has_three_strengths_and_three_sounds(self):
        text = self.wire(LIGHT)
        self.assertNotIn("alice_light.tres has", text)    # as many hits as the move
        timeline = TIMELINE.replace("basic", "light")
        self.assertIn("fallback_hit_gap_frames = 7\n", wm.read(timeline))
        cues = {}
        for c in wm.old_cues(wm.read(timeline)):
            cues.setdefault(c["kind"][2:-1], []).append(c)
        each, last, first = "1", "2", "3"
        for kind in ("hitstop", "shake"):
            self.assertEqual([(c["scope"], c["tier"]) for c in cues[kind]], [(each, '&"light"'), (last, '&"heavy"')], kind)
        self.assertEqual([c["frames"] for c in cues["hitstop"]], ["2", "4"])
        self.assertEqual([c["scope"] for c in cues["number"]], [each])
        hits = [c for c in cues["sfx"] if c["scope"] in (last, first) and int(c["frame"]) >= 0]
        self.assertEqual(sorted((int(c["frame"]), c["scope"], "name" in c) for c in hits), [(0, last, False), (0, first, True), (7, first, True)])
        self.assertEqual(len({c["name"] for c in hits if "name" in c}), 2)    # each hit sounds different
        schedule = wm.read(SCHEDULE.replace("basic", "light"))
        for at in ("contact", "contact+14", "contact+28"):
            self.assertRegex(schedule, r'preset = &"hit_burst"\n(?:.*\n){3}at = "%s"\n' % re.escape(at))

    def test_a_props_last_line_ends_where_the_form_says_only_when_that_is_longer(self):
        def last_line(form, row):
            head, rows = wm.check_form.parse(wm.check_form.forms(form)[0])
            rows["P"][-1] = row
            plan = wm.build("alice", head["KIND"], head, rows, "")
            return [c for c in plan["cues"] if c["kind"] == "prop"][-1]["path"][-1]
        fade, burst = wm.prop_frames("fade"), wm.prop_frames("burst")
        self.assertGreater(fade, burst)
        row = lambda frames, verb: ["0>%d" % (frames * 2), "spark", verb, "on_target", "0.6 > 0 m", "-"]
        self.assertEqual(last_line(BASIC, row(fade + 2, "fade")), "0>%d fade on_target 0.6 0" % (fade + 2))
        self.assertEqual(last_line(BASIC, row(fade, "fade")), "0 fade on_target 0.6 0")
        self.assertEqual(last_line(BASIC, row(burst - 2, "burst")), "0 burst on_target 0.6 0")
        self.wire(LIGHT)
        self.assertIn('"19 fade on_target 0.60 0"', wm.read(TIMELINE.replace("basic", "light")))

    def test_a_heavy_hit_does_not_make_the_effects_bigger_than_the_form_says(self):
        self.wire(HEAVY)
        weights = re.findall(r'weight = &"(\w+)"', wm.read(SCHEDULE.replace("basic", "heavy")))
        self.assertTrue(weights)
        self.assertEqual(set(weights), {"light"})

    def test_an_older_clips_saved_hit_times_never_win(self):
        wm.put(SKIN, wm.dict_set(wm.read(SKIN), "move_anims", "alice_light", '[&"custom/AliceCastTwin"]'))
        before = snapshot(self.root)
        code, out = wm.wire("alice", LIGHT)
        self.assertEqual(code, 1)
        self.assertIn("NOT WRITTEN", out[-1])
        self.assertIn("custom/AliceCastTwin", out[-1])
        self.assertEqual(before, snapshot(self.root))
        self.assertIn("NOT WRITTEN", self.wire(LIGHT, dry=True))

    def test_saved_hit_times_of_the_forms_own_clip_are_taken_out_and_put_back(self):
        marks = wm.read(MARKS)
        last = re.search(r'\n("[^"]+": [^\n]*)\n\}', marks)[1]
        for line in ('marks = {\n"custom/Alice_Light_PrototypeB": PackedFloat32Array(9.0),\n', None):    # the first line, then the last
            wm.put(MARKS, marks.replace("marks = {\n", line) if line else marks.replace(last, last + ',\n"custom/Alice_Light_PrototypeB": PackedFloat32Array(9.0)'))
            before = snapshot(self.root)
            self.assertIn("are taken out", self.wire(LIGHT))
            self.assertEqual(wm.read(MARKS), marks)
            self.assertIn("CHANGED: nothing", self.wire(LIGHT))
            self.wire(LIGHT, undo=True)
            self.assertEqual(before, snapshot(self.root))

    def test_ultimate_writes_nothing(self):
        before = snapshot(self.root)
        text = self.wire([f for f in EXAMPLES if "Pounce" in f][0])
        self.assertIn("NOT WRITTEN", text)
        self.assertEqual(before, snapshot(self.root))

    def test_vanish_hides_and_shows(self):
        self.wire([f for f in EXAMPLES if "Vanish" in f][0])
        kinds = [k for k, _, _ in self.cues(TIMELINE.replace("basic", "light"))]
        self.assertEqual((kinds.count("hide"), kinds.count("show"), kinds.count("path")), (2, 2, 1))

    def test_face_and_props_once_the_game_knows_them(self):
        with open(os.path.join(self.root, "game/content_types/timeline_cue.gd"), "a") as f:
            f.write('\n# &"face" &"prop"\n')
        self.wire(BASIC)
        text = wm.read(TIMELINE)
        self.assertIn('name = &"half_smile"', text)
        self.assertIn('name = &"spark"\npath = PackedStringArray("-28.5 appear ', text)


if __name__ == "__main__":
    unittest.main()
