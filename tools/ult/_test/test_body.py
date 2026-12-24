"""tools/ult/body.py, without Godot. Run: python3 -I tools/ult/_test/test_body.py"""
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
sys.path[:0] = [os.path.join(REPO, "tools", "ult"), os.path.join(REPO, "tools", "anim")]
import body  # noqa: E402
import find_clip as fc  # noqa: E402
import move  # noqa: E402
import ult  # noqa: E402
import wire_move as wm  # noqa: E402

ALICE = os.path.join(REPO, "pipeline/alice/forms/Alice_Ultimate_StorybookRewrite.form.md")
GINTOKI = os.path.join(REPO, "pipeline/gintoki/forms/Gintoki_Ultimate_WhiteDemon.form.md")
SKIN = "content/skins/gintoki_default.tres"


def plan(cid, path, old="", new=""):
    """The body's plan of a card, with one change in the card -> (parts, files, table)"""
    with open(path, encoding="utf-8") as f:
        text = f.read()
    assert old in text, old
    card = ult.Card(cid, path, text.replace(old, new, 1))
    with tempfile.TemporaryDirectory() as folder:
        copy = os.path.join(folder, card.name + ".form.md")
        with open(copy, "w", encoding="utf-8") as f:
            f.write(ult.body_card(card))
        head, rows, _ = move.load_form(cid, copy, True)
    files, table, _ = body.planned(card, head, rows)
    main = next(t for p, t in files.items() if p.endswith(".move.json"))
    return json.loads(main)["parts"], files, table


def quiet(work, *args, **words):
    with contextlib.redirect_stdout(io.StringIO()) as said:
        code = work(*args, **words)
    return code, said.getvalue()


class Plan(unittest.TestCase):
    def test_alice_comes_out_close_to_the_body_made_by_hand(self):
        parts, files, _ = plan("alice", ALICE)
        with open(os.path.join(REPO, "pipeline/alice/recipes/Alice_Ultimate_StorybookRewrite.move.json"), encoding="utf-8") as f:
            hand = json.load(f)["parts"]
        self.assertEqual([(p["clip"], p.get("arms")) for p in parts], [(p["clip"], p.get("arms")) for p in hand])
        long = lambda ps: sum((p["to"] - p.get("from", 0)) / p.get("speed", 1) + p.get("hold", 0) for p in ps)
        self.assertAlmostEqual(long(parts), long(hand), delta=0.6)
        arms = [p for p in files if "_arms" in p]
        self.assertEqual(len(arms), 3)
        for path in arms:
            with open(os.path.join(REPO, path), encoding="utf-8") as f:
                self.assertEqual(json.loads(files[path]), json.load(f), path)

    def test_a_floating_row_without_a_pose_stops(self):
        with open(ALICE, encoding="utf-8") as f:
            row = next(x for x in f if re.match(r"A \|[^|]*\| *cast *\| both_hands", x))
        with self.assertRaisesRegex(body.Decide, "no pose for this row"):
            plan("alice", ALICE, row, row.replace("cast", "gesture"))

    def test_the_clip_a_row_names_plays_even_before_the_hero_has_it(self):
        made, names = fc.own_clips("gintoki")
        lost = {n for n in names if n.startswith(("Shared_aml_minion02", "Shared_ual2"))}
        with mock.patch.object(fc, "own_clips", lambda cid: ({k: v for k, v in made.items() if v[0] not in lost}, names - lost)):
            for old, new in (("", ""), ("ual2/Sword_Regular_Combo", "Shared_ual2_Sword_Regular_Combo")):
                parts, files, _ = plan("gintoki", GINTOKI, old, new)
                played = [p["clip"] for p in parts]
                self.assertIn("imported/Shared_ual2_Sword_Regular_Combo", played)
                self.assertIn("imported/Shared_aml_minion02_Ani_Skill02", played)
                self.assertEqual(sorted(body.to_fetch("gintoki", files)), ["aml_minion02/Ani_Skill02", "ual2/Sword_Regular_Combo"])

    def test_a_clip_in_no_list_stops(self):
        with self.assertRaisesRegex(body.Decide, "no list knows"):
            plan("gintoki", GINTOKI, "ual2/Sword_Regular_Combo", "ual2/Sword_Nothing")

    def test_the_sword_changes_hands_on_the_games_clock(self):
        parts, _, table = plan("gintoki", GINTOKI)
        held = [p["weapons"]["bokuto"] for p in parts]
        self.assertEqual(sorted(set(held)), ["hip", "right_hand"])
        first = held.index("right_hand")
        self.assertTrue(table[first][0].startswith("draw"), table[first])
        self.assertEqual(held[-1], "hip")


