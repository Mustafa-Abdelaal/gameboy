#!/usr/bin/env python3
"""Compare a hero built by `tools/pipeline.sh hsr` with a finished one, step by step.  (Extends compare_library.py.)

    python3 -I tools/pipeline/compare_hero.py <reference id> <scratch id> [--no-ready] [--no-board]

What it compares (the proof that the one command reproduces a hand-built hero):
  bone map            every humanoid bone of the two bonemap.json files
  manifest choices    trim, in_place, exclude_bones, borrowed_moments, root_motion, weapons
  clips               names, lengths (one frame) and track counts of the imported library, via compare_library.py
  skin                moments, move_anims, the five single-clip fields, and which of cloth / toon / weapon the skin links
  hit marks           content/clip_marks/<id>.tres: same clips, same number of marks, every mark within 0.05 s
  cloth and toon      content/presentation/<id>_cloth.tres and toon/<id>_toon.tres, as text with the id swapped for <ID>
  moves               every move file of the reference exists in the scratch hero with the same hit count (the numbers are rolled)
  board row           the hero's row of `tools/pipeline.sh board`, without the skin name
  ready check FAILs   the FAIL lines of tools/anim/ready_check.sh (the check names and clips)
Then it prints "same result" when every difference is one of the ALLOWED ones, and always prints which allowed rules were used.
Exit code 0 = same result, 1 = not, 2 = bad usage. Needs Godot (headless) for the clip library and the ready check.
"""
import json
import os
import re
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import compare_library as cl  # noqa: E402
import hsr_late  # noqa: E402
import tres_data  # noqa: E402

ROOT = cl.ROOT
MARK_TOLERANCE = 0.05  # seconds; the limit is also hsr_guess_limits.tres marks_compare_seconds (read in main)

# What may differ, and why. Anything else is a real difference. (section, regex on the difference text, reason)
ALLOWED = [
    ("clips", r"^extra clip", "the scratch library holds every battle clip the export has; the hand-made one only the clips it uses"),
    ("moves", r"^numbers", "move numbers, names and texts are placeholders rolled from move templates (the owner tunes them); icons and portraits are hand-made"),
    ("character", r"^placeholder", "weapon_class, description and the hand-written text of the character file are not generated"),
    ("manifest", r"^(hsr|decided_by|source|display_name|about)", "the scratch manifest carries the runner's hsr block and decided_by records and its own source path"),
]


# ---------------------------------------------------------------- pure parts (tested in test_hsr.py)

def allowed_reason(section, text):
    for sec, pat, why in ALLOWED:
        if sec == section and re.search(pat, text):
            return why
    return None


def normalise(text, ref_id, new_id):
    """File text with the hero ids replaced by <ID> and the Godot uids dropped, so two heroes' files compare."""
    for i in sorted({ref_id, new_id}, key=len, reverse=True):
        text = text.replace(i, "<ID>")
    text = re.sub(r' uid="uid://[a-z0-9]+"', "", text)
    return text


def text_diff(a, b, limit=6):
    """Lines that differ between two texts (line by line): list of (line no, a, b)."""
    la, lb = a.split("\n"), b.split("\n")
    out = []
    for i in range(max(len(la), len(lb))):
        x = la[i] if i < len(la) else "<missing>"
        y = lb[i] if i < len(lb) else "<missing>"
        if x != y:
            out.append((i + 1, x, y))
    return out


def compare_marks(ref, new, tol):
    """Differences of two {clip: [seconds]} dicts: same clips, same count, each mark within tol."""
    out = []
    for clip in sorted(set(ref) | set(new)):
        a, b = list(ref.get(clip, [])), list(new.get(clip, []))
        if clip not in new:
            out.append("%s: no marks in the scratch hero (reference %s)" % (clip, ", ".join("%.3f" % t for t in a)))
        elif clip not in ref:
            out.append("%s: marks only in the scratch hero (%s)" % (clip, ", ".join("%.3f" % t for t in b)))
        elif len(a) != len(b):
            out.append("%s: %d marks, reference has %d (%s vs %s)" % (clip, len(b), len(a), b, a))
        else:
            bad = ["%.3f vs %.3f" % (y, x) for x, y in zip(sorted(a), sorted(b)) if abs(x - y) > tol + 1e-9]
            if bad:
                out.append("%s: marks apart by more than %.2f s: %s" % (clip, tol, ", ".join(bad)))
    return out


