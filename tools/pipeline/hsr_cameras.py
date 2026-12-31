#!/usr/bin/env python3
"""Keep track of everything a Star Rail export holds: bake its camera files and write pipeline/<id>/clips_all.md.

    python3 -I tools/pipeline/hsr_cameras.py <id> [--anim-dir DIR]        (run from the repo's top folder)

Every *_Camera.anim of inbox/<id>/hsr_export/<variant>/anim becomes a CameraTrack in
content/presentation/camera/tracks/hsr/<id>_<name>.tres (tools/anim/hsr_camera_bake.py; with the body clip of the
same name, when the export has one, for the body's travel). A file already there is left alone, so a hand edit
stays; delete it to bake it again. Nothing is wired into a skin: a move's timeline plays a track once the skin's
`clip_cameras` maps the clip its `clip` cue plays to that .tres.

clips_all.md has one line per exported file (battle clip, story clip, camera) saying whether the game uses it.
The hsr import runs this as its `cameras` step. Standard library only; no Godot.
"""
import glob
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "anim"))
import hsr_camera_bake as bake_tool  # noqa: E402

TRACKS = "content/presentation/camera/tracks/hsr"


def exported_files(anim_dir):
    """[(file name, clip name, kind)] of every .anim in the export; kind: battle, story or camera."""
    out = []
    for p in sorted(glob.glob(os.path.join(anim_dir, "*.anim"))):
        fname = os.path.basename(p)
        m = re.match(r"^.*?_((?:Adv_)?Ani_.+)\.anim$", fname)
        name = m.group(1) if m else fname[:-len(".anim")]
        kind = "camera" if name.endswith("_Camera") else "story" if "Adv_Ani_" in fname else "battle"
        out.append((fname, name, kind))
    return sorted(out, key=lambda e: ({"battle": 0, "story": 1, "camera": 2}[e[2]], e[1]))


def track_path(root, hero, clip):
    short = re.sub(r"^Ani_|_Camera$", "", clip)
    return os.path.join(root, TRACKS, "%s_%s.tres" % (hero, short.lower()))


def bake_cameras(root, hero, anim_dir):
    """Bake every camera file that has no track yet. Returns {file name: (track path from root or None, note)}."""
    entries = exported_files(anim_dir)
    bodies = {name: fname for fname, name, kind in entries if kind != "camera"}
    out = {}
    for fname, name, kind in entries:
        if kind != "camera":
            continue
        dest = track_path(root, hero, name)
        rel = os.path.relpath(dest, root).replace(os.sep, "/")
        if os.path.exists(dest):
            out[fname] = (rel, "kept")
            continue
        body = bodies.get(name[:-len("_Camera")])
        try:
            track = bake_tool.bake(os.path.join(anim_dir, fname), 24.0, 0.35, 12.0,  # the bake tool's own defaults
                                   os.path.join(anim_dir, body) if body else None)
            source = os.path.relpath(os.path.abspath(os.path.join(anim_dir, fname)), os.path.abspath(root)).replace(os.sep, "/")
            bake_tool.write_tres(track, dest, os.path.splitext(os.path.basename(dest))[0], source)
        except (SystemExit, Exception) as e:  # one odd file must not stop the others; it is named in the list
            out[fname] = (None, str(e) or type(e).__name__)
            continue
        out[fname] = (rel, "baked")
    return out


def read(path):
    with open(path, encoding="utf-8", errors="replace") as f:
        return f.read()


def hero_content(root, hero):
    """{path from root: text} of the hero's skins and every content .tres they link."""
    todo = [p for p in glob.glob(os.path.join(root, "content", "skins", "*.tres"))
            if "res://assets/characters/%s/" % hero in read(p)]
    seen = {}
    while todo:
        p = todo.pop()
        rel = os.path.relpath(p, root).replace(os.sep, "/")
        if rel in seen or not os.path.exists(p):
            continue
        seen[rel] = read(p)
        todo += [os.path.join(root, r) for r in re.findall(r'path="res://(content/[^"]+\.tres)"', seen[rel])]
    return seen