class Files(unittest.TestCase):
    """What is written, in a copy of the few files it touches."""
    def setUp(self):
        self.root = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, self.root)
        os.makedirs(os.path.join(self.root, "content/skins"))
        shutil.copy(os.path.join(REPO, SKIN), os.path.join(self.root, SKIN))
        self.card = ult.Card("gintoki", GINTOKI)
        self.path = "pipeline/gintoki/recipes/%s.move.json" % self.card.name
        for place in (wm, body, fc):
            patch = mock.patch.object(place, "ROOT", self.root)
            patch.start()
            self.addCleanup(patch.stop)

    def text(self, to):
        return json.dumps({"parts": [{"clip": "imported/Mix_Idle", "to": to}]})

    def test_a_change_by_hand_stays_until_the_card_changes(self):
        body.store(self.card, {self.path: self.text(1)}, False)
        wm.put(self.path, self.text(2))
        self.assertIn("KEPT", body.store(self.card, {self.path: self.text(1)}, False)[0])
        self.assertEqual(wm.read(self.path), self.text(2))
        body.store(self.card, {self.path: self.text(3)}, False)
        self.assertEqual(wm.read(self.path), self.text(3))
        kept = os.listdir(os.path.join(self.root, "pipeline/gintoki/work/before_plan"))
        self.assertEqual(len(kept), 1)

    def test_a_join_file_made_by_hand_is_only_replaced_when_asked(self):
        wm.put(self.path, self.text(2))
        self.assertIn("KEPT", body.store(self.card, {self.path: self.text(1)}, False)[0])
        self.assertEqual(wm.read(self.path), self.text(2))
        body.store(self.card, {self.path: self.text(1)}, True)
        self.assertEqual(wm.read(self.path), self.text(1))

    def test_unwire_takes_the_skin_line_out_again(self):
        before = wm.dict_get(wm.read(SKIN), "move_anims", "gintoki_ultimate")
        value = '[&"custom/%s"]' % self.card.name
        if before == value:
            self.skipTest("the ultimate is built, nothing to add")
        clean = wm.read(SKIN)
        self.assertTrue(body.in_skin(self.card))
        self.assertEqual(wm.dict_get(wm.read(SKIN), "move_anims", "gintoki_ultimate"), value)
        self.assertFalse(body.in_skin(self.card))
        quiet(wm.unwire, "gintoki", "ultimate")
        self.assertEqual(wm.read(SKIN), clean)


class Command(unittest.TestCase):
    def test_a_dry_run_builds_nothing(self):
        no = mock.Mock(side_effect=AssertionError("a dry run must not build"))
        with mock.patch.multiple(move, do_try=no, do_keep=no, do_bring=no), mock.patch.multiple(body, store=no, in_skin=no):
            code, said = quiet(ult.main, ["gintoki", "body", "--dry-run"])
        self.assertEqual(code, 0)
        self.assertIn("PASS  dry run", said)

    def test_a_memory_shortage_has_its_own_code(self):
        with mock.patch.object(body, "body", side_effect=move.WaitMemory("4000 MB free")):
            code, said = quiet(ult.main, ["gintoki", "body"])
        self.assertEqual(code, 3)
        self.assertIn("WAIT memory", said)

    def test_a_decision_is_one_stop_line(self):
        with mock.patch.object(body, "body", side_effect=body.Decide("this. Fix: that")):
            code, said = quiet(ult.main, ["gintoki", "body"])
        self.assertEqual((code, said), (1, "STOP  body: this. Fix: that.\n"))


if __name__ == "__main__":
    unittest.main()
