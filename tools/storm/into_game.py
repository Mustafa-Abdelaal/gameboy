"""Puts a Storm hero's own clips into the game (docs/pipeline/storm-import.md). tools/storm/hero.sh runs it after the pipeline steps.

    python3 tools/storm/into_game.py <id>      every Godot start waits its turn in the heavy-program line

Reads pipeline/<id>/source/<id>.glb (made by tools/storm/export.py, clips named idle basic light heavy ultimate
hit stagger victory). Needs GODOT_BIN. Godot starts: one import, one for ALL clips, one for the feet, one for the blows.
"""
import json
import os
import re
import subprocess
import sys

os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
CLIPS = ["idle", "basic", "light", "heavy", "ultimate", "hit", "stagger", "victory"]
DEFEAT = "pipeline/shisui/source/shared_defeat.glb"   # Mydei's fall out of our own library: Storm's falls end in the air
CATALOG = "content/animation_catalog/stock_clips.json"
# the stand-in Godot of tools/storm/in_line.sh asks for a turn by itself; two turns inside each other would block
QUEUE = [] if os.environ.get("REAL_GODOT") else ["tools/heavy.sh"]


def run(*cmd, queue=QUEUE):
    r = subprocess.run([*queue, *cmd], capture_output=True, text=True)
    print("\n".join(line for line in (r.stdout + r.stderr).splitlines() if line.strip())[-1200:], flush=True)
    if r.returncode or "SCRIPT ERROR" in r.stdout + r.stderr:   # Godot can print an error and still end with 0
        sys.exit("into_game: failed (exit %d): %s" % (r.returncode, " ".join(cmd)))


def put(text, field, value):
    """Sets one field of the skin; a table ({...} over several lines) counts as one field. Adds it when it is missing."""
    new, n = re.subn(r"^%s = (?:\{.*?^\}|[^\n]*)$" % field, lambda _: "%s = %s" % (field, value), text, count=1, flags=re.M | re.S)
    return new if n else text.rstrip("\n") + "\n%s = %s\n" % (field, value)


hero = sys.argv[1]
# The exported .glb carries its own clips, so Godot gives the model a second AnimationPlayer that the battle
# finds first: he stands in the rest pose in every move. Turn that import off (our clips live in the .res files).
imp = "assets/characters/%s/%s.glb.import" % (hero, hero)
s = open(imp, encoding="utf-8").read()
if "animation/import=true" in s:
    open(imp, "w", encoding="utf-8").write(s.replace("animation/import=true", "animation/import=false"))
    run("tools/godot.sh", "import")

# Some Storm bodies come without an idle, hit or victory. pipeline/<id>/kit.json may say "borrow": {"idle": "shisui"}:
# that clip is then taken from the other hero's .glb (all Storm skeletons share one bone map).
kit = "pipeline/%s/kit.json" % hero
borrow = json.load(open(kit, encoding="utf-8")).get("borrow", {}) if os.path.exists(kit) else {}
by_file = {}
for clip in CLIPS:
    by_file.setdefault("pipeline/{0}/source/{0}.glb".format(borrow.get(clip, hero)), []).append(
        {"anim": clip, "name": clip.capitalize(), "loop": clip == "idle"})
jobs = [{"character": hero, "file": "res://" + f, "source_label": f, "bonemap": "res://tools/anim/bonemaps/storm.json", "clips": c}
        for f, c in by_file.items()]
jobs.append({"character": hero, "file": "res://" + DEFEAT, "source_label": DEFEAT, "fit_body": True, "fingers": True,
             "clips": [{"anim": "Ani_Die", "name": "Shared_mydei_defeat"}]})
for c in json.load(open(CATALOG, encoding="utf-8"))["clips"]:   # the stock clips every hero carries (pipeline step "stock")
    o = c.get("import") or {}
    f = os.path.join("assets/animations/stock", c["file"])
    one = {"anim": "mixamo_com", "name": c["id"], "loop": c.get("loop", False), "no_root_motion": True,
           "in_place": o.get("in_place", False), "trim": str(o.get("trim", ""))}
    if o.get("source_turn_y"):
        one["turn_y"] = o["source_turn_y"]
    jobs.append({"character": hero, "file": "res://" + f, "source_label": f, "library": "stock", "clips": [one]})
work = "pipeline/%s/work" % hero
os.makedirs(work, exist_ok=True)
json.dump({"jobs": jobs}, open(work + "/clips_spec.json", "w"))
run("tools/godot.sh", "headless", "--script", "res://tools/anim/import_clips_batch.gd", "--",
    "--spec=res://%s/clips_spec.json" % work, "--report=res://%s/clips_report.json" % work)

path = "content/skins/%s_default.tres" % hero
s = open(path, encoding="utf-8").read()
for field, clip in (("anim_idle", "Idle"), ("anim_attack", "Basic"), ("anim_hit", "Hit"), ("anim_defeat", "Shared_mydei_defeat")):
    s = put(s, field, '&"imported/%s"' % clip)
s = put(s, "move_anims", "{\n%s\n}" % ",\n".join('&"%s_%s": [&"imported/%s"]' % (hero, m, m.capitalize()) for m in ("basic", "light", "heavy", "ultimate")))
s = put(s, "moments", "{\n%s\n}" % ",\n".join('&"%s": &"imported/%s"' % p for p in (
    ("heavy_hit", "Hit"), ("stagger_start", "Stagger"), ("stagger_loop", "Stagger"), ("stagger_recover", "Idle"), ("victory", "Victory"))))
open(path, "w", encoding="utf-8").write(s)

run("tools/anim/measure_soles.sh", "--skins=%s_default" % hero, "--write=1")   # the soles stand on the floor in OUR idle
run("python3", "tools/storm/marks.py", hero, queue=[])   # when each blow lands (asks for its own turn)
