"""The flurry: very fast hits that the form marks with `FLURRY: first>last`. Run: python3 -I tools/anim/_test/test_flurry.py"""
import os
import re
import shutil
import sys
import tempfile
import unittest

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
sys.path.insert(0, os.path.join(REPO, "tools", "anim"))
import check_form  # noqa: E402
import wire_move as wm  # noqa: E402

FORM = os.path.join(REPO, "pipeline/jotaro/forms/Jotaro_Heavy_OraOraOra.form.md")
TEXT = check_form.forms(FORM)[0]
LINE = "FLURRY: -48>-12\n"


def fails(text):
    return [x for x in check_form.check(text) if x.startswith("FAIL")]


def swap(old, new):
    assert old in TEXT, old
    return TEXT.replace(old, new, 1)


class Check(unittest.TestCase):
    def test_the_marked_flurry_passes_without_the_one_big_hit_warning(self):
        self.assertEqual(fails(TEXT), [])
        self.assertFalse([x for x in check_form.check(TEXT) if "heavy is one big hit" in x])

    def test_without_the_word_every_quick_hit_needs_its_ten_frames(self):
        found = fails(swap(LINE, ""))
        self.assertEqual(len(found), 9)
        self.assertTrue(all("(10 frames)" in x for x in found))

    def test_what_the_word_does_not_allow(self):
        for old, new, words in (("KIND: heavy", "KIND: basic", "only for"),
                                (LINE, "FLURRY: -48>-14\n", "must stand on"),
                                (LINE, "FLURRY: -20>-12\n", "4 or more"),
                                (LINE, "FLURRY: quick\n", "written")):
            self.assertTrue(any(words in x for x in fails(swap(old, new))), words)

    def test_the_flurry_needs_a_stop_and_a_stronger_last_hit(self):
        rows = check_form.parse(TEXT)[1]
        head = {"KIND": "heavy", "FLURRY": "-48>-12"}
        main = rows["C"][-1]
        for field, value, words in ((5, "L1", "stronger"), (0, "-6", "one hit only")):
            was, main[field] = main[field], value
            self.assertTrue(any(words in x for x in check_form.flurry(head, rows)[1]), words)
            main[field] = was
        rows["C"][0][6] = "-"
        self.assertTrue(any("no freeze" in x for x in check_form.flurry(head, rows)[1]))
        rows["C"][0][6] = "0"
        late = [list(r) for r in rows["C"][:-1]]
        for r in late:
            r[0] = str(int(r[0]) + 8)
        found = check_form.flurry(dict(head, FLURRY="-40>-4"), dict(rows, C=late + [main]))
        self.assertEqual(found[0], set())
        self.assertTrue(any("frames of stop" in x for x in found[1]))


class Wire(unittest.TestCase):
    def test_no_freeze_in_the_run_and_each_hit_keeps_its_own_time(self):
        head, rows = check_form.parse(TEXT)
        plan = wm.build("jotaro", "heavy", head, rows, "")
        stops = [c for c in plan["cues"] if c["kind"] in ("hitstop", "shake")]
        self.assertEqual(sorted((c["kind"], c["frame"], c["scope"]) for c in stops), [("hitstop", 0, 2), ("shake", 0, 2), ("shake", 0, 3)])
        self.assertEqual(plan["marks"][:2], [1.6, (100 / 60)])
        self.assertEqual(len(plan["marks"]), 11)
        self.assertAlmostEqual(plan["marks"][-1] - plan["marks"][-2], 12 / 60)

    def test_a_form_without_it_saves_no_times(self):
        head, rows = check_form.parse(swap(LINE, ""))
        self.assertEqual(wm.build("jotaro", "heavy", head, rows, "")["marks"], [])

    def test_the_times_go_into_the_marks_file_once(self):
        root, was = tempfile.mkdtemp(), wm.ROOT
        self.addCleanup(shutil.rmtree, root)
        self.addCleanup(setattr, wm, "ROOT", was)
        for start in (None, 'x\nmarks = {\n"a": PackedFloat32Array(1.0, 2.0),\n"b": PackedFloat32Array(0.5)\n}\nextra_hit_gap = 0.12\n', "x\nmarks = {}\n"):
            made = wm.with_hit_times("jotaro", start, "Ora", [1.6, 100 / 60])
            self.assertEqual(made.count('"custom/Ora": PackedFloat32Array(1.6, 1.667)'), 1, made)
            wm.ROOT = root
            wm.put("content/clip_marks/jotaro.tres", made)
            stripped = wm.old_hit_times("jotaro", "jotaro_heavy", "Ora", "")[1]
            self.assertEqual(wm.with_hit_times("jotaro", stripped, "Ora", [1.6, 100 / 60]), made)
            if start and '"a"' in start:
                self.assertIn('"b": PackedFloat32Array(0.5),\n"custom/Ora"', made)
                self.assertIn("extra_hit_gap = 0.12", made)


if __name__ == "__main__":
    unittest.main()
