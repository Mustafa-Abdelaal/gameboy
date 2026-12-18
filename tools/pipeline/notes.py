#!/usr/bin/env python3
"""The owner's open notes from the workshop, in plain words: tools/pipeline.sh notes [--dir <pipeline folder>].

The workshop (tools/workshop.sh) writes pipeline/<character>/review.json, a list of entries
{moment, clip, verdict (good|wrong), note, time, status (open|done), skin}. This prints every entry that says
"something is wrong" and is still open, across all characters, so `/route pipeline notes` can turn each into a job.
Python standard library only. Reads files, writes nothing.
"""
import glob
import json
import os
import re
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
LOOK = os.path.join(ROOT, "content", "presentation", "workshop_look.tres")


def moment_labels():
    """moment id -> the words the workshop shows for it, read from the workshop's look file."""
    try:
        text = open(LOOK, encoding="utf-8").read()
    except OSError:
        return {}
    ids = re.search(r"^moment_ids = Array\[StringName\]\(\[(.*)\]\)$", text, re.M)
    labels = re.search(r"^moment_labels = PackedStringArray\((.*)\)$", text, re.M)
    if not ids or not labels:
        return {}
    return dict(zip(re.findall(r'&"([^"]+)"', ids.group(1)), re.findall(r'"([^"]*)"', labels.group(1))))


def open_notes(folder):
    """[(character, entry)] for every open 'wrong' entry under `folder`/<character>/review.json."""
    out = []
    for path in sorted(glob.glob(os.path.join(folder, "*", "review.json"))):
        who = os.path.basename(os.path.dirname(path))
        try:
            entries = json.load(open(path, encoding="utf-8"))
        except (OSError, ValueError):
            print("Could not read %s (not valid JSON); skipped." % path)
            continue
        if not isinstance(entries, list):
            continue
        for e in entries:
            if isinstance(e, dict) and e.get("verdict") == "wrong" and e.get("status", "open") == "open":
                out.append((who, e))
    return out


def describe(who, e, labels):
    moment = labels.get(e.get("moment", ""), e.get("moment", "?"))
    skin = e.get("skin") or who
    return "%s: %s, plays %s. Noted %s.\n    \"%s\"" % (skin, moment, e.get("clip") or "no clip", e.get("time", "some time ago"), e.get("note", "").strip())


def main(argv):
    folder = os.path.join(ROOT, "pipeline")
    if "--dir" in argv:
        folder = os.path.abspath(argv[argv.index("--dir") + 1])
    notes = open_notes(folder)
    if not notes:
        print("No open notes. (The workshop writes them to pipeline/<character>/review.json when you press \"Something's wrong\".)")
        return 0
    labels = moment_labels()
    print("%d open note%s from the workshop:" % (len(notes), "" if len(notes) == 1 else "s"))
    for who, e in notes:
        print("  - " + describe(who, e, labels))
    print("Fix each one, then set its \"status\" to \"done\" in pipeline/<character>/review.json.")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
