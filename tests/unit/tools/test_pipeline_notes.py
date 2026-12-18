"""Pure logic of `pipeline.sh notes`. Run:  python3 -m unittest discover -s tests/unit/tools -p 'test_pipeline_notes.py'  (not part of verify.sh)."""
import json
import os
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "..", "..", "tools", "pipeline"))
import notes  # noqa: E402


class Notes(unittest.TestCase):
    def test_only_open_wrong_entries_are_listed_across_characters(self):
        with tempfile.TemporaryDirectory() as d:
            for who, entries in {
                "mydei": [{"moment": "heavy", "clip": "c", "verdict": "wrong", "note": "bad hand", "status": "open", "skin": "mydei_default"},
                          {"moment": "idle", "clip": "i", "verdict": "good", "note": "", "status": "done"},
                          {"moment": "light", "clip": "l", "verdict": "wrong", "note": "old", "status": "done"}],
                "welt": [{"moment": "ultimate", "clip": "u", "verdict": "wrong", "note": "snaps", "status": "open"}],
            }.items():
                os.makedirs(os.path.join(d, who))
                json.dump(entries, open(os.path.join(d, who, "review.json"), "w"))
            found = notes.open_notes(d)
            self.assertEqual([(w, e["note"]) for w, e in found], [("mydei", "bad hand"), ("welt", "snaps")])

    def test_the_words_use_the_workshop_labels(self):
        labels = notes.moment_labels()
        self.assertEqual(labels.get("heavy"), "Heavy attack")
        text = notes.describe("mydei", {"moment": "heavy", "clip": "c", "note": "bad hand", "time": "T", "skin": "mydei_default"}, labels)
        self.assertIn("Heavy attack", text)
        self.assertIn("bad hand", text)


if __name__ == "__main__":
    unittest.main()