def built_from(root, hero):
    """{clip name: [recipe files that build another clip out of it]} (joins.json and the hero's build.py files)."""
    out = {}
    pdir = os.path.join(root, "pipeline", hero)
    for p in sorted(glob.glob(os.path.join(pdir, "joins.json")) + glob.glob(os.path.join(pdir, "*", "build.py"))):
        for clip in set(re.findall(r'"clip":\s*"(?:\w+/)?((?:Adv_)?Ani_\w+)"', read(p))):
            out.setdefault(clip, []).append(os.path.relpath(p, root).replace(os.sep, "/"))
    return out


def library_clips(root, hero):
    path = os.path.join(root, "pipeline", hero, "clips.json")
    return set(json.loads(read(path)).get("clips", {})) if os.path.exists(path) else set()


def list_lines(root, hero, anim_dir, tracks):
    content = hero_content(root, hero)
    text = "\n".join(l for t in content.values() for l in t.splitlines() if not l.startswith("source ="))
    named = set(re.findall(r"\b((?:Adv_)?Ani_\w+)", text))
    sources = {os.path.basename(m.group(1)): p for p, t in content.items()
               for m in re.finditer(r'^source = "(.*\.anim)"$', t, re.M)}
    recipes, library = built_from(root, hero), library_clips(root, hero)
    lines = []
    for fname, name, kind in exported_files(anim_dir):
        if kind == "camera":
            track, note = tracks.get(fname, (None, "not baked"))
            if fname in sources:
                use = "USED: %s" % sources[fname]
                if track and track != sources[fname]:
                    use += " (plain bake: %s)" % track
            elif track:
                use = "not used: baked, ready to wire: %s" % track
            else:
                use = "not used: could not be baked (%s)" % note
        elif name in named:
            use = "USED"
        elif name in recipes:
            use = "not played itself: a clip is built from it (%s)" % ", ".join(recipes[name])
        elif name in library:
            use = "not used: in the clip library"
        else:
            use = "not used: not imported"
        label = {"battle": "battle clip", "story": "story clip", "camera": "camera"}[kind]
        lines.append("| %s | %s | %s |" % (name, label, use))
    return lines


def write_list(root, hero, anim_dir):
    """Bake the cameras and write pipeline/<hero>/clips_all.md. Returns (path, tracks, number of lines)."""
    tracks = bake_cameras(root, hero, anim_dir)
    lines = list_lines(root, hero, anim_dir, tracks)
    head = ["# Every animation file of %s's Star Rail export" % hero, "",
            "Written by `python3 -I tools/pipeline/hsr_cameras.py %s`; don't edit by hand, run it again." % hero,
            "USED = the hero's skin or a file it links names it. A camera plays once the skin's `clip_cameras` maps the",
            "clip a move's timeline plays to the camera's .tres.", "",
            "| File (without the hero prefix) | Kind | Does the game use it? |", "|---|---|---|"]
    path = os.path.join(root, "pipeline", hero, "clips_all.md")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8") as f:
        f.write("\n".join(head + lines) + "\n")
    return path, tracks, len(lines)


def default_anim_dir(root, hero):
    variant = "avatar_00"
    manifest = os.path.join(root, "pipeline", hero, "manifest.json")
    if os.path.exists(manifest):
        variant = json.loads(read(manifest)).get("hsr", {}).get("variant", variant)
    return os.path.join("inbox", hero, "hsr_export", variant, "anim")


def main(argv):
    if len(argv) not in (1, 3) or (len(argv) == 3 and argv[1] != "--anim-dir"):
        print(__doc__)
        return 2
    hero = argv[0]
    anim_dir = argv[2] if len(argv) == 3 else default_anim_dir(".", hero)
    if not exported_files(anim_dir):
        print("no .anim file in " + anim_dir)
        return 1
    path, tracks, n = write_list(".", hero, anim_dir)
    for fname, (track, note) in sorted(tracks.items()):
        print("%s: %s %s" % (fname, note, track or ""))
    print("%s: %d files" % (os.path.relpath(path), n))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
