#!/usr/bin/env python3
"""tools/voice/voice.py: reading the list of lines, sorting takes, writing content/. Run: python3 tools/voice/_test/test_voice.py"""
import os
import re
import sys
import tempfile
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
sys.dont_write_bytecode = True
import voice

REPO = voice.REPO


def content(path):
    return open(os.path.join(REPO, path), encoding="utf-8").read()


def listed(text):
    with tempfile.NamedTemporaryFile("w", suffix=".md", delete=False, encoding="utf-8") as f:
        f.write(text)
    try:
        return voice.read_lines(f.name)
    finally:
        os.unlink(f.name)


class Lines(unittest.TestCase):
    def setUp(self):
        self.text = content("pipeline/alice/voice/lines.md")

    def test_alices_list_is_clean(self):
        self.assertEqual(listed(self.text)[1], [])

    def test_the_language_row_reaches_every_take(self):
        text = re.sub(r"^V \| language \|.*\n", "", self.text, flags=re.M)
        rows, faults = listed(text + "\nV | language | Japanese\n")
        self.assertEqual(faults, [])
        self.assertIn("V | language is English or Japanese", listed(text + "\nV | language | Elvish\n")[1])
        self.assertEqual(rows["V"]["language"], ["Japanese"])

    def test_a_line_with_an_unknown_sound_or_mood_is_a_fault(self):
        faults = "\n".join(listed(self.text + "\nL | alice_x | alice_vo_nothing | sleepy | Yawn. | 0.2-1 | Yawn.\n")[1])
        self.assertIn("no K row for alice_vo_nothing", faults)
        self.assertIn("no R row for the mood sleepy", faults)

    def test_a_short_row_and_a_sound_nobody_speaks_are_faults(self):
        faults = "\n".join(listed(self.text + "\nL | alice_y | alice_vo_die\nK | alice_vo_new | hurt_sound | 0 | 1 | 1 | 0\n")[1])
        self.assertIn("6 cells", faults)
        self.assertIn("alice_vo_new: no L row speaks it", faults)

    def test_a_take_with_wrong_words_never_wins(self):
        good = dict(words_ok=True, like_pct=5, seconds=0.5, mos=2.0, sure=0.2)
        bad = dict(words_ok=False, like_pct=99, seconds=0.5, mos=4.5, sure=1.0)
        self.assertGreater(voice.score(good, "0.2-0.8"), voice.score(bad, "0.2-0.8"))
        self.assertLess(voice.score(dict(good, seconds=1.4), "0.2-0.8"), 0)


SOUNDS = "content/audio/sounds/alice.tres"


class Wire(unittest.TestCase):
    def setUp(self):
        self.h = voice.Hero("alice")
        self.files = self.h.rows["L"]

    def twice(self, path, fix):
        old = content(path)
        new = fix(old)
        self.assertEqual(fix(new), new, "writing it a second time changed it")
        return old, new

    def test_sounds_are_written_once_and_the_others_stay(self):
        old, new = self.twice(SOUNDS, lambda t: voice.wire_sounds(self.h, t, self.files))
        for key in self.h.rows["K"]:
            self.assertEqual(new.count('key = &"%s"' % key), 1)
            self.assertEqual(new.count('SubResource("vo_%s")' % key), 1)
        rest = re.findall(r'^key = &"(?!alice_vo_)(.*)"', old, re.M)
        self.assertEqual(re.findall(r'^key = &"(?!alice_vo_)(.*)"', new, re.M), rest)

    def test_a_sound_that_left_the_list_goes(self):
        text = voice.wire_sounds(self.h, content(SOUNDS), self.files)
        del self.h.rows["K"]["alice_vo_die"]
        text = voice.wire_sounds(self.h, text, self.files)
        self.assertNotIn("alice_vo_die", text)
        self.assertIn('SubResource("vo_%s")' % next(iter(self.h.rows["K"])), text)

    def test_subtitles_have_the_words(self):
        _, new = self.twice("content/audio/subtitles/alice.tres", lambda t: voice.wire_subtitles(self.h, t, self.files))
        self.assertIn('"alice_pop": "%s"' % self.files["alice_pop"][2], new)

    def test_skin_and_face(self):
        _, skin = self.twice("content/skins/alice_default.tres", lambda t: voice.wire_skin(self.h, t))
        self.assertEqual(skin.count("hurt_sound = "), 1)
        _, face = self.twice("content/presentation/faces/alice.tres", lambda t: voice.wire_face(self.h, t))
        self.assertEqual(face.count('mouth = SubResource("Mouth_alice")'), 1)
        self.assertLess(face.index('id="Mouth_alice"'), face.index('id="Resource_alice"'))

    def test_a_new_hero_file_takes_and_drops_sounds(self):
        keys = list(self.h.rows["K"])
        text = voice.wire_sounds(self.h, voice.empty_list("sounds", "alice"), self.files)
        self.assertIn('([SubResource("vo_%s"), ' % keys[0], text)
        del self.h.rows["K"][keys[0]]
        self.assertIn('([SubResource("vo_%s")' % keys[1], voice.wire_sounds(self.h, text, self.files))
        self.h.rows["K"].clear()
        self.assertIn("([])", voice.wire_sounds(self.h, text, self.files))


if __name__ == "__main__":
    unittest.main(warnings="ignore")