def compare_dicts(ref, new, keys):
    """Differences of the named keys of two manifests (None when a key is missing on both sides is fine)."""
    out = []
    for k in keys:
        a, b = ref.get(k), new.get(k)
        if a != b:
            out.append("%s differs: %s vs %s" % (k, json.dumps(a)[:120], json.dumps(b)[:120]))
    return out


def fail_set(rows):
    """{(check, clip)} of the FAIL lines of parse_ready rows; the clip is the word that starts with imported/ in the check name."""
    out = set()
    for status, check, _detail in rows:
        if status == "FAIL":
            out.add(check)
    return out


def norm_board(row):
    """A board row with the unused-clips count taken out (that column is an allowed difference)."""
    return re.sub(r"\d+ unused clip\(s\)", "N unused clip(s)", row or "")


# ---------------------------------------------------------------- reading the two heroes

def read(path):
    p = os.path.join(ROOT, path)
    return open(p).read() if os.path.exists(p) else None


def load_json(path):
    t = read(path)
    return json.loads(t) if t else {}


def skin_links(cid):
    text = read("content/skins/%s_default.tres" % cid) or ""
    return {f: (re.search(r"^%s = (.*)$" % f, text, re.M) or [None, None])[1] is not None for f in ("skirt_physics", "toon_preset", "weapon_scene")}


def move_hits(cid, slot):
    t = read("content/moves/%s_%s.tres" % (cid, slot))
    if t is None:
        return None
    m = re.search(r"^hits = (\d+)$", t, re.M)
    return int(m.group(1)) if m else 1


def run_ready(cid):
    p = subprocess.run([os.path.join(ROOT, "tools/anim/ready_check.sh"), cid, "--no-overview"], capture_output=True, text=True, errors="replace")
    return hsr_late.parse_ready(p.stdout)


def board_text():
    p = subprocess.run([os.path.join(ROOT, "tools/pipeline.sh"), "board"], capture_output=True, text=True, errors="replace")
    return p.stdout


# ---------------------------------------------------------------- the comparison

