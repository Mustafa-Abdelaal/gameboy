#!/usr/bin/env python3
"""Takes one finished move out of a COPY of the project, to test that `move.sh <id> build` makes it again.
It refuses to run in the real project. Run it inside the copy that tools/anim/copy_project.sh made:

  python3 <copy>/tools/anim/_test/take_out.py <id> <Name>

Out go: the kept clip, the skin's lines of this move (clip, timeline, sounds), its timeline and effect schedule, its join file
and recipes, its line in the clip index, its try, film and build folders. The form stays.
"""
import glob
import json
import os
import re
import shutil
import subprocess
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import move  # noqa: E402
import wire_move as wm  # noqa: E402

DICTS = ("move_anims", "timelines", "move_swing_sounds", "move_hit_sounds")


def main(cid, name):
    if not os.path.isfile(os.path.join(wm.ROOT, ".gameboy-copy")):
        print("STOP  take_out: %s is not a copy made by tools/anim/copy_project.sh. Nothing was touched." % wm.ROOT)
        return 2
    kind = move.form_kind(cid, name)
    slot = "%s_%s" % (cid, {"followup": "light"}.get(kind, kind))
    move.check_memory()
    p = subprocess.run([os.path.join(wm.ROOT, "tools/godot.sh"), "headless", "--script", "res://tools/anim/remove_clip.gd", "--",
                        "--lib=res://assets/characters/%s/%s_anims.res" % (cid, cid), "--clips=" + name], cwd=wm.ROOT, capture_output=True, text=True, errors="replace", timeout=600)
    if "removed  " + name not in p.stdout and "removed " + name not in p.stdout:
        print("STOP  take_out: the clip was not removed: " + (p.stdout + p.stderr)[-600:])
        return 2
    skin = "content/skins/%s_default.tres" % cid
    text = wm.read(skin)
    timeline = re.search(r'ExtResource\("([^"]+)"\)', wm.dict_get(text, "timelines", slot) or "")
    for d in DICTS:
        text = wm.dict_set(text, d, slot, None)
    if kind == "basic":
        text = re.sub(r"^anim_attack = .*\n", "", text, flags=re.M)
    if timeline:
        text = re.sub(r'^\[ext_resource [^\]]* id="%s"\]\n' % re.escape(timeline[1]), "", text, flags=re.M)
    wm.put(skin, text)
    index = "tools/anim/index/own_%s.json" % cid
    if wm.exists(index):
        wm.put(index, json.dumps([c for c in json.loads(wm.read(index)) if c["id"] != "%s/custom/%s" % (cid, name)], indent=1))
    gone = ["content/presentation/%s/%s.tres" % (d, slot) for d in ("timelines", "fx_schedules")]
    gone += [os.path.relpath(f, wm.ROOT) for f in glob.glob(os.path.join(wm.ROOT, "pipeline", cid, "recipes", name + "*.json"))]
    gone += ["pipeline/%s/work/before_wire/%s" % (cid, slot.split("_")[-1])]
    gone += ["pipeline/%s/work/%s/%s%s" % (cid, a, name, b) for a, b in (("try", ""), ("build", ""), ("watch", ".png"), ("watch", ".json"))]
    for f in gone:
        full = os.path.join(wm.ROOT, f)
        if os.path.isdir(full):
            shutil.rmtree(full)
        elif os.path.isfile(full):
            os.remove(full)
        else:
            continue
        print("OUT   " + f)
    print("PASS  %s is out of the copy %s. Next: tools/anim/move.sh %s build pipeline/%s/forms/%s.form.md (in the copy)." % (name, wm.ROOT, cid, cid, name))
    return 0


if __name__ == "__main__":
    sys.exit(main(*sys.argv[1:3]) if len(sys.argv) == 3 else __doc__)
