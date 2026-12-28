#!/usr/bin/env python3
"""Mouth timings for voice files that no lines.md speaks (Star Rail recordings, the battle-moment lines).
Usage: tools/voice/moments.py <hero> [<hero>...]
Measures every Voice sound of the sound lists (content/audio/audio.tres and content/audio/sounds/<hero>.tres) in assets/audio/<hero>/voice/ that has no list yet, adds it to
content/audio/mouth/<hero>.tres (the lists already there are kept) and gives the hero's face a mouth if it has none.
Only for a face with a Mouth_A01 shape. Needs the `measure` environment (tools/voice/setup.sh)."""
import json
import os
import re
import subprocess
import sys
import types

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import voice  # noqa: E402


def main():
    if len(sys.argv) < 2:
        voice.stop(__doc__)
    for hero in sys.argv[1:]:
        lists = [os.path.join(voice.REPO, p) for p in ("content/audio/audio.tres", voice.LISTS["sounds"][0] % hero)]
        audio = "".join(open(p, encoding="utf-8").read() for p in lists if os.path.exists(p))
        folder = "res://assets/audio/%s/voice/" % hero
        h = types.SimpleNamespace(id=hero, res=folder, v=lambda key, hero=hero: {"skin": hero + "_default"}[key])
        have = voice.mouth_rows(hero)
        names = sorted(set(re.findall(r'"%s([^"/]+)\.wav"' % re.escape(folder), audio)) - set(have))
        if names:
            files = [os.path.join(voice.REPO, "assets", "audio", hero, "voice", n + ".wav") for n in names]
            r = voice.tool("measure", "sound.py", "mouth", "--step", str(voice.STEP), "--smooth", str(voice.SMOOTH), "--quiet", str(voice.QUIET),
                           "--files", *files, stdout=subprocess.PIPE, text=True)
            if r.returncode:
                voice.stop("the mouth timings failed, see above")
            have.update(json.loads(r.stdout))
            open(voice.mouth_path(hero), "w", encoding="utf-8", newline="\n").write(voice.mouth_tres(h, have))
        faces, old, new = os.path.join(voice.REPO, voice.FACE_FILE % hero), "", ""
        if os.path.exists(faces):
            old = open(faces, encoding="utf-8", newline="").read()
            new = voice.wire_face(h, old.replace("\r\n", "\n"))
            if "\r\n" in old:
                new = new.replace("\n", "\r\n")
            if new != old:
                open(faces, "w", encoding="utf-8", newline="").write(new)
        print("%s: %d lists added, %d in all%s" % (hero, len(names), len(have), ", face got a mouth" if new != old else ""))


if __name__ == "__main__":
    main()