def compare_all(a, b, tol, ready=True, board=True):
    """List of (section, difference text). Allowed ones are marked later."""
    diffs, info = [], {}

    def add(section, text):
        diffs.append((section, text))

    # bone map
    ma, mb = load_json("pipeline/%s/bonemap.json" % a).get("map", {}), load_json("pipeline/%s/bonemap.json" % b).get("map", {})
    info["bones"] = len(ma)
    for k in sorted(set(ma) | set(mb)):
        if ma.get(k) != mb.get(k):
            add("bonemap", "%s: %s vs %s" % (k, ma.get(k), mb.get(k)))
    # manifest choices
    fa, fb = load_json("pipeline/%s/manifest.json" % a), load_json("pipeline/%s/manifest.json" % b)
    keys = ("trim", "in_place", "exclude_bones", "borrowed_moments", "root_motion", "body_only", "model_scale", "tint_model", "effect_style")
    for d in compare_dicts(fa, fb, keys):
        add("manifest", d)
    wa, wb = fa.get("weapons", {}), fb.get("weapons", {})
    if wa != wb:
        add("manifest", "weapons differ: %s vs %s" % (json.dumps(wa)[:150], json.dumps(wb)[:150]))
    for k in sorted(set(fb) - set(fa) - set(keys) - {"weapons"}):
        add("manifest", "%s only in the scratch manifest" % k)
    # clips and skin
    la, lb = cl.dump(a), cl.dump(b)
    res = cl.compare(la, lb, cl.skin_of(a), cl.skin_of(b))
    info["clips"], info["skin_entries"] = len(res["clips"]), len(res["skin"])
    for name, state, length, tracks, _loop in res["clips"]:
        if state != "ok":
            add("clips", "%s %s: length %s, tracks %s" % (name, state, length, tracks))
    if res["extra"]:
        add("clips", "extra clips only in %s (%d): %s" % (b, len(res["extra"]), ", ".join(res["extra"])))
    for part, key, x, y, state in res["skin"]:
        if state != "ok":
            add("skin", "%s %s: %s vs %s" % (part, key, x, y))
    sa, sb = skin_links(a), skin_links(b)
    for k in sa:
        if sa[k] != sb[k]:
            add("skin", "%s is %s in %s, %s in %s" % (k, "linked" if sa[k] else "empty", a, "linked" if sb[k] else "empty", b))
    # hit marks
    ka = (tres_data.read_tres("content/clip_marks/%s.tres" % a) if read("content/clip_marks/%s.tres" % a) else {}).get("marks", {})
    kb = (tres_data.read_tres("content/clip_marks/%s.tres" % b) if read("content/clip_marks/%s.tres" % b) else {}).get("marks", {})
    info["mark_clips"] = len(ka)
    for d in compare_marks(ka, kb, tol):
        add("marks", d)
    # cloth and toon text
    for label, pattern in (("cloth", "content/presentation/%s_cloth.tres"), ("toon", "content/presentation/toon/%s_toon.tres")):
        ta, tb = read(pattern % a), read(pattern % b)
        if ta is None or tb is None:
            if ta != tb:
                add(label, "file only in %s" % (a if tb is None else b))
            continue
        diff = text_diff(normalise(ta, a, b), normalise(tb, a, b))
        info[label + "_lines"] = len(ta.split("\n"))
        for n, x, y in diff[:8]:
            add(label, "line %d: %s  vs  %s" % (n, x.strip()[:90], y.strip()[:90]))
        if len(diff) > 8:
            add(label, "... %d lines differ in all" % len(diff))
    # moves
    for slot in hsr_late.SLOTS:
        ha, hb = move_hits(a, slot), move_hits(b, slot)
        if (ha is None) != (hb is None):
            add("moves", "%s: move file only in %s" % (slot, a if hb is None else b))
        elif ha != hb:
            add("moves", "%s: %s hits vs %s hits" % (slot, hb, ha))
    add("moves", "numbers: multipliers, energy and texts are rolled placeholders")
    add("character", "placeholder: character file stats copied, weapon_class and texts not generated")
    # board row
    if board:
        bt = board_text()
        ra, rb = hsr_late.board_row(bt, a + "_default"), hsr_late.board_row(bt, b + "_default")
        info["board"] = ra
        if ra is None or rb is None:
            add("board", "row missing for %s" % (a if ra is None else b))
        elif norm_board(ra) != norm_board(rb):
            add("board", "%s  vs  %s" % (ra, rb))
        elif ra != rb:
            add("board", "unused clip count: %s vs %s" % (ra, rb))
    # ready check
    if ready:
        fa_, fb_ = fail_set(run_ready(a)), fail_set(run_ready(b))
        info["ready_fails"] = sorted(fa_)
        for c in sorted(fa_ - fb_):
            add("ready", "FAIL only in %s: %s" % (a, c))
        for c in sorted(fb_ - fa_):
            add("ready", "FAIL only in %s: %s" % (b, c))
    return diffs, info


def main(argv):
    ids = [x for x in argv if not x.startswith("--")]
    if len(ids) != 2:
        print(__doc__)
        return 2
    a, b = ids
    lim = tres_data.load_limits()
    tol = lim["marks_compare_seconds"]
    diffs, info = compare_all(a, b, tol, ready="--no-ready" not in argv, board="--no-board" not in argv)
    real, used = [], {}
    for section, text in diffs:
        why = allowed_reason(section, text)
        if why:
            used.setdefault(why, []).append("%s: %s" % (section, text))
        else:
            real.append((section, text))
    print("compare_hero: %s (reference) against %s" % (a, b))
    print("compared: %d bones mapped, %d clips of the reference, %d skin entries, marks on %d clips, cloth, toon, moves, board row, ready check"
          % (info.get("bones", 0), info.get("clips", 0), info.get("skin_entries", 0), info.get("mark_clips", 0)))
    if info.get("board"):
        print("board row of %s: %s" % (a, info["board"]))
    if "ready_fails" in info:
        print("ready check FAILs of %s (both heroes must show the same ones): %s" % (a, ", ".join(info["ready_fails"]) or "none"))
    print("\nDIFFERENCES THAT COUNT (%d)" % len(real))
    for section, text in real:
        print("  [%s] %s" % (section, text))
    print("\nALLOWED DIFFERENCES (rule, then what was found)")
    for sec, pat, why in ALLOWED:
        found = used.get(why, [])
        print("  - %s%s" % (why, "" if found else "  (none found)"))
        for f in found:
            print("      " + f)
    print()
    print("same result" if not real else "NOT the same result: %d difference(s) count" % len(real))
    return 0 if not real else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
