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
        self.assertTrue(faults(swap("S | -128>-92", "S | -120>-92")))

    def test_unknown_names_are_faults(self):
        for old, new in (("| CRANE@", "| SKYCAM@"), ("EXPO_OUT", "BOUNCY"), ("set storybook", "set storibook"), ("| welt_lattice_break", "| no_such_sound")):
            found = faults(swap(old, new))
            self.assertTrue(found, new)
            self.assertTrue(any(new.split("@")[0].split()[-1] in x for x in found), found)

    def test_a_new_thing_that_flashes_by_is_a_fault(self):
        for old, new, says in (
                ("P | -24>0 | seal | fly", "P | -10>0 | seal | fly", "falls too fast"),
                ("unfold -208>-168, idle -168>-30", "unfold -208>-60, idle -60>-30", "finished world"),
                ("shatter 2>72", "shatter 2>30", "breaks too fast"),
                ("P | -332>-312 | grimoire_grand", "P | -290>-270 | grimoire_grand", "last look"),
                ("V | -208>-184", "V | -230>-206", "hand is up"),
                ("P | -88>-54 | seal | grow", "P | -88>-80 | seal | grow", "forms in her hands")):
            found = faults(swap(old, new))
            self.assertTrue(any(says in x and "time to see" in x for x in found), (says, found))

    def test_a_hero_who_would_be_a_speck_is_a_fault(self):
        found = faults(ult.Card("alice", CARD, re.sub(r"PAST_ENEMIES@167 \| still", "PAST_ENEMIES@167 | still, size=0.2", TEXT)))
        self.assertTrue(any("speck" in x for x in found), found)

    def test_every_fault_says_how_to_fix_it(self):
        with contextlib.redirect_stdout(io.StringIO()) as said:
            for x in ult.check(swap("| CRANE@", "| SKYCAM@")):
                print(x)
        self.assertIn("CRANE", said.getvalue())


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

    def test_dry_run_writes_nothing(self):
        before = snapshot(self.root)
        self.assertIn("WOULD CHANGE", quiet(ult.do_wire, ult.Card("alice", CARD), True)[1])
        self.assertEqual(before, snapshot(self.root))

    def test_a_card_with_faults_is_not_wired(self):
        with self.assertRaises(ult.Stop):
            quiet(ult.do_wire, swap("| CRANE@", "| SKYCAM@"), False)

    def test_the_moves_numbers_are_not_touched(self):
        path = "content/moves/alice_ultimate.tres"
        before = snapshot(self.root)[path]
        quiet(ult.do_wire, ult.Card("alice", CARD), False)
        self.assertEqual(before, snapshot(self.root)[path])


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
        self.assertIsNone(watch_ult.burnt([self.row(2)]))
        limits = watch_ult.W
        good = watch_ult.burnt([self.row(2, skin=picture(skin, skin))])
        self.assertTrue(good[0] <= limits["burnt_share"] and good[1] >= limits["own_colour"])
        self.assertGreater(watch_ult.burnt([self.row(2, skin=picture(white, skin))])[0], limits["burnt_share"])
        self.assertLess(watch_ult.burnt([self.row(2, skin=picture(orange, orange))])[1], limits["own_colour"])

    def test_the_card_says_what_must_be_seen(self):
        asked = [x[0] for x in watch_ult.shown(ult.Card("alice", CARD))]
        self.assertIn("the seal (hover)", asked)
        self.assertIn("her hands (toss)", asked)
        self.assertFalse([x for x in asked if "grimoire" in x])


if __name__ == "__main__":
    unittest.main()
