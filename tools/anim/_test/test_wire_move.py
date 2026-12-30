"""tools/anim/wire_move.py. Run: python3 -I tools/anim/_test/test_wire_move.py"""
import glob
import contextlib
import io
import json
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
          "content/presentation/fx_picks.tres", "content/presentation/body_cues.tres", "content/presentation/prop_cues.tres", "content/skins/alice_default.tres", "content/presentation/feedback.tres",
          "content/audio/audio.tres", "content/audio/sounds", "content/moves", "content/clip_marks/alice.tres", "game/content_types", "game/battle/cue_player.gd"]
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
            total = sum(len(rows[lane]) for lane in "AECGFHPVMWTDN")
            self.assertIn("(%d in all)" % total, text, form)
            self.assertNotIn("no rule reads", text, form)

    def form_with_v(self, effect):
        """The basic's form with the effect field of its first V row written anew."""
        with open(BASIC, encoding="utf-8") as f:
            text = f.read()
        row = next(x for x in text.splitlines() if x.startswith("V |"))
        fields = row.split("|")
        fields[2] = " %s " % effect
        path = os.path.join(self.root, os.path.basename(BASIC))
        wm.put(path, text.replace(row, "|".join(fields), 1))
        return path

    def test_an_unknown_size_is_not_guessed(self):
        for word in ("XXXL", "huge"):
            path = self.form_with_v("hit_burst light " + word)
            code, out = wm.wire("alice", path, dry=True)
            self.assertEqual(code, 1, word)
            self.assertIn("there is no size '%s'. Fix: one of: S, M, L, XL, XXL." % word, "\n".join(out))
            import move
            self.assertTrue(any("no size '%s'" % word in x for x in move.load_form("alice", path)[2]), word)

    def test_no_size_word_is_guessed_and_told(self):
        self.assertIn("size not given", self.wire(self.form_with_v("hit_burst light"), dry=True))

    def test_a_hand_edited_skin_line_is_what_unwire_brings_back(self):
        wm.put("skin.tres", 'sounds = {\n&"alice_basic": "first"\n}\n')
        save = lambda value: wm.save("alice", "basic", {}, "skin.tres", wm.dict_set(wm.read("skin.tres"), "sounds", "alice_basic", value), {"sounds": value})
        save('"wired"')
        wm.put("skin.tres", wm.read("skin.tres").replace('"wired"', '"by hand"'))
        with contextlib.redirect_stdout(io.StringIO()):
            save('"wired again"')
            save('"wired a third time"')    # nobody touched it since: the hand's line stays the one to bring back
        kept = json.loads(wm.read(wm.backup_dir("alice", "basic") + "/manifest.json"))["skin"]["sounds"]
        self.assertEqual(kept, {"before": '"by hand"', "older": ['"first"'], "wrote": '"wired a third time"'})

    def test_unwire_brings_a_hand_edited_timeline_line_back(self):
        self.not_wired_yet()
        wm.put(SKIN, wm.dict_set(wm.read(SKIN), "timelines", "alice_basic", 'ExtResource("tl_heavy")'))
        self.wire(BASIC)
        by_hand = 'ExtResource("tl_light")'
        wm.put(SKIN, wm.dict_set(wm.read(SKIN), "timelines", "alice_basic", by_hand))
        with contextlib.redirect_stdout(io.StringIO()) as said:
            self.wire(BASIC)
        self.assertIn(by_hand, said.getvalue())
        self.assertNotEqual(wm.dict_get(wm.read(SKIN), "timelines", "alice_basic"), by_hand)
        self.wire(BASIC, undo=True)
        self.assertEqual(wm.dict_get(wm.read(SKIN), "timelines", "alice_basic"), by_hand)

    def test_a_wired_move_plays_its_one_clip_once(self):
        for form, move in zip(ALICE, ("basic", "heavy", "light")):
            self.wire(form)
            path = "content/presentation/timelines/alice_%s.tres" % move
            with open(os.path.join(REPO, path), encoding="utf-8") as f:
                shipped = f.read()
            for text in (wm.read(path), shipped):
                self.assertEqual(len(re.findall(r"^one_clip = true$", text, re.M)), 1, move)

    def test_a_repeat_form_writes_only_the_repeat_files_and_lines_and_unwire_takes_only_them(self):
        form = os.path.join(REPO, "pipeline/alice/forms/Alice_Heavy_BigBomb.form.md")
        skin = wm.read(SKIN)
        for name in ("repeat_timelines", "repeat_move_anims"):    # the repo's skin may be wired already
            skin = wm.dict_set(skin, name, "alice_heavy", None)
        skin = re.sub(r'\[ext_resource [^\n]*alice_heavy_repeat\.tres"[^\n]*\n', "", skin)
        wm.put(SKIN, skin)
        self.wire(HEAVY)
        for path in glob.glob(os.path.join(self.root, "content/presentation/*/alice_heavy_repeat.tres")):
            os.remove(path)
        before = snapshot(self.root)
        self.wire(form)
        skin = wm.read(SKIN)
        self.assertEqual(wm.dict_get(skin, "repeat_move_anims", "alice_heavy"), '[&"custom/Alice_Heavy_BigBomb"]')
        self.assertTrue(wm.dict_get(skin, "repeat_timelines", "alice_heavy"))
        old = before[os.path.normpath(SKIN)].decode("utf-8")
        for name in ("move_anims", "timelines", "move_swing_sounds", "move_hit_sounds"):
            self.assertEqual(wm.dict_get(skin, name, "alice_heavy"), wm.dict_get(old, name, "alice_heavy"), name)
        changed = {p.replace(os.sep, "/") for p, data in snapshot(self.root).items() if before.get(p) != data}
        self.assertEqual(changed, {SKIN, "content/presentation/timelines/alice_heavy_repeat.tres",
                                   "content/presentation/fx_schedules/alice_heavy_repeat.tres"})
        self.assertIn('name = &"alice_heavy_repeat"', wm.read("content/presentation/timelines/alice_heavy_repeat.tres"))
        self.wire(form, undo=True)
        self.assertEqual(snapshot(self.root), before)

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
        self.assertEqual([f for k, f, _ in self.cues(TIMELINE) if k == "camera_move"], [-46, -6])    # her face, then behind the spark; no face after the hit
        self.assertEqual(found["camera_shot"], (6, 3))  # from the form's contact, also when the move has more hits
        self.assertIn('name = &"flight_follow"\npath = PackedStringArray("there 0")', wm.read(TIMELINE))
        self.assertNotIn("vfx", found)
        self.assertNotIn("tell", found)
        self.assertIn("contact_frame = 46\n", wm.read(TIMELINE))
        self.assertIn('preset = &"bolt_small"', wm.read(SCHEDULE))
        self.assertEqual(wm.dict_get(wm.read(SKIN), "move_swing_sounds", "alice_basic"), '&"swing"')
        self.assertEqual(wm.dict_get(wm.read(SKIN), "move_hit_sounds", "alice_basic"), '&"welt_basic_hit"')
        self.assertEqual(moves, wm.read("content/moves/alice_basic.tres"))

    def test_a_spoken_line_in_an_n_row_is_in_the_timeline_after_every_wire(self):
        form = os.path.join(self.root, "spoken.form.md")
        with open(LIGHT, encoding="utf-8") as f:
            text = re.sub(r"^N \|.*\n", "", f.read(), flags=re.M)
        with open(form, "w", encoding="utf-8") as f:
            f.write(text.replace("\nF |", "\nN | -112 | saber_vo_attack | two words\nF |", 1))
        path = "content/presentation/timelines/alice_light.tres"
        for _ in range(2):
            self.wire(form)
            spoken = [c for c in wm.old_cues(wm.read(path)) if "saber_vo_attack" in c.get("name", "")]
            self.assertEqual([(int(c["frame"]), int(c.get("scope", 0))) for c in spoken], [(-56, 0)])    # 30 a second, once a move
        self.assertIn("saber_vo_attack", wm.voice_sounds())
        self.assertNotIn("hit_heavy", wm.voice_sounds())

    def test_a_sound_that_is_not_in_the_library_is_reported(self):
        self.assertNotIn("WARN  the sound", self.wire(BASIC, dry=True))
        for path in ("content/audio/audio.tres", "content/audio/sounds/welt.tres"):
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

    def test_a_d_row_draws_and_breaks_the_blades(self):
        self.assertEqual(wm.blades_of(["-60>-20", "blades", "traced, grip to tip"], 90), ("trace", 20))
        self.assertEqual(wm.blades_of(["0>30", "left blade", "shatters on the shield"], 90), ("shatter_left", 15))
        self.assertEqual(wm.blades_of(["0>600", "right blade", "traced"], 90), ("trace_right", 90))
        self.assertIsNone(wm.blades_of(["0>30", "coat", "blown back"], 90))
        self.assertIsNone(wm.blades_of(["0>30", "blades", "swing"], 90))

    def test_d_rows_steer_the_big_weapon(self):
        rows = [["-48>-26", "shield", "coil"], ["-98>-90", "coat", "blown back"], ["-6>0", "shield", "bash in"], ["12>18", "shield", "free"]]
        told, begin, lines = wm.steering(rows, ["coil", "bash"])
        self.assertEqual((told, begin), ({0: "", 2: "", 3: ""}, -48))
        self.assertEqual(lines, ["11 coil", "21 coil linear", "24 bash in", "30 bash linear", "33 free"])    # it stays until the next row
        self.assertIn("not a hold", wm.steering([["0>8", "shield", "cole"], ["8>9", "shield", "free"]], ["coil"])[0][0])
        self.assertIn("free", wm.steering(rows[:1], ["coil"])[0][0])    # nobody may end with a steered weapon
        self.assertEqual(wm.steering([["0>8", "coat", "blown"]], ["coil"]), ({}, 0, []))

    def test_a_freeze_without_a_number_is_no_freeze(self):
        text = self.wire(BASIC)
        self.assertNotIn("impact at", text)
        path = os.path.join(self.root, "dash.form.md")
        with open(BASIC) as handle:
            lines = [re.sub(r"\| L1 \| 4 \|", "| L1 | - |", line) for line in handle]
        with open(path, "w") as handle:
            handle.writelines(lines)
        self.assertNotIn("frames = 0", self.wire(path) and wm.read(TIMELINE))

    def test_the_body_stands_when_the_last_foot_of_the_run_is_down(self):
        A = [{"verb": v, "a": a, "b": b} for v, a, b in (("run", -119, -41), ("step", -41, -29), ("gather", -29, -19), ("step", -19, -7))]
        self.assertEqual(wm.foot_lands(A), {-29: -35})    # a step from standing keeps its row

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

    def test_a_jolt_row_before_the_hit_still_shakes(self):
        more, _ = wm.surroundings(["-90>-40", "jolt", "strong", ""], ["fire"], 6)
        self.assertEqual((more["what"], more["frame"], more["frames"]), ("jolt", -45, 25))

    def test_only_an_ultimate_stops_the_world(self):
        more, said = wm.surroundings(["-150>30", "world stands still", ""], ["fire"], 6)
        self.assertIsNone(more)
        self.assertIn("only an ultimate", said)

    def test_the_time_stop_of_a_file_is_read_back_as_it_was_written(self):
        cues = wm.world_stop(-45, 15)
        text = wm.timeline_text("x", dict(cues=cues, beats=[], contact=0, gap=1), "")
        self.assertEqual(wm.kept_world_stop(text), cues)
        self.assertEqual(wm.kept_world_stop(""), [])

    def test_a_music_out_row_is_a_music_cue_over_its_frames(self):
        more, _ = wm.surroundings(["-300>0", "music out, fade=0.6, back=0.15", ""], ["fire"], 6)
        self.assertEqual(more, {"frame": -150, "what": "music", "name": "out", "frames": 150, "path": ["fade 0.6", "back 0.15"]})
        more, _ = wm.surroundings(["-60>0", "music out", ""], ["fire"], 6)
        self.assertNotIn("path", more)
        for bad in (["-60>0", "music out, gone=1"], ["-60>0", "music out, fade=soon"], ["0>0", "music out"]):
            self.assertIsNone(wm.surroundings(bad, ["fire"], 6)[0], bad)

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

    def test_a_creature_row_ends_in_its_clip(self):
        self.assertEqual(wm.split_clip("0.6 > 0 m", float), ("0.6 > 0 m", []))
        self.assertEqual(wm.split_clip("1.2 clip Ani_Skill01 hit 32 on 14", lambda f: f / 2), ("1.2 ", "clip Ani_Skill01 hit 32 on 7".split()))
        head, rows = wm.check_form.parse(wm.check_form.forms(BASIC)[0])
        rows["P"][-1] = ["0>80", "spark", "fade", "on_target", "1 clip Ani_Skill01 hit 32", "-"]
        plan = wm.build("alice", head["KIND"], head, rows, "")
        line = [c for c in plan["cues"] if c["kind"] == "prop"][-1]["path"][-1]
        self.assertEqual(line, "0>40 fade on_target 1 clip Ani_Skill01 hit 32")

    def test_the_companion_goes_hits_and_comes_home(self):
        head, rows = wm.check_form.parse(wm.check_form.forms(BASIC)[0])
        rows["K"] = [["-40>-8", "rush", "front_of_target", "0.9 clip Ani_Skill01 hit 32", "flies in"], ["-8>10", "stay", "front_of_target", "-", "hits"],
                     ["10>40", "go", "home", "-", "back"]]
        cues = lambda: [c for c in wm.build("alice", head["KIND"], head, rows, "")["cues"] if c["kind"] == "companion"]
        kinds = wm.known_kinds
        try:
            wm.known_kinds = lambda: set(kinds()) - {"companion"}
            self.assertEqual(cues(), [])
            wm.known_kinds = lambda: set(kinds()) | {"companion"}
            self.assertEqual([c["scope"] for c in cues()], [0])
            path = cues()[0]["path"]
        finally:
            wm.known_kinds = kinds
        self.assertEqual(path[0], "-20 rush front_of_target 0.9 clip Ani_Skill01 hit 32")
        self.assertEqual(path[1], "-4 stay front_of_target")
        self.assertRegex(path[2], r"^[\d.]+>[\d.]+ go home$")

    def test_a_heavy_hit_does_not_make_the_effects_bigger_than_the_form_says(self):
        self.wire(HEAVY)
        weights = re.findall(r'weight = &"(\w+)"', wm.read(SCHEDULE.replace("basic", "heavy")))
        self.assertTrue(weights)
        self.assertEqual(set(weights), {"light"})

    def test_no_swing_sound_and_an_n_row_swing(self):
        rows = {"C": [["0", "", "", "hit", "", "", "", "", "dull thud"]], "N": [["-7", "swing_heavy", "cuts the air"]]}
        name, said = wm.pick_swing(rows, "", "basic")
        self.assertEqual(name, "swing")
        self.assertIn("the N row plays swing_heavy at -7 as well", said)
        rows["C"][0][8] += "; no swing sound"
        self.assertIsNone(wm.pick_swing(rows, "", "basic")[0])

    def test_an_older_clips_saved_hit_times_never_win(self):
        wm.put(SKIN, wm.dict_set(wm.read(SKIN), "move_anims", "alice_light", '[&"custom/AliceCastTwin"]'))
        before = snapshot(self.root)
        code, out = wm.wire("alice", LIGHT)
        self.assertEqual(code, 1)
        self.assertIn("NOT WRITTEN", out[-1])
        self.assertIn("custom/AliceCastTwin", out[-1])
        self.assertEqual(before, snapshot(self.root))
        dry = self.wire(LIGHT, dry=True)    # before the first build this is normal, so no STOP and no WARN about it
        self.assertIn("DRY RUN: normal before the first", dry)
        for word in ("STOP", "NOT WRITTEN", "the game still plays"):
            self.assertNotIn(word, dry)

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
        self.assertEqual((kinds.count("hide"), kinds.count("show"), kinds.count("path")), (2, 2, 2))    # one way for the hero, one for the enemy who is pushed

    def entries(self, moment):
        return [(re.search(r'preset = &"(\w+)"', e)[1], (re.search(r'^at = "([^"]+)"', e, re.M) or [0, "contact"])[1], (re.search(r'^bone = &"(\w+)"', e, re.M) or [0, ""])[1])
                for e in wm.read(SCHEDULE.replace("basic", moment)).split("[sub_resource")[1:] if "preset =" in e]

    def test_two_hits_are_timed_from_the_first_and_wait_for_its_freeze(self):
        """Gintoki's kick is at -30 and his punch at 0. The game counts from the kick, and the kick's freeze of 2 comes in between."""
        self.wire([f for f in EXAMPLES if "KickAndSend" in f][0])
        path = TIMELINE.replace("basic", "heavy")
        text, cues = wm.read(path), self.cues(path)
        self.assertIn('name = &"run_side_launch"', text)    # the enemy is kicked up: a picture that holds both
        self.assertRegex(text, r'"15 up 1.8 away 0.1", "16 up 1.8 away 0.1"')    # he leaves when the freeze already holds him
        self.assertIn("contact_frame = 63", text)
        self.assertIn('"there 15", "release 78", "hit 80", "home 118"', text)     # the camera arrives at the punch: 63 before the kick + 15 + 2, and goes home when the punch's freeze of 7 is over
        self.assertIn('PackedStringArray("for 11.5"', text)
        self.assertIn("fallback_hit_gap_frames = 17\n", text)      # the game does not wait by itself: seen in a film of the light attack
        for cue in (("sfx", 0, 0), ("sfx", 17, 0), ("impact", 0, 2), ("hitstop", 0, 2), ("hitstop", 0, 3), ("path", 0, 3), ("react", 0, 3)):
            self.assertIn(cue, cues)
        fx = self.entries("heavy")
        for entry in (("hit_blunt", "contact", ""), ("hit_blunt", "contact+34", ""), ("hit_burst", "contact+34", ""), ("blade_trail", "contact-6", "LeftFoot")):
            self.assertIn(entry, fx)

    def test_a_hit_in_the_middle_waits_only_for_the_hits_before_it(self):
        self.wire([f for f in EXAMPLES if "VanishCut" in f and "Gintoki" in f][0])
        self.assertEqual([at for name, at, _ in self.entries("light") if name == "slash_arc"], ["contact", "contact+15", "contact+30"])
        self.assertIn(("glint", "contact-98", ""), self.entries("light"))    # flashes where the form says, not just before the hit
        self.assertIn("fallback_hit_gap_frames = 8\n", wm.read(TIMELINE.replace("basic", "light")))    # 0, 5+2, 11+2+2: the last hit never before the body
        out = self.wire(os.path.join(REPO, "tools/anim/_test/three_hits.form.md"))    # a heavy with 3 hits; the real one has 1 now
        self.assertRegex(out, r"WARN  the game spaces all hits of a move evenly: the number and flash of the hit at frame 12 come 8 frames before")
        fx = self.entries("heavy")
        for entry in (("ground_slam", "contact", ""), ("hit_blunt", "contact+28", ""), ("hit_burst", "contact+40", "")):
            self.assertIn(entry, fx)

    def test_a_first_hit_that_is_the_only_one_has_no_wait(self):
        clock = wm.hit_clock.Clock(wm.check_form.parse(wm.check_form.forms(BASIC)[0])[1], wm.check_form.LIST["lead"])
        self.assertEqual([clock.contact(f) for f in (-20, 0, 12)], ["contact-20", "contact", "contact+12"])

    def test_a_film_shows_the_body_late_by_every_freeze_also_the_last(self):
        path = [f for f in EXAMPLES if "VanishCut" in f and "Gintoki" in f][0]
        clock = wm.hit_clock.Clock(wm.check_form.parse(wm.check_form.forms(path)[0])[1], wm.check_form.LIST["lead"])
        self.assertEqual([clock.body_late(f) for f in (0, 1, 5, 6, 11, 12, 19)], [0, 2, 2, 4, 4, 8, 8])

    def test_a_place_nobody_knows_is_not_guessed(self):
        path = self.form_with_v("hit_burst light M on nose")
        code, out = wm.wire("alice", path, dry=True)
        self.assertEqual(code, 1)
        self.assertRegex("\n".join(out), r"there is no place 'nose'\. Fix: write `on` and one of: chest, .*R_foot")

    def test_warnings_say_what_the_skin_and_the_row_lack(self):
        wm.put(SKIN, re.sub(r"(?m)^(soot_meshes|hat_bones) = .*\n", "", wm.read(SKIN)))
        self.assertIn("soot_meshes", self.wire(os.path.join(REPO, "pipeline/alice/forms/Alice_Heavy_TooMuchPowder.form.md"), dry=True))
        self.assertIn("write `on hero` behind the size", self.wire([f for f in EXAMPLES if "WhiteDemon" in f][0], dry=True))

    def faces(self, path=TIMELINE):
        return [(int(c["frame"]), c["name"][2:-1], c.get("cut") == "true", c.get("look", '&""')[2:-1])
                for c in wm.old_cues(wm.read(path)) if c["kind"] == '&"face"']

    def with_rows(self, lane, *lines):
        """BASIC with its F or M rows swapped for these -> the form's path in the copy."""
        rows = wm.read(BASIC).split("\n")
        first = next(i for i, x in enumerate(rows) if x.startswith(lane + " |"))
        rows = [x for x in rows[:first] if not x.startswith(lane + " |")] + list(lines) + [x for x in rows[first:] if not x.startswith(lane + " |")]
        path = os.path.join(self.root, os.path.basename(BASIC))
        wm.put(path, "\n".join(rows))
        return path

    def test_a_face_on_a_camera_cut_is_there_at_once(self):
        self.wire(BASIC)
        first = self.faces()[0]
        camera = next(c for c in wm.old_cues(wm.read(TIMELINE)) if c["kind"] == '&"camera_move"')
        self.assertEqual((first[0], first[2]), (int(camera["frame"]), True))
        self.assertEqual([f[2] for f in self.faces()[1:]], [False] * (len(self.faces()) - 1))

    def test_a_face_near_a_cut_is_put_on_it_and_a_far_one_is_not(self):
        got = wm.face_cues([["-90>0", "smug", "up"], ["0>10", "oh", "up"]], wm.half, [-43, 3])
        self.assertEqual(got, [(-43, {"name": "smug", "cut": True}), (0, {"name": "oh"})])

    def test_a_travelling_camera_is_no_cut(self):
        self.wire(self.with_rows("M", "M | -93>-12 | face | push | still | from the front, her face", "M | 12>32 | neutral | return | smooth | battle view"))
        self.assertTrue(self.faces())
        self.assertFalse(any(f[2] for f in self.faces()))

    def test_every_eyes_word_has_its_look(self):
        want = dict(target="target", camera="camera", hand="down", down="down", prop="down", away="away", ahead="ahead", closed="", ally="", up="")
        self.assertEqual(set(want), set(wm.check_form.LANE["F"][1][2]))
        for word, look in want.items():
            self.assertEqual(wm.face_cues([["0>10", "smug", word]], wm.half, []), [(0, dict(name="smug", **({"look": look} if look else {})))])
            if look:
                self.assertIn('&"%s"' % look, wm.read("game/content_types/timeline_cue.gd"))

    def test_a_form_without_eyes_words_writes_no_look(self):
        rows = ["F | -93>-87 | neutral | closed | level", "F | -87>32 | smug | up | level"]
        self.wire(self.with_rows("F", *rows))
        text = wm.read(TIMELINE)
        self.assertNotIn("look = ", text)
        self.assertEqual(text.count("cut = true"), 1)

    def test_face_and_props_once_the_game_knows_them(self):
        with open(os.path.join(self.root, "game/content_types/timeline_cue.gd"), "a") as f:
            f.write('\n# &"face" &"prop"\n')
        self.wire(BASIC)
        text = wm.read(TIMELINE)
        self.assertIn('name = &"smug"', text)
        self.assertIn('name = &"spark"\npath = PackedStringArray("-28.5 appear ', text)


if __name__ == "__main__":
    unittest.main()
