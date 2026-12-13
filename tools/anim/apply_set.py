#!/usr/bin/env python3
"""Give a character a stock animation set. Use tools/anim/apply_set.sh (see its header)."""
import argparse, hashlib, json, os, random, subprocess, sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
os.chdir(ROOT)
SETS_FILE = "tools/anim/sets/stock_sets.json"
LIBS = {"ual1": "assets/animations/ual1/UAL1_Standard.glb", "ual2": "assets/animations/ual2/UAL2_Standard.glb"}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("character")
    ap.add_argument("--set", dest="set_id")
    ap.add_argument("--gender", choices=["male", "female", "neutral"])
    ap.add_argument("--seed", default="")
    ap.add_argument("--list", action="store_true")
    a = ap.parse_args()

    data = json.load(open(SETS_FILE))
    sets = {s["id"]: s for s in data["sets"]}
    slots = data["slots"]
    for s in sets.values():
        miss = [x for x in slots if x not in s["clips"]]
        if miss:
            sys.exit("set '%s' is missing slots: %s" % (s["id"], miss))
    if a.list:
        for s in sets.values():
            print("%-10s %-8s %s" % (s["id"], s["gender"], s["notes"]))
        return

    cid = a.character
    mpath = "pipeline/%s/manifest.json" % cid
    if not os.path.isfile(mpath):
        sys.exit("no pipeline/%s/manifest.json (is the character through the pipeline?)" % cid)
    manifest = json.load(open(mpath))
    gender = a.gender or manifest.get("gender", "neutral")

    if a.set_id:
        if a.set_id not in sets:
            sys.exit("unknown set '%s'. Sets: %s" % (a.set_id, ", ".join(sets)))
        chosen = sets[a.set_id]
    else:
        pool = sorted(
            [s for s in sets.values() if gender == "neutral" or s["gender"] in (gender, "neutral")],
            key=lambda s: s["id"])
        h = int(hashlib.sha1(("%s:%s" % (cid, a.seed)).encode()).hexdigest(), 16)
        chosen = pool[h % len(pool)]
    print("character %s (gender %s) gets set '%s' (%s)" % (cid, gender, chosen["id"], chosen["gender"]))

    results = {}
    failed = []
    for slot in slots:
        c = chosen["clips"][slot]
        if c.get("catalog"):   # a clip of content/animation_catalog/stock_clips.json, by its id
            cat = {e["id"]: e for e in json.load(open("content/animation_catalog/stock_clips.json"))["clips"]}
            e = cat.get(c["catalog"])
            if e is None:
                failed.append((slot, "not in the catalog: " + c["catalog"])); continue
            c = dict(c, file="assets/animations/stock/" + e["file"], loop=e.get("loop", False))
            if (e.get("import") or {}).get("trim"): c["trim"] = e["import"]["trim"]
        f = LIBS.get(c["file"], c["file"])
        if not os.path.isfile(f):
            failed.append((slot, "file not found: " + f)); continue
        name = "Set_" + slot
        cmd = ["tools/anim/import_clip.sh", cid, f, "--name", name]
        if c.get("anim"): cmd += ["--anim", c["anim"]]
        if c.get("loop"): cmd.append("--loop")
        if not c.get("keep_root_motion"): cmd.append("--no-root-motion")
        if c.get("trim"): cmd += ["--trim", c["trim"]]
        if c.get("turn_y") is not None: cmd += ["--source-turn-y", str(c["turn_y"])]
        r = subprocess.run(cmd, capture_output=True, text=True)
        ok = "IMPORTED OK" in r.stdout
        results[slot] = {"clip": "imported/" + name, "from": c.get("anim") or os.path.basename(f), "file": f, "ok": ok}
        print("  %-8s <- %-22s %s" % (slot, results[slot]["from"], "ok" if ok else "FAILED"))
        if not ok:
            failed.append((slot, (r.stdout + r.stderr).strip().splitlines()[-3:]))

    rec = {"set": chosen["id"], "gender": gender, "seed": a.seed, "clips": results,
           "redo": "tools/anim/apply_set.sh %s --set %s" % (cid, chosen["id"])}
    json.dump(rec, open("pipeline/%s/stock_set.json" % cid, "w"), indent=2)
    print("recorded in pipeline/%s/stock_set.json (each clip also in clips.json)" % cid)
    if failed:
        print("FAILED slots:", failed); sys.exit(1)
    print("Look at it:  tools/viewer.sh %s   (Animations tab, clips Set_*)" % cid)


main()
