"""The kind guessed from a clip's name, and the word search over the clip index. Run: python3 tools/anim/_test/test_find_clip.py"""
import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import clip_tags
import find_clip


def row(hero, name, words="", in_game=True):
    return {"hero": hero, "name": name, "kind": clip_tags.kind(name, clip_tags.SOURCES["weapons"].get(hero, {}).get("is")),
            "words": words, "skeleton": "Star Rail bones", "in_game": in_game}


class Kind(unittest.TestCase):
    def test_from_the_name(self):
        for name, want in (("Mix_Hook_Punch", "punch"), ("HSR_RoundhouseKick", "kick"), ("Stock_Slash", "sword"), ("Cast_Spell", "cast"),
                           ("Bow_Shoot", "bow"), ("Adv_Ani_FastRun", "run"), ("Ani_Hit_L", "hurt"), ("Ani_StandBy", "idle"),
                           ("Ani_Die_Loop", "death"), ("Ani_Skill02", "other"), ("Victory", "other"), ("Elbow_Strike", "punch"), ("Bowing", "other")):
            self.assertEqual(clip_tags.kind(name), want, name)

    def test_a_plain_attack_goes_by_what_the_hero_holds(self):
        self.assertEqual(clip_tags.kind("Ani_Skill01", "one_hand"), "sword")
        self.assertEqual(clip_tags.kind("Ani_Attack02", "bare"), "punch")
        self.assertEqual(clip_tags.kind("Ani_Hit_H", "one_hand"), "hurt")    # a reaction stays one


class Search(unittest.TestCase):
    ROWS = [row("welt", "Ani_Skill01"), row("mydei", "Ani_Attack01", "hook punch"), row("stock", "Hook_Punch", in_game=False),
            row("welt", "Ani_Die"), row("saber", "Ani_Attack01", "swing slash")]

    def names(self, *a, **kw):
        found, partial = find_clip.word_search(self.ROWS, *a, **kw)
        return ["%s/%s" % (r["hero"], r["name"]) for r in found], partial

    def test_a_word_in_the_name_beats_a_measured_one(self):
        self.assertEqual(self.names("hook punch"), (["stock/Hook_Punch", "mydei/Ani_Attack01"], False))

    def test_other_words_for_the_same_thing(self):
        self.assertEqual(self.names("die"), self.names("death"))
        self.assertEqual(self.names("slash")[0], ["saber/Ani_Attack01"])

    def test_hero_and_kind(self):
        self.assertEqual(self.names("", hero="welt", kind="death"), (["welt/Ani_Die"], False))
        self.assertEqual(self.names("welt skill")[0], ["welt/Ani_Skill01"])

    def test_says_when_only_some_words_matched(self):
        self.assertEqual(self.names("saber backflip"), (["saber/Ani_Attack01"], True))
        self.assertEqual(self.names("zzz"), ([], False))


if __name__ == "__main__":
    unittest.main()
