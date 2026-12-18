#!/usr/bin/env python3
"""Give a character moves from the shared move library. Use tools/anim/apply_move_set.sh (see its header)."""
import json, os, subprocess, sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
os.chdir(ROOT)
GD = "res://tools/anim/apply_move_set.gd"


def godot(args, script=GD):
    r = subprocess.run(["tools/godot.sh", "headless", "--script", script, "--"] + args, capture_output=True, text=True)
    return (r.stdout + r.stderr).replace("\r", "")


def parse(out, tag):
    rows = []
    for line in out.splitlines():
        if line.startswith(tag + " "):
            rows.append(json.loads(line[len(tag) + 1:]))
    return rows


def problem(out):
    for line in out.splitlines():
        if "apply_move_set:" in line:
            return line.strip()
    return None


def usage_error(msg):
    print("apply_move_set: " + msg, file=sys.stderr)
    sys.exit(2)


def res(path):
    return path if path.startswith("res://") else "res://" + path


def main():
    argv = sys.argv[1:]
    opts = {"write": False}
    pos = []
    i = 0
    while i < len(argv):
        a = argv[i]
        if a in ("--write", "--list", "--sets"):
            opts[a[2:]] = True
        elif a in ("--skin", "--lib", "--model", "--work", "--moment", "--weapon", "--body"):
            if i + 1 >= len(argv):
                usage_error(a + " needs a value")
            opts[a[2:]] = argv[i + 1]
            i += 1
        elif a.startswith("--"):
            usage_error("unknown option " + a)
        else:
            pos.append(a)
        i += 1

    if opts.get("sets"):
        out = godot(["--sets"])
        for s in parse(out, "SET"):
            print("%-18s %2d moves  %s" % (s["id"], s["entries"], s["description"]))
        return 0
    if opts.get("list"):
        extra = ["--%s=%s" % (k, opts[k]) for k in ("moment", "weapon", "body") if k in opts]
        out = godot(["--list"] + extra)
        rows = parse(out, "MOVE")
        print("%-22s %-15s %-17s %-9s %-34s %s" % ("move", "moment", "weapon", "body", "source", "name"))
        for m in rows:
            print("%-22s %-15s %-17s %-9s %-34s %s" % (m["id"], m["moment"], m["weapon"], m["source_body"], m["source"], m["name"]))
        print("%d moves" % len(rows))
        return 0

    if len(pos) != 2:
        usage_error("need <character id> and <spec> (see the top of tools/anim/apply_move_set.sh)")
    target, spec = pos
    gd_extra = ["--target=" + target, "--spec=" + spec]
    if "skin" in opts:
        gd_extra.append("--skin=" + opts["skin"])
    out = godot(["--plan"] + gd_extra)
    p = problem(out)
    heads = parse(out, "HEAD")
    if p or not heads:
        print(p or "apply_move_set: the plan did not run:\n" + "\n".join(out.splitlines()[-8:]), file=sys.stderr)
        return 1
    head, rows = heads[0], parse(out, "PLAN")
    skin = head["skin"].replace("res://", "")

    print("%s: %s on %s (body type %s), skin %s" % ("WRITE" if opts["write"] else "DRY RUN", spec, target, head["body_type"] or "unknown", skin))
    print("%-15s %-24s %-34s %-9s %s" % ("moment", "move", "from", "its body", "skin line"))
    warn, bad = [], {}
    for r in rows:
        if "error" in r:
            line = "SKIPPED: " + r["error"]
        else:
            kind = {"field": r["target"]["key"], "moments": "moments[%s]" % r["target"]["key"], "move": "move_anims[%s]" % r["target"]["key"]}[r["target"]["kind"]]
            line = "%s: %s -> %s" % (kind, r["current"] or "(none)", r["ref"])
        print("%-15s %-24s %-34s %-9s %s" % (r["moment"], r["move"], r["source"], r["source_body"], line))
        if not r["body_ok"]:
            bad.setdefault(r["source_body"], []).append(r["move"])
    for body, moves in bad.items():
        warn.append("%d moves were made for %s bodies and are not looked at on %s yet (%s); run the motion meter and look at a strip" % (len(moves), body, head["body_type"], ", ".join(moves[:3]) + (", ..." if len(moves) > 3 else "")))
    if len(head["weapons"]) > 1:
        warn.append("the set mixes weapons: " + ", ".join(head["weapons"]))
    if warn:
        print("Notes:")
        for w in sorted(set(warn)):
            print("  - " + w)
    if not opts["write"]:
        print("Dry run: nothing was changed. Add --write to import %d clips and write the skin." % len(rows))
        return 0

    work = opts.get("work", "pipeline/%s/work/shared" % target)
    os.makedirs(work, exist_ok=True)
    done, failed = [], []
    for r in rows:
        if "error" in r:
            failed.append((r["moment"], r["error"]))
            continue
        src_file = None
        if r["stock"]:
            src_file = r["stock_file"]
        else:
            c, clip = r["source"].split("/", 1)
            src_file = "%s/%s__%s.glb" % (work, c, clip)
            if not os.path.isfile(src_file):
                model = None
                for cand in ("assets/characters/%s/%s_model.tscn" % (c, c), "assets/characters/%s_model.tscn" % c):
                    if os.path.isfile(cand):
                        model = cand
                if model is None:
                    failed.append((r["moment"], "no model scene for " + c))
                    continue
                o = godot(["--model=" + res(model), "--lib=res://assets/characters/%s/%s_imported.res" % (c, c),
                           "--clip=" + clip, "--out=" + res(src_file)], script="res://tools/anim/export_clip.gd")
                if not os.path.isfile(src_file):
                    failed.append((r["moment"], "could not export %s: %s" % (r["source"], o.strip().splitlines()[-1:] )))
                    continue
        cmd = ["tools/anim/import_clip.sh", target, src_file, "--name", r["clip"], "--fit-body", "--fingers"]
        if not r["stock"]:
            cmd += ["--source-profile", r["source"].split("/", 1)[0]]
        if r["loop"]:
            cmd.append("--loop")
        if r["no_root_motion"]:
            cmd.append("--no-root-motion")
        if r["in_place"]:
            cmd.append("--in-place")
        if "lib" in opts:
            cmd += ["--out-lib", opts["lib"], "--no-record"]
        if "model" in opts:
            cmd += ["--model", opts["model"]]
        res_ = subprocess.run(cmd, capture_output=True, text=True)
        text = (res_.stdout + res_.stderr).replace("\r", "")
        ok = "IMPORTED OK" in text
        fit = [l for l in text.splitlines() if l.startswith("fit ") and ("WARNING" in l)]
        print("  %-15s %-24s %s%s" % (r["moment"], r["move"], "imported" if ok else "FAILED", ("  " + fit[0][:100]) if fit else ""))
        if ok:
            done.append(r)
        else:
            failed.append((r["moment"], "\n".join(text.strip().splitlines()[-3:])))
    if done:
        pairs = ",".join("%s=%s" % (r["moment"], r["ref"]) for r in done)
        o = godot(["--patch", "--target=" + target, "--skin=" + skin, "--pairs=" + pairs])
        print([l for l in o.splitlines() if l.startswith("PATCHED")][-1:] or o.strip().splitlines()[-3:])
    print("%d of %d moves applied to %s." % (len(done), len(rows), target))
    for m, why in failed:
        print("  not applied: %s: %s" % (m, why))
    return 0 if not failed else 1


sys.exit(main())
