"""How Welt's ultimate timeline changed across commits: contact frame, cue count, and how many
cues had to be edited by hand (relative frame changed) versus kept their absolute moment.
Run from the gameboy repo root: python3 -I retime_history.py"""
import re, subprocess, sys
PATH = "content/presentation/timelines/welt_ultimate.tres"
def parse(text):
    head = text[text.find("[resource]"):]
    def num(key, default=None):
        m = re.search(r"^%s = (-?\d+)" % key, head, re.M)
        return int(m.group(1)) if m else default
    fps, contact = num("fps", 30), num("contact_frame")
    cues = {}
    for m in re.finditer(r'\[sub_resource type="Resource" id="(cue[^"]*)"\]\n(.*?)(?:\n\n|\Z)', text, re.S):
        body = m.group(2)
        f = re.search(r"^frame = (-?\d+)", body, re.M)
        k = re.search(r'^kind = &"([^"]+)"', body, re.M)
        n = re.search(r'^name = &"([^"]+)"', body, re.M)
        s = re.search(r"^scope = (\d+)", body, re.M)
        key = (k.group(1) if k else "?", n.group(1) if n else "", int(s.group(1)) if s else 1)
        cues.setdefault(key, []).append(int(f.group(1)) if f else 0)
    return fps, contact, cues
commits = subprocess.run(["git", "log", "--reverse", "--format=%h %ad %s", "--date=short", "--", PATH],
                         capture_output=True, text=True).stdout.strip().splitlines()
prev = None
for line in commits:
    h = line.split()[0]
    text = subprocess.run(["git", "show", "%s:%s" % (h, PATH)], capture_output=True, text=True).stdout
    fps, contact, cues = parse(text)
    n = sum(len(v) for v in cues.values())
    msg = "%s fps=%s contact=%s (%.2f s) cues=%d" % (line[:60], fps, contact, contact / fps, n)
    if prev:
        pfps, pcontact, pcues = prev
        same_key = [k for k in cues if k in pcues and len(cues[k]) == len(pcues[k])]
        rel_changed = abs_kept = 0
        for k in same_key:
            for a, b in zip(sorted(pcues[k]), sorted(cues[k])):
                if a != b or pfps != fps:
                    rel_changed += 1
                # absolute seconds of a MOVE-scope cue = (contact + frame) / fps
                if k[2] == 0 and abs((pcontact + a) / pfps - (contact + b) / fps) < 0.02:
                    abs_kept += 1 if (a != b or pfps != fps) else 0
        msg += " | matched cues %d, relative frame edited %d (of those, same absolute moment %d)" % (
            sum(len(cues[k]) for k in same_key), rel_changed, abs_kept)
    print(msg)
    prev = (fps, contact, cues)
