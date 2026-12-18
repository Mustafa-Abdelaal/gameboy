#!/usr/bin/env python3
"""Compare the imported clips and the skin of a scratch hero with a finished one.  (S3 of the one-command import extends this.)

    python3 -I tools/pipeline/compare_library.py <reference id> <scratch id> [--json]

For every clip of the reference library: is it in the scratch library, are the lengths within one frame (1/60 s), and are the
track counts the same? Then the skin: every entry of `moments` and `move_anims` (move ids compared by the part after the
hero's id: archer_basic and archer_p15_basic are both "basic") and the five single-clip fields. Clips only the scratch library
has are listed as extra. Prints a table and one summary line. Exit code 0 when everything matches, 1 when not, 2 for bad usage.
Godot runs headless (tools/pipeline/lib_dump.gd). Standard library only.
"""
import json
import os
import re
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import write_hsr_skin as ws  # noqa: E402

ROOT = ws.ROOT
FRAME = 1.0 / 60.0


def dump(cid):
    p = subprocess.run([os.path.join(ROOT, "tools", "godot.sh"), "headless", "--script", "res://tools/pipeline/lib_dump.gd", "--",
                        "--lib=res://assets/characters/%s/%s_imported.res" % (cid, cid)], capture_output=True, text=True, errors="replace")
    lines = [l for l in p.stdout.splitlines() if "LIBDUMP_JSON " in l]
    if not lines:
        raise SystemExit("no library for %s:\n%s" % (cid, (p.stdout + p.stderr)[-600:]))
    return {c["clip"]: c for c in json.loads(lines[0].split("LIBDUMP_JSON ", 1)[1])}


def skin_of(cid):
    text = open(os.path.join(ROOT, "content", "skins", "%s_default.tres" % cid)).read()
    out = {"moments": {}, "moves": {}, "fields": {}}
    for k, v in (ws.read_dict_block(text, "moments") or {}).items():
        out["moments"][k] = ws.clip_of_raw(v)
    for k, v in (ws.read_dict_block(text, "move_anims") or {}).items():
        key = k[len(cid) + 1:] if k.startswith(cid + "_") else k.rsplit("_", 1)[-1]
        out["moves"][key] = ws.clip_of_raw(v)
    for f in ("anim_idle", "anim_attack", "anim_hit", "anim_defeat", "anim_ultimate"):
        m = re.search(r"^%s = (.*)$" % f, text, re.M)
        out["fields"][f] = ws.clip_of_raw(m.group(1)) if m else ""
    return out


def compare(ref, new, ref_skin, new_skin):
    """Pure part: returns {"clips": [row...], "extra": [...], "skin": [row...], "bad": int}."""
    rows, bad = [], 0
    for name in sorted(ref):
        r, n = ref[name], new.get(name)
        if n is None:
            rows.append((name, "MISSING", "", "", ""))
            bad += 1
            continue
        d = n["length"] - r["length"]
        ok = abs(d) <= FRAME + 1e-6 and n["tracks"] == r["tracks"]
        bad += 0 if ok else 1
        rows.append((name, "ok" if ok else "DIFF", "%.3f / %.3f (%+.0f frames)" % (r["length"], n["length"], d * 60), "%d / %d" % (r["tracks"], n["tracks"]),
                     "loop" if r.get("loop") else ""))
    srows = []
    for part in ("fields", "moments", "moves"):
        keys = sorted(set(ref_skin[part]) | set(new_skin[part]))
        for k in keys:
            a, b = ref_skin[part].get(k, ""), new_skin[part].get(k, "")
            same = a == b
            bad += 0 if same else 1
            srows.append((part, k, a, b, "ok" if same else "DIFF"))
    return {"clips": rows, "extra": sorted(set(new) - set(ref)), "skin": srows, "bad": bad}


def main(argv):
    ids = [a for a in argv if not a.startswith("--")]
    if len(ids) != 2:
        print(__doc__)
        return 2
    res = compare(dump(ids[0]), dump(ids[1]), skin_of(ids[0]), skin_of(ids[1]))
    if "--json" in argv:
        print(json.dumps(res))
        return 1 if res["bad"] else 0
    print("%-26s %-7s %-34s %-10s" % ("clip", "result", "length (ref / new)", "tracks"))
    for r in res["clips"]:
        print("%-26s %-7s %-34s %-10s %s" % r)
    if res["extra"]:
        print("extra clips only in %s (%d): %s" % (ids[1], len(res["extra"]), ", ".join(res["extra"])))
    print("\n%-10s %-18s %-26s %-26s" % ("skin part", "key", ids[0], ids[1]))
    for r in res["skin"]:
        print("%-10s %-18s %-26s %-26s %s" % r)
    print("\n%d differences (%d clips compared, %d skin entries)" % (res["bad"], len(res["clips"]), len(res["skin"])))
    return 1 if res["bad"] else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
