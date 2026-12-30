"""tools/ult/ult.py and watch_ult.py. Run: python3 -I tools/ult/_test/test_ult.py"""
import base64
import contextlib
import io
import os
import re
import shutil
import sys
import tempfile
import unittest
from unittest import mock

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
sys.path[:0] = [os.path.join(REPO, "tools", "ult"), os.path.join(REPO, "tools", "anim")]
import ult  # noqa: E402
import watch_ult  # noqa: E402
import wire_move as wm  # noqa: E402

CARD = os.path.join(REPO, "pipeline/alice/forms/Alice_Ultimate_StorybookRewrite.form.md")
SKIN = "content/skins/alice_default.tres"
TEXT = open(CARD, encoding="utf-8").read()


def swap(old, new, count=1):
    assert old in TEXT, old
    return ult.Card("alice", CARD, TEXT.replace(old, new, count))


def faults(card):
    return [x for x in ult.check(card) if x.startswith("FAIL")]


def quiet(work, *args):
    with contextlib.redirect_stdout(io.StringIO()) as said:
        code = work(*args)
    return code, said.getvalue()


def snapshot(root):
    out = {}
    for folder, _, files in os.walk(os.path.join(root, "content")):
        for f in files:
            with open(os.path.join(folder, f), "rb") as handle:
                out[os.path.relpath(os.path.join(folder, f), root)] = handle.read()
    return out


class CardCheck(unittest.TestCase):
    def test_the_example_card_has_no_fault(self):
        self.assertEqual(faults(ult.Card("alice", CARD)), [])

    def test_a_gap_between_shots_is_a_fault(self):
        self.assertTrue(faults(swap("S | -288>-232", "S | -280>-232")))

    def test_a_throw_farther_than_the_game_allows_is_a_fault(self):
        self.assertTrue(any("along the floor" in x for x in faults(swap("8.7 m left", "14 m left"))))

    def test_unknown_names_are_faults(self):
        for old, new in (("| LOW_BEHIND@25", "| SKYCAM@25"), ("SET:whole", "SET:nowhere"), ("set storybook", "set storibook"), ("| welt_lattice_break", "| no_such_sound")):
            found = faults(swap(old, new))
            self.assertTrue(found, new)
            self.assertTrue(any(re.split("[@:]", new)[new.startswith("SET")].split()[-1] in x for x in found), found)

    def test_a_new_thing_that_flashes_by_is_a_fault(self):
        for old, new, says in (
                ("held -58>-40, fall -40>0", "held -58>-10, fall -10>0", "falls too fast"),
                ("held -58>-40, fall -40>0", "held -58>-50, fall -50>0", "silence"),
                ("charge -150>-58, held -58>-40", "charge -90>-58, held -58>-40", "charge is too short"),
                ("tear 8>28, blast 28>106", "tear 8>28, blast 28>60", "breaks too fast"),
                ("P | -506>-486 | grimoire_grand", "P | -470>-450 | grimoire_grand", "last look"),
                ("V | -396>-380", "V | -426>-410", "hand is up"),
                ("P | -128>-98 | seal | grow", "P | -128>-120 | seal | grow", "forms in her hands"),
                ("SET:whole | travel, stand=44", "SET:whole | travel, stand=20", "whole world")):
            found = faults(swap(old, new))
            self.assertTrue(any(says in x and "time to see" in x for x in found), (says, found))

    def test_a_hero_who_would_be_a_speck_is_a_fault(self):
        found = faults(swap("LOW_BEHIND@25 | still, size=0.3", "LOW_BEHIND@25 | still, size=0.05"))
        self.assertTrue(any("speck" in x for x in found), found)

    def test_every_fault_says_how_to_fix_it(self):
        with contextlib.redirect_stdout(io.StringIO()) as said:
            for x in ult.check(swap("| FACE@160", "| SKYCAM@160")):
                print(x)
        self.assertIn("LOW_BEHIND", said.getvalue())

    def test_a_detail_of_the_world_needs_time(self):
        card = swap("S | -344>-288", "S | -344>-320")
        card = ult.Card("alice", CARD, card.text.replace("S | -288>-232", "S | -320>-232"))
        self.assertTrue(any("being built is seen too short" in x for x in faults(card)))

    def test_she_smiles_after_the_name_card(self):
        self.assertTrue(any("name card" in x for x in faults(swap("F | -510>-474 | half_smile", "F | -510>-474 | grin"))))

    def test_after_a_charge_comes_silence_and_then_force_in_steps(self):
        self.assertTrue(any("no silence" in x for x in faults(swap("charge -150>-58, held -58>-40", "charge -150>-40"))))
        self.assertTrue(any("in the silence" in x for x in faults(swap("N | -62 |", "N | -50 |"))))
        self.assertFalse(any("in the silence" in x for x in faults(swap("N | -62 | layer_lattice_suck", "N | -50 | saber_vo_attack"))))    # one spoken word may stand there
        self.assertTrue(any("steps" in x for x in faults(swap("press 0>8, tear 8>28, blast 28>106", "press 0>8, blast 8>106"))))

    def test_a_part_of_the_set_can_be_the_thing_that_hits(self):
        self.assertTrue(any("no P row brings" in x for x in faults(swap("held -58>-40, fall -40>0", "held -58>0"))))

    def test_enemies_do_not_stand_on_the_thing_that_fell_on_them(self):
        found = faults(swap("E | 0>28 | crushed", "E | 0>28 | jolt"))
        self.assertTrue(any("stand unharmed" in x for x in found), found)
        found = faults(swap("E | 28>68 | fly", "E | 28>68 | stand"))
        self.assertTrue(any("just stand there again" in x for x in found), found)
        found = faults(swap("E | 0>28 | crushed", "E | -40>28 | crushed"))
        self.assertTrue(any("nothing hits them" in x for x in found), found)


class HeroSet(unittest.TestCase):
    def test_a_heros_version_of_a_shared_set_has_the_states_and_cameras_of_the_shared_one(self):
        scene = ult.exists_any(ult.SETS, "shirou", "unlimited_blade_works")
        self.assertIn("shirou_", scene)
        self.assertEqual(sorted(ult.states_of(scene)), ["close", "idle", "open"])
        self.assertEqual(ult.views_of(scene), ["hero", "horizon", "wide"])


class Crushed(unittest.TestCase):
    def test_they_are_gone_under_it_and_come_out_flying_and_tumbling(self):
        plan = ult.build(ult.Card("alice", CARD))
        away = [(c["frame"], c["kind"]) for c in plan["cues"] if c.get("who") == 0 and c["kind"] in ("hide", "show") and 0 <= c["frame"] <= 20]
        self.assertEqual(away, [(ult.TABLE["hit"]["covered"] // 2, "hide"), (14, "show")])
        path = next(c["path"] for c in plan["cues"] if c["kind"] == "path" and c["who"] == 0)
        self.assertIn("right 8.7 spin 2 fall", " ".join(path))     # they face the hero: their right is the picture's left
        self.assertNotIn("spin", path[-1])


class Clock(unittest.TestCase):
    def test_slow_motion_shortens_the_games_time(self):
        g = ult.game_clock({"T": [["-26>-2", "0.2"]]})
        self.assertEqual(g(0), 0)
        self.assertEqual(g(40), 40)
        self.assertAlmostEqual(g(-2), -2)
        self.assertAlmostEqual(g(-26), -6)
        self.assertAlmostEqual(g(-246), -226)

    def test_the_body_card_is_on_the_games_clock(self):
        card = ult.Card("alice", CARD)
        text, first = ult.body_card(card), ult.ends(card.rows["A"][0][0])[0]
        self.assertIn("A | %d>" % ult.game_clock(card.rows)(first), text)
        self.assertNotRegex(text, r"(?m)^[SBXN] \|")


class Companion(unittest.TestCase):
    """The stand's lines (K) of Jotaro's ultimate card. Nothing is written."""
    PATH = os.path.join(REPO, "pipeline/jotaro/forms/Jotaro_Ultimate_TheWorld.form.md")

    def card(self, old="", new=""):
        text = ult.check_form.forms(self.PATH)[0]
        assert old in text, old
        return ult.Card("jotaro", self.PATH, text.replace(old, new, 1))

    def test_the_card_passes_and_its_lines_are_read(self):
        self.assertEqual(faults(self.card()), [])
        self.assertIn("K | -300>-240", ult.body_card(self.card()))

    def test_the_companion_must_be_at_the_enemy_for_every_blow_and_come_home(self):
        for old, new, words in (("| -58>-54   | stay | front_of_target |", "| -58>-54   | stay | home |", "C -56"),
                                ("| -6>40     | stay | front_of_target |", "| -6>40     | stay | home |", "C 0"),
                                ("FLURRY: -56>-32", "FLURRY: -56>-30", "FLURRY")):
            self.assertTrue(any(words in x for x in faults(self.card(old, new))), words)

    def hits(self, count):
        return mock.patch.object(ult, "move_hits", lambda cid: count)

    def test_wire_writes_the_companion_cue_and_says_when_its_blows_do_no_damage(self):
        with self.hits(2):
            plan = ult.build(self.card())
        cue, = [c for c in plan["cues"] if c["kind"] == "companion"]
        self.assertEqual(len(cue["path"]), len(self.card().rows["K"]))
        self.assertEqual(cue["path"][0], "-150 stay home")
        self.assertEqual(cue["path"][2], "-65 go front_of_target 1.0")
        self.assertTrue(cue["path"][-1].startswith("33>60 stay home"))
        self.assertEqual(sum(c["kind"] == "sfx" and c.get("name") == "hit_light" for c in plan["cues"]), 8)
        self.assertTrue(any("needs `hits = 9`" in n for n in plan["notes"]))

    def test_nine_blows_that_count_start_at_the_first_one(self):
        with self.hits(9):
            plan = ult.build(self.card())
        self.assertEqual((plan["contact"], plan["gap"]), (112, 5))      # -300>-76, and 76 frames of 60 in eight steps
        cue, = [c for c in plan["cues"] if c["kind"] == "companion"]
        self.assertIn("hit 8 on 0 x4", cue["path"][4])
        self.assertIn("hit 8 on 38 x2.5", next(p for p in cue["path"] if "x2.5" in p))      # the main one
        self.assertFalse(any("needs `hits" in n for n in plan["notes"]))

    def test_the_world_stands_still_from_the_first_to_the_last_frame_of_its_row(self):
        for count, start, end in ((2, -75, 15), (9, -37, 13)):      # nine: counted from the first blow, and the last counts 2 frames late
            with self.hits(count):
                plan = ult.build(self.card())
            stops = [c for c in plan["cues"] if c["kind"] == "world_stop"]
            self.assertEqual([(c["name"], c["frame"], c["scope"]) for c in stops], [("start", start, ult.MOVE), ("end", end, ult.LAST)])
            self.assertFalse(any(c["kind"] == "dim" for c in plan["cues"]), "the colour goes with the time, no light goes down")
        text = wm.timeline_text("x", plan, "")
        self.assertEqual(text.count("holds_hits = true"), 1)

    def test_a_card_without_the_row_keeps_the_time_stop_of_the_file(self):
        row = next(x for x in self.card().text.splitlines() if x.startswith("W | -150>30 | world stands still"))
        old = wm.timeline_text("x", dict(cues=wm.world_stop(-45, 15), beats=[], contact=0, gap=1), "").replace("fps = 30", "fps = 60")
        written = {}
        real = wm.read
        with self.hits(2), mock.patch.object(wm, "read", lambda p: old if p.endswith("timelines/jotaro_ultimate.tres") else real(p)), \
                mock.patch.object(ult, "write", lambda files, dry: written.update(files) or list(files)):
            quiet(ult.do_wire, self.card(row + "\n", ""), True)
        kept = [c for c in wm.old_cues(written["content/presentation/timelines/jotaro_ultimate.tres"]) if "world_stop" in c["kind"]]
        self.assertEqual([(c["name"], c["frame"], c["scope"], c.get("holds_hits")) for c in kept],
                         [('&"start"', "-22", "0", "true"), ('&"end"', "8", "2", None)])


class Camera(unittest.TestCase):
    def setUp(self):
        card = ult.Card("alice", CARD)
        self.shots = [ult.read_shot(r) for r in card.rows["S"]]
        self.keys = ult.camera_keys(self.shots, ult.game_clock(card.rows))

    def test_a_cut_is_two_keys_on_one_frame_and_runs_on_is_not(self):
        frames = [k["frame"] for k in self.keys]
        self.assertEqual(frames, sorted(frames))
        twice = sum(frames.count(f) == 2 for f in set(frames))
        self.assertEqual(twice, sum(s["start"] == "cut" for s in self.shots[1:] if not s["game"]))

    def test_a_view_of_the_set_has_a_from_and_a_to_and_can_stand(self):
        shot = next(s for s in self.shots if s["view"] == "castle")
        self.assertEqual(ult.standing(shot), 14)
        text = ult.camera_text(self.keys, "")
        self.assertIn('set_view = &"castle_from"', text)
        self.assertIn('set_view = &"castle_to"', text)

    def test_a_push_can_say_how_big_and_how_high_it_ends(self):
        shot = ult.read_shot(["0>40", "cut", "HALF@160", "push, size=0.5 height=1.6 look_height=1.4 end=1.3 end_height=1.2", "0", "middle", "not seen", "-"])
        a, b = ult.camera_key(shot, False), ult.camera_key(shot, True)
        far = lambda k: (k["back"] ** 2 + k["side"] ** 2) ** 0.5
        self.assertGreater(far(a), 2 * far(b))
        self.assertAlmostEqual(b["height"], 1.2)
        self.assertAlmostEqual(a["height"] - a["look_height"], b["height"] - b["look_height"], 3)

    def test_yaw_180_stands_in_front_of_the_face(self):
        shot = dict(self.shots[0], yaw=180)
        key = ult.camera_key(shot, False)
        self.assertAlmostEqual(key["side"], 0, 2)
        self.assertLess(key["back"], 0)

    def test_left_moves_the_hero_off_the_middle(self):
        shot = dict(self.shots[0], hero={"left"})
        self.assertLess(ult.screen_place(shot)[0], 0)
        self.assertIn("screen_place", ult.camera_key(shot, False))


class Wire(unittest.TestCase):
    """On a copy of content/, never on the real one."""
    @classmethod
    def setUpClass(cls):
        """One copy for all tests, as before the ultimate was ever wired."""
        cls.clean, was = tempfile.mkdtemp(), (wm.ROOT, ult.ROOT)
        for path in ("content", "game/content_types", "game/battle"):
            shutil.copytree(os.path.join(REPO, path), os.path.join(cls.clean, path))
        os.makedirs(os.path.join(cls.clean, "assets/characters/alice"))
        shutil.copy(os.path.join(REPO, "assets/characters/alice/alice_anims.res"), os.path.join(cls.clean, "assets/characters/alice"))
        wm.ROOT = ult.ROOT = cls.clean
        text = wm.read(SKIN)
        for name, value in (("timelines", None), ("move_hit_sounds", '&"hit_heavy"'), ("move_anims", '[&"custom/AliceCastGrand"]')):
            text = wm.dict_set(text, name, "alice_ultimate", value)
        text = re.sub(r'(?m)^(\[ext_resource .* id="(tl_ultimate|ult_takeover)"\]|ultimate_takeover = .*)\n', "", text)
        wm.put(SKIN, text)
        camera = "content/presentation/camera/moves/alice_ult.tres"
        wm.put(ult.RIG, ult.rig_without(wm.read(ult.RIG), "alice_ult", camera))
        for path in (camera, "content/presentation/timelines/alice_ultimate.tres", "content/presentation/fx_schedules/alice_ultimate.tres"):
            if wm.exists(path):
                os.remove(os.path.join(cls.clean, path))
        wm.ROOT, ult.ROOT = was

    @classmethod
    def tearDownClass(cls):
        shutil.rmtree(cls.clean)

    def setUp(self):
        self.root, self.was = tempfile.mkdtemp(), (wm.ROOT, ult.ROOT)
        shutil.copytree(self.clean, self.root, dirs_exist_ok=True)
        wm.ROOT = ult.ROOT = self.root

    def tearDown(self):
        wm.ROOT, ult.ROOT = self.was
        shutil.rmtree(self.root)

    def test_a_muffled_sound_a_jolt_before_the_hit_and_the_music_out(self):
        card = swap("N | -510 |", "W | -90>-40 | jolt | strong\nW | -300>0 | music out, fade=0.6, back=0.15\nN | -6 | hit_heavy | muffled, the first impact\nN | -510 |")
        self.assertEqual(faults(card), [])
        cues = ult.build(card)["cues"]
        made = {c["kind"]: c for c in reversed(cues) if c["kind"] in ("jolt", "music")}        # the first of each
        self.assertLess(made["jolt"]["frame"], 0)
        self.assertEqual((made["music"]["name"], made["music"]["scope"], made["music"]["path"]), ("out", ult.MOVE, ["fade 0.6", "back 0.15"]))
        self.assertEqual(made["music"]["frame"] + made["music"]["frames"], 0)
        self.assertEqual([c["name"] for c in cues if c["kind"] == "sfx" and c.get("muffled")], ["hit_heavy"])

    def test_wire_twice_changes_nothing_and_unwire_puts_back(self):
        before = snapshot(self.root)
        card = ult.Card("alice", CARD)
        self.assertEqual(quiet(ult.do_wire, card, False)[0], 0)
        wired = snapshot(self.root)
        self.assertNotEqual(before[SKIN], wired[SKIN])
        code, said = quiet(ult.do_wire, card, False)
        self.assertIn("nothing changed", said)
        self.assertEqual(wired, snapshot(self.root))
        self.assertEqual(quiet(ult.do_unwire, "alice", False)[0], 0)
        after = snapshot(self.root)
        self.assertEqual([p for p in sorted(set(before) | set(after)) if before.get(p) != after.get(p)], [])

    def test_a_new_hero_gets_her_own_dark_from_the_example(self):
        look, made = ult.takeover_files("newhero")
        self.assertEqual(sorted(made), ["content/lighting/newhero_ultimate.tres", look])
        self.assertIn("rim_on_surfaces = 0.0", made["content/lighting/newhero_ultimate.tres"])
        self.assertIn("newhero_ultimate.tres", made[look])
        self.assertNotIn("alice", made[look])
        self.assertEqual(ult.takeover_files("alice")[1], {})

    def test_effects_start_at_their_frame_and_end_behind_a_cut(self):
        quiet(ult.do_wire, ult.Card("alice", CARD), False)
        with open(os.path.join(self.root, "content/presentation/fx_schedules/alice_ultimate.tres"), encoding="utf-8") as f:
            blast = f.read().split('preset = &"mega_blast"')[1].split("[")[0]
        self.assertIn('at = "contact+28"', blast)
        self.assertIn("most_frames = 60", blast)

    def test_an_effect_can_be_put_somewhere_else(self):
        row = "V | 28>88 | mega_blast, crimson, XXL |"
        quiet(ult.do_wire, swap(row, "V | 28>88 | mega_blast, crimson, XXL, on hero at 1,0.5,-2 |"), False)
        with open(os.path.join(self.root, "content/presentation/fx_schedules/alice_ultimate.tres"), encoding="utf-8") as f:
            blast = f.read().split('preset = &"mega_blast"')[1].split("[")[0]
        self.assertIn('on = &"hero"\noffset = Vector3(1, 0.5, -2)', blast)

    def test_the_drawing_is_off_unless_the_main_hit_asks_for_it(self):
        path = os.path.join(self.root, "content/presentation/timelines/alice_ultimate.tres")
        for card, off in ((ult.Card("alice", CARD), 0), (swap("IMPACT_DRAWING for a moment, then ", ""), 1)):
            quiet(ult.do_wire, card, False)
            with open(path, encoding="utf-8") as f:
                self.assertEqual(f.read().count("\nno_impact_drawing = true\n"), off)

    def test_looks_at_one_thing_become_one_long_look(self):
        quiet(ult.do_wire, ult.Card("alice", CARD), False)
        with open(os.path.join(self.root, "content/presentation/timelines/alice_ultimate.tres"), encoding="utf-8") as f:
            self.assertEqual(f.read().count('name = &"Seal"'), 1)

    def test_dry_run_writes_nothing(self):
        before = snapshot(self.root)
        self.assertIn("WOULD CHANGE", quiet(ult.do_wire, ult.Card("alice", CARD), True)[1])
        self.assertEqual(before, snapshot(self.root))

    def test_a_card_with_faults_is_not_wired(self):
        with self.assertRaises(ult.Stop):
            quiet(ult.do_wire, swap("| FACE@160", "| SKYCAM@160"), False)

    def test_the_moves_numbers_are_not_touched(self):
        path = "content/moves/alice_ultimate.tres"
        before = snapshot(self.root)[path]
        quiet(ult.do_wire, ult.Card("alice", CARD), False)
        self.assertEqual(before, snapshot(self.root)[path])


class Blow(unittest.TestCase):
    def rows(self, moved=0.0, hidden=False, far=4.0):
        camera = {"at": [0, 1.6, 0], "right": [1, 0, 0], "up": [0, 1, 0], "back": [0, 0, 1], "fov": 64.0}
        row = lambda y, gone: dict(camera=camera, enemies=[{"hidden": gone, "bones": {"Head": [0, y, -far], "Hips": [0, y, -far]}}])
        return [row(1.6, False)] * 5 + [row(1.6 - moved, hidden)] * 28 + [row(1.6, False)] * 40

    def ask(self, lit, **more):
        return {x[0]: x[1] for x in watch_ult.after_the_hit(ult.Card("alice", CARD), self.rows(**more), lit, 5, 1.95, 16 / 9)}

    def test_an_enemy_left_standing_and_a_calm_picture_are_told(self):
        said = self.ask([[.1] * 144] * 45)
        self.assertFalse(said["the blow reaches the enemies"] or said["the picture answers the blow"])

    def test_buried_or_moved_enemies_and_a_moving_picture_are_right(self):
        lit = [[.1] * 144] * 15 + [[.1] * 60 + [.3] * 84] * 30
        self.assertTrue(all(self.ask(lit, hidden=True).values()))
        self.assertTrue(all(self.ask(lit, moved=.5).values()))

    def test_a_thrown_enemy_that_is_a_speck_is_told(self):
        lit = [[.1] * 144] * 73
        self.assertTrue(self.ask(lit, hidden=True)["the throw can be seen"])
        self.assertFalse(self.ask(lit, hidden=True, far=9.0)["the throw can be seen"])
        self.assertFalse(self.ask(lit, hidden=True, far=-4.0)["the throw can be seen"])     # behind the camera

    def test_a_dark_wide_picture_is_told_and_a_charge_may_be_darker(self):
        card = ult.Card("alice", CARD)
        shots = [ult.read_shot(r) for r in card.rows["S"]]
        said = {x[0].split("(")[1].split(">")[0]: x[1] for x in watch_ult.clear_pictures(card, shots, [[.06] * 144] * 660, -510)}
        self.assertFalse(said["-232"])   # the whole book
        self.assertTrue(said["-58"])     # the silence before the fall


class DarkStage(unittest.TestCase):
    def test_a_wide_shot_under_stage_dark_may_be_darker_not_black(self):
        card = ult.Card("gintoki", GINTOKI)
        shots = [ult.read_shot(r) for r in card.rows["S"]]
        ok = lambda light: {x[0].split(" (")[0]: x[1] for x in watch_ult.clear_pictures(card, shots, [[light] * 144] * 470, shots[0]["a"])}
        self.assertEqual(sorted(ok(0.06)), ["shot 4", "shot 6"])
        self.assertTrue(ok(0.06)["shot 6"])       # the card's `stage dark, black and cold blue`
        self.assertFalse(ok(0.02)["shot 6"])
        card.rows["W"] = [[w[0], w[1].replace("cold blue", "slate")] for w in card.rows["W"]]
        self.assertFalse(ok(0.06)["shot 6"])      # any other dark keeps the higher limit


class Sizes(unittest.TestCase):
    def card(self, word):
        row = next(x for x in TEXT.splitlines() if re.match(r"V \|", x))
        fields = row.split(" | ")
        words = [w for w in fields[2].split() if not re.fullmatch(r"X*[SML]", w)]
        fields[2] = " ".join(words + [word])
        return swap(row, " | ".join(fields))

    def test_the_biggest_size_is_not_made_medium(self):
        self.assertIn("XXL", [e["size"] for e in ult.build(self.card("XXL"))["entries"]])

    def test_an_unknown_size_is_a_fault_that_names_the_sizes(self):
        for word in ("XXXL", "XS", "xl"):
            found = [x for x in faults(self.card(word)) if "no size '%s'" % word in x]
            self.assertTrue(found and "XXL" in found[0], word)

    def test_an_unknown_palette_is_a_fault_that_names_the_palettes(self):
        found = [x for x in faults(self.card("purple")) if "no palette 'purple'" in x]
        self.assertTrue(found and "crimson" in found[0])

    def test_a_direction_up_left_is_kept(self):
        self.assertIn("up_left", [e["direction"] for e in ult.build(self.card("up_left"))["entries"]])


class DarkThatStartsLater(unittest.TestCase):
    """Gintoki's light goes out in the second shot"""
    def setUp(self):
        self.path = os.path.join(REPO, "pipeline/gintoki/forms/Gintoki_Ultimate_WhiteDemon.form.md")
        with open(self.path, encoding="utf-8") as f:
            self.text = f.read()

    def card(self, old="", new=""):
        self.assertIn(old, self.text)
        return ult.Card("gintoki", self.path, self.text.replace(old, new, 1) if old else self.text)

    def test_the_bars_are_gone_from_the_first_frame_until_the_dark_takes_over(self):
        cues = ult.build(self.card())["cues"]
        bars = [c for c in cues if c["kind"] in ("hud", "takeover")]
        self.assertEqual([c.get("name", c["kind"]) for c in bars], ["hide", "show", "takeover"])
        self.assertEqual(bars[0]["frame"], cues[0]["frame"])
        self.assertEqual(bars[1]["frame"], bars[2]["frame"])
        # the opening plays all of these before the blow: one behind frame 0 would hold the blow back
        self.assertTrue(all(c["scope"] == ult.MOVE and c["frame"] < 0 for c in bars))

    def test_a_dark_from_the_first_frame_needs_no_extra_cue(self):
        self.assertEqual([c for c in ult.build(swap("", ""))["cues"] if c["kind"] == "hud"], [])

    def test_without_a_dark_the_takeover_brings_the_bars_back(self):
        card = ult.Card("alice", CARD, "\n".join(x for x in TEXT.splitlines() if not (x.startswith("W |") and "stage dark" in x)))
        cues = ult.build(card)["cues"]
        self.assertEqual([c for c in cues if c["kind"] in ("hud", "duck")], [])
        opening = [c for c in cues if c["kind"] in ("takeover", "lights_up")]
        self.assertEqual([(c["kind"], c["scope"], c["frame"]) for c in opening], [(k, ult.MOVE, cues[0]["frame"]) for k in ("takeover", "lights_up")])

    def test_an_edge_light_nobody_knows(self):
        self.assertEqual(faults(self.card()), [])
        self.assertTrue(any("no edge light 'pink'" in x for x in faults(self.card("rim=white", "rim=pink"))))

    def test_from_head_over_a_height_counted_from_the_floor(self):
        self.assertTrue(any("above the head" in x for x in faults(self.card("HALF@150 | still", "HALF@150 | still, from_head"))))

    def test_a_freeze_would_leave_the_hero_behind_at_the_next_cut(self):
        said = faults(self.card("| L4 | 0 |", "| L4 | 16 |"))
        self.assertEqual(len(said), 1)
        self.assertIn("write freeze 0", said[0])

    def test_a_fall_too_fast_without_the_slow_motion(self):
        said = faults(self.card("G | -38  | 10.0 | 11.5 | 0.0 | 2.8", "G | -38  | 10.0 | 11.5 | 0.0 | 3.2"))
        self.assertEqual(len(said), 1)
        self.assertIn("G -38>-4, without the slow motion", said[0])

    def test_the_words_change_the_light_and_nothing_else(self):
        light = "key_color = Color(1, 1, 1, 1)\nkey_energy = 0.1\nsky_energy = 0.1\nrim_color = Color(1, 0.5, 0.2, 1)\nrim_energy = 3.0\n"
        self.assertEqual(ult.dark_look("stage dark", light), light)
        self.assertEqual(ult.dark_look("stage dark, brightness=2 rim=blue", light), "key_color = Color(1, 1, 1, 1)\nkey_energy = 0.2\nsky_energy = 0.1\nrim_color = Color(0.4, 0.65, 1, 1)\nrim_energy = 3.0\n")
        self.assertIn("key_color = Color(%s, 1)\nkey_energy = 0.1\n" % ult.COLD_KEY, ult.dark_look("stage dark, black and cold blue", light))


class PartOfTheFilm(unittest.TestCase):
    def test_crushed_and_left_lying_asks_no_question_about_a_throw(self):
        card = ult.Card("alice", CARD, re.sub(r"(?m)^(E \|[^|]*\| )(fly|launch|tumble) ", r"\1lie ", TEXT))
        self.assertTrue([r for r in card.rows["E"] if r[1] == "crushed"])
        said = [x[0] for x in watch_ult.after_the_hit(card, Blow().rows(hidden=True), [[.1] * 144] * 73, 5, 1.95, 16 / 9)]
        self.assertNotIn("the throw can be seen", said)

    def watched(self, some, red_ok=True):
        card = ult.Card("alice", CARD)
        said = [("safe for eyes: flashes", True, "", ""), ("safe for eyes: strong red", red_ok, "", ""), ("no errors in the game", True, "", "")]
        with mock.patch.object(watch_ult, "answers", return_value=said), mock.patch.object(watch_ult, "capture", return_value={"rows": []}), \
                mock.patch.object(watch_ult.move, "check_memory"):
            return quiet(watch_ult.watch, card, None, some)

    def test_some_shots_say_so_and_answer_nothing_about_flashes(self):
        code, said = self.watched("4,3")
        self.assertEqual(code, 0)
        self.assertIn("PASS for shots 3,4 only, film everything once at the end", said)
        self.assertNotIn("every answer", said)
        self.assertNotIn("yes  safe for eyes", said)
        self.assertIn("safe for eyes: flashes (not asked: only a whole film can tell)", said)

    def test_red_that_was_seen_in_some_shots_is_still_told(self):
        self.assertEqual(self.watched("3", red_ok=False)[0], 1)

    def test_a_whole_film_answers_everything(self):
        said = self.watched(None)[1]
        self.assertIn("yes  safe for eyes: flashes", said)
        self.assertIn("PASS  every answer is yes", said)


class Flashes(unittest.TestCase):
    def film(self, *values):
        return [[v] * 144 for v in values]

    def test_dark_light_dark_is_one_pair(self):
        self.assertEqual(len(watch_ult.flashes(self.film(0, 0, 1, 1, 0, 0))), 2)

    def test_a_steady_or_dim_picture_never_counts(self):
        self.assertEqual(watch_ult.flashes(self.film(.5, .5, .55, .5, .45, .5)), [])

    def test_a_small_spot_never_counts(self):
        dark = [0] * 144
        self.assertEqual(watch_ult.flashes([dark, [1] * 20 + [0] * 124, dark]), [])

    def test_the_worst_second_is_counted(self):
        self.assertEqual(watch_ult.most_in([0, 10, 20, 90], 60), 3)

    def test_where_ok(self):
        self.assertTrue(watch_ult.where_ok({"left"}, (-0.5, 0)))
        self.assertFalse(watch_ult.where_ok({"left"}, (0.5, 0)))
        self.assertFalse(watch_ult.where_ok({"middle"}, None))


def picture(*dots):
    return base64.b64encode(bytes(round(255 * c) for dot in dots for c in dot)).decode()


class Seen(unittest.TestCase):
    """A camera 10 m in front of a body, looking straight at it."""
    ROW = {"camera": {"at": [0, 1, 10], "right": [1, 0, 0], "up": [0, 1, 0], "back": [0, 0, 1], "fov": 53.13}}

    def row(self, tall, **more):
        return dict(self.ROW, hero={"hidden": False, "all": [[0, 0, 0], [0, tall, 0]], "bones": {"LeftHand": [0, 1, 0], "RightHand": [0, 1, 0]}}, things=[], **more)

    def test_how_much_of_the_picture_a_body_and_a_thing_fill(self):
        see = lambda row, at: watch_ult.on_screen(row["camera"], at, 16 / 9)
        self.assertAlmostEqual(watch_ult.body_share(self.row(2), see), 0.2, 2)
        self.assertAlmostEqual(watch_ult.size_seen(self.row(2), [0, 1, 0], 1.0), 0.1, 2)

    def test_a_white_face_is_burnt_and_an_orange_one_lost_its_colour(self):
        skin, white, orange = (.9, .75, .7), (1, 1, .97), (.9, .6, .3)
        turned = lambda way: watch_ult.faces_us([dict(self.row(2), hero=dict(self.row(2)["hero"], face=way, feet=[0, 0, 0]))], {"aspect": 16 / 9, "hero_height": 1.7})
        eye = self.row(2)["camera"]["at"]
        self.assertEqual(turned([eye[0], 0, eye[2]])[0], 1)
        self.assertEqual(turned([-eye[0], 0, -eye[2]])[0], 0)
        self.assertIsNone(watch_ult.faces_us([self.row(2)], {"aspect": 16 / 9, "hero_height": 1.7}))
        self.assertIsNone(watch_ult.burnt([self.row(2)]))
        limits = watch_ult.W
        good = watch_ult.burnt([self.row(2, skin=picture(skin, skin))])
        self.assertTrue(good[0] <= limits["burnt_share"] and good[1] >= limits["own_colour"])
        self.assertGreater(watch_ult.burnt([self.row(2, skin=picture(white, skin))])[0], limits["burnt_share"])
        self.assertLess(watch_ult.burnt([self.row(2, skin=picture(orange, orange))])[1], limits["own_colour"])

    def test_the_card_says_what_must_be_seen(self):
        asked = [x[0] for x in watch_ult.shown(ult.Card("alice", CARD))]
        self.assertTrue([x for x in asked if x.startswith("the seal")], asked)
        self.assertFalse([x for x in asked if "grimoire" in x])


GINTOKI = os.path.join(REPO, "pipeline/gintoki/forms/Gintoki_Ultimate_WhiteDemon.form.md")


class FilmForTheReader(unittest.TestCase):
    def setUp(self):
        self.card = ult.Card("gintoki", GINTOKI)
        self.shots = [ult.read_shot(r) for r in self.card.rows["S"]]

    def test_every_shot_says_what_to_look_for(self):
        found = [("shot 1 (-308>-238 HALF): x", True, "", ""), ("shot 2 (-238>-186 FACE): y", False, "", ""), ("the hit", True, "", "")]
        out = watch_ult.report(self.card, found)
        self.assertEqual(len(out), 3)
        self.assertIn("the hit", out[-1])
        said = [watch_ult.look_for(self.card, self.shots, i) for i in range(1, len(self.shots) + 1)]
        self.assertTrue(said[0].startswith("bored"), said[0])
        self.assertTrue(said[0].endswith("light: normal; set: none"), said[0])
        self.assertIn("light: dark; set: none", said[1])
        self.assertIn("light: normal", said[6])
        self.assertIn("set: pages_plain (burst, snow)", "\n".join(said))

    def test_every_shot_and_the_blow_get_a_picture_of_their_own(self):
        first = self.shots[0]["a"]
        picked = sorted(watch_ult.with_blow(watch_ult.stills(self.shots, first), self.shots, first))
        out = watch_ult.pages(self.card, self.shots, [x[1] for x in picked], "w/Card")
        self.assertEqual([x["out"] for x in out], ["w/Card_shot%d.png" % i for i in range(1, 9)] + ["w/Card_blow.png"])
        for x in out:
            self.assertEqual(len(x["stills"]), 3, x["name"])
            self.assertTrue(x["head"][1].startswith("LOOK FOR: "), x["head"])
        self.assertEqual([picked[n][1] for n in out[-1]["stills"]], ["the blow"] * 3)
        self.assertIn("black-and-white drawing", out[-1]["about"])

    def test_the_tool_names_the_result_of_a_whole_film_only(self):
        for ok, some, word in ((True, None, "RESULT  built\n"), (False, None, "RESULT  built, watch NOT PASSED\n"), (True, "3", None)):
            found = [("no errors in the game", ok, "", "")]
            with mock.patch.object(watch_ult, "answers", return_value=found), mock.patch.object(watch_ult, "capture", return_value={"rows": [], "errors": []}), \
                    mock.patch.object(watch_ult.move, "check_memory"), mock.patch.object(watch_ult.ult.wm, "exists", return_value=True), \
                    mock.patch.object(watch_ult.ult.wm, "read", return_value="content/presentation/timelines/gintoki_ultimate.tres"):
                said = quiet(watch_ult.watch, self.card, None, some)[1] + "\n"
            self.assertIn("PICTURE shot 3: ", said)
            if word:
                self.assertIn(word, said)
            else:
                self.assertNotIn("RESULT", said)

    def test_the_sheet_shows_the_blow(self):
        first = self.shots[0]["a"]
        with_it = watch_ult.with_blow([], self.shots, first)
        self.assertEqual([x[1] for x in with_it], ["the blow"] * 3)
        self.assertEqual(watch_ult.with_blow([], self.shots, first, [6]), with_it)
        self.assertEqual(watch_ult.with_blow([], self.shots, first, [3, 4]), [])


if __name__ == "__main__":
    unittest.main()
