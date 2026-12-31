#!/usr/bin/env python3
"""Keep assets/ clean: only files the game really uses live there.

    tools/cleanup.sh scan                 dry run: list unused files in the scope and why
    tools/cleanup.sh tidy                 move the junk that scan lists into trash/<date>/ (nothing is deleted)
    tools/cleanup.sh keep <path> <name>   move an original (a download, a source file) to inbox/<name>/
    tools/cleanup.sh trash <path>         move one file or folder to trash/<date>/
    tools/cleanup.sh restore <path>       move one thing back where it came from (a trash/ path or the old path)
    tools/cleanup.sh empty [--yes]        show what trash/ holds; with --yes delete it for good
    tools/cleanup.sh status               one-screen summary

Folders: inbox/ = originals we keep on purpose (raw downloads, source files). trash/ = junk, safe to delete.
Both are git-ignored and hidden from Godot (.gdignore). Details: docs/pipeline/README.md, "Keeping it clean".
Python standard library only; the character pipeline (tools/pipeline/pipeline.py) imports this file.
"""
import os
import re
import shutil
import sys
import time
from urllib.parse import quote

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
os.chdir(ROOT)

# Where we look for unused files. Conservative on purpose: audio, enemies, content/, game/ and tests/ are never touched.
SCOPE = ["assets/characters", "assets/animations", "assets/_extras", "assets/props", "assets/weapons"]
INBOX = "inbox"
TRASH = "trash"
TODAY = time.strftime("%Y-%m-%d")

# files whose text can mention other files (a file counts as used when one of these names it)
REF_EXT = {".tscn", ".tres", ".gd", ".gdshader", ".cfg", ".json", ".res", ".scn", ".sh", ".py", ".import", ".godot"}
TEXT_NODE_EXT = REF_EXT | {".gltf", ".mtl"}
MODEL_EXT = {".glb", ".gltf", ".fbx", ".obj", ".blend", ".dae"}
ORIGINAL_EXT = MODEL_EXT | {".vmd", ".bvh", ".mtl", ".bin", ".wav", ".ogg", ".mp3"}
IMAGE_EXT = {".png", ".jpg", ".jpeg", ".webp", ".tga", ".dds", ".bmp", ".exr"}
SKIP_TOP = {INBOX, TRASH, ".godot", ".git", "reports", "node_modules"}
MAX_TEXT = 40 * 1024 * 1024


def say(msg=""):
    print(msg, flush=True)


def die(msg, code=1):
    say("ERROR: " + msg)
    sys.exit(code)


def norm(p):
    p = os.path.normpath(p).replace(os.sep, "/")
    return p[2:] if p.startswith("./") else p


def human(n):
    if n >= 1024 * 1024:
        return "%.1f MB" % (n / 1024 / 1024)
    if n >= 1024:
        return "%.0f KB" % (n / 1024)
    return "%d B" % n


def size_of(path):
    if os.path.isfile(path):
        return os.path.getsize(path)
    total = 0
    for dp, _, fn in os.walk(path):
        for f in fn:
            try:
                total += os.path.getsize(os.path.join(dp, f))
            except OSError:
                pass
    return total


def count_files(path):
    if os.path.isfile(path):
        return 1
    return sum(len(fn) for _, _, fn in os.walk(path))


def sidecars(rel):
    return [rel + e for e in (".import", ".uid") if os.path.exists(rel + e)]


# ---------- moving (everything is a move, never a delete) ----------

def ensure_hidden_folder(top, readme):
    """inbox/ and trash/ exist with a .gdignore (Godot skips them) and a short README."""
    os.makedirs(top, exist_ok=True)
    gd = os.path.join(top, ".gdignore")
    if not os.path.exists(gd):
        open(gd, "w").close()
    rd = os.path.join(top, "README.md")
    if not os.path.exists(rd):
        with open(rd, "w") as f:
            f.write(readme)


def ensure_folders():
    ensure_hidden_folder(INBOX, "# inbox\n\nDrop raw downloads here, not in assets/. The pipeline reads from here.\nKept on purpose.\n")
    ensure_hidden_folder(TRASH, "# trash\n\nEverything in here is junk. Empty it with tools/cleanup.sh empty.\n")


def log_move(logfile, orig, dest, size, why):
    os.makedirs(os.path.dirname(logfile), exist_ok=True)
    with open(logfile, "a") as f:
        f.write("%s\t%s\t%d\t%s\n" % (orig, dest, size, why))


def _move(src, dest):
    os.makedirs(os.path.dirname(dest), exist_ok=True)
    if os.path.exists(dest):
        die("%s already exists. Not overwriting; move or rename one of them first." % dest)
    shutil.move(src, dest)


def move_to_trash(rel, why="", day=None, with_sidecars=True):
    """Move rel (a file or a folder) and its .import/.uid to trash/<day>/<same path>. Returns [(orig, dest, bytes)]."""
    ensure_folders()
    day = day or TODAY
    rel = norm(rel)
    out = []
    items = [rel] + (sidecars(rel) if with_sidecars and os.path.isfile(rel) else [])
    for it in items:
        if not os.path.exists(it):
            continue
        n = size_of(it)
        files = count_files(it)
        dest = "%s/%s/%s" % (TRASH, day, it)
        k = 1
        while os.path.exists(dest):  # same path trashed twice on one day (e.g. after --redo): keep both
            k += 1
            dest = "%s/%s/%s.%d" % (TRASH, day, it, k)
        _move(it, dest)
        log_move("%s/%s/MOVED.txt" % (TRASH, day), it, dest, n, why)
        out.append((it, dest, n, files))
    prune_empty(os.path.dirname(rel))
    return out


def move_to_inbox(rel, name, dest_rel=None, why="original kept", with_sidecars=True):
    """Move rel to inbox/<name>/<dest_rel or its file name>. The .import/.uid files go to the trash (inbox is hidden from Godot)."""
    ensure_folders()
    rel = norm(rel)
    dest = "%s/%s/%s" % (INBOX, name, dest_rel or os.path.basename(rel))
    n = size_of(rel)
    files = count_files(rel)
    side = sidecars(rel) if with_sidecars and os.path.isfile(rel) else []
    _move(rel, dest)
    log_move(INBOX + "/MOVED.txt", rel, dest, n, why)
    out = [(rel, dest, n, files)]
    for s in side:
        move_to_trash(s, "Godot import file of " + rel, with_sidecars=False)
    prune_empty(os.path.dirname(rel))
    return out


def prune_empty(d):
    """Remove empty folders left behind, walking up, but never the scope roots (except assets/_extras when only .gdignore is left)."""
    d = norm(d) if d else ""
    while d and d not in ("assets", ".") and os.path.isdir(d):
        names = os.listdir(d)
        if d == "assets/_extras" and names == [".gdignore"]:
            os.remove(os.path.join(d, ".gdignore"))
            names = []
        if names:
            return
        if d in SCOPE and d != "assets/_extras":
            return
        os.rmdir(d)
        d = norm(os.path.dirname(d))


def prune_all():
    """Remove every empty folder left in the scope (bottom up)."""
    for s_ in SCOPE:
        if os.path.isdir(s_):
            for dp, _, _ in sorted(os.walk(s_), reverse=True):
                prune_empty(dp)


# ---------- finding what is used ----------

def walk_files(top):
    for dp, dn, fn in os.walk(top):
        dn[:] = [d for d in dn if d != "__pycache__"]
        for f in fn:
            yield norm(os.path.join(dp, f))


def in_scope(rel):
    return any(rel == s or rel.startswith(s + "/") for s in SCOPE)


def read_bytes(path):
    try:
        if os.path.getsize(path) > MAX_TEXT:
            return b""
        with open(path, "rb") as f:
            return f.read()
    except OSError:
        return b""


def node_bytes(rel):
    """What a file says about other files: its own text (if it is a text-like type) plus its .import sidecar."""
    data = b""
    if os.path.splitext(rel)[1].lower() in TEXT_NODE_EXT:
        data += read_bytes(rel)
    if os.path.exists(rel + ".import"):
        data += read_bytes(rel + ".import")
    return data


def root_files():
    """Files outside the scope that count as 'the game uses what they name': scenes, resources, scripts, settings, manifests."""
    out = []
    for name in sorted(os.listdir(".")):
        if name in SKIP_TOP:
            continue
        if os.path.isfile(name):
            if os.path.splitext(name)[1].lower() in REF_EXT:
                out.append(name)
            continue
        for rel in walk_files(name):
            if in_scope(rel):
                continue
            if re.match(r"pipeline/[^/]+/work/", rel) or rel == "tools/cleanup.py":
                continue
            if os.path.splitext(rel)[1].lower() in REF_EXT and not rel.endswith(".import"):
                out.append(rel)
    return out


class Live:
    """Everything the used files say, as one blob (for path matches) and a set of words (for name matches)."""
    def __init__(self):
        self.parts = []
        self.blob = b""
        self.rel_names = {}  # folder -> text of used .gltf/.mtl/.obj files in it

    def add(self, data, rel=None):
        if data:
            self.parts.append(data)
            self.blob += b"\n" + data
            if rel and os.path.splitext(rel)[1].lower() in (".gltf", ".mtl", ".obj"):
                d = os.path.dirname(rel)
                self.rel_names[d] = self.rel_names.get(d, b"") + data


def kept_on_purpose(rel):
    """Licence texts, and anything listed in tools/cleanup_keep.txt, are never junk."""
    if os.path.basename(rel).lower().startswith("licen") and not rel.startswith("assets/_extras/"):
        return True
    return any(rel == k or rel.startswith(k.rstrip("/") + "/") for k in KEEP)


def load_keep():
    out = []
    if os.path.exists("tools/cleanup_keep.txt"):
        for line in open("tools/cleanup_keep.txt"):
            line = line.split("#")[0].strip()
            if line:
                out.append(norm(line))
    return out


KEEP = load_keep()


def find_unused():
    """Return (candidates, used set, why-used dict). Candidates = every file in the scope except .import/.uid sidecars."""
    cands = []
    for s in SCOPE:
        if os.path.isdir(s):
            for rel in walk_files(s):
                base = os.path.basename(rel)
                if base == ".gdignore" or rel.endswith(".import") or rel.endswith(".uid"):
                    continue
                cands.append(rel)
    live = Live()
    for rel in root_files():
        live.add(read_bytes(rel))
    used = set()

    def referenced(rel):
        if rel.encode() in live.blob:
            return True
        if kept_on_purpose(rel):
            return True
        # a text model (.gltf) or .mtl names its textures and buffers next to itself, by plain or %20-encoded file name
        d, base = os.path.split(rel)
        if base.encode() in live.rel_names.get(d, b"") or quote(base).encode() in live.rel_names.get(d, b""):
            return True
        return False

    models = {}
    for rel in cands:
        if os.path.splitext(rel)[1].lower() in MODEL_EXT:
            models[rel] = os.path.splitext(os.path.basename(rel))[0]
    changed = True
    while changed:
        changed = False
        for rel in cands:
            if rel in used:
                continue
            if referenced(rel):
                used.add(rel)
                live.add(node_bytes(rel), rel)
                changed = True
        # textures Godot extracted next to a used model are named <model>_<image>.png: they belong to it
        for rel in cands:
            if rel in used or os.path.splitext(rel)[1].lower() not in IMAGE_EXT:
                continue
            d, base = os.path.split(rel)
            for m, stem in models.items():
                if m in used and os.path.dirname(m) == d and base.startswith(stem + "_"):
                    used.add(rel)
                    changed = True
                    break
    return cands, used, models


def twin_exists(rel):
    """Is there a byte-identical copy of rel somewhere else in the repo (outside trash/inbox)? Used before dropping a licence."""
    n = os.path.getsize(rel)
    data = read_bytes(rel)
    for top in ("assets", "docs", "addons", "content", "game"):
        if not os.path.isdir(top):
            continue
        for other in walk_files(top):
            if other != rel and os.path.getsize(other) == n and read_bytes(other) == data:
                return True
    return False


def classify():
    """Return (junk, decide, used_count). junk/decide: list of (rel, why). Sidecars follow their file."""
    cands, used, models = find_unused()
    unused = [r for r in cands if r not in used]
    unused_models = {r for r in unused if r in models}
    decide_dirs = set()
    junk, decide = [], []
    rest = []
    for rel in unused:
        ext = os.path.splitext(rel)[1].lower()
        extras = rel.startswith("assets/_extras/")
        base = os.path.basename(rel).lower()
        if extras:
            if base.startswith("licen") and not twin_exists(rel):
                decide.append((rel, "licence text with no identical copy elsewhere: keep it"))
            else:
                junk.append((rel, "pack extra (Unity or Blender file, setup picture, readme) that nothing uses"))
            continue
        if ext in ORIGINAL_EXT:
            decide.append((rel, "looks like an original (source model, dance or audio) that nothing uses: keep it with `keep`, or `trash` it"))
            decide_dirs.add(os.path.dirname(rel))
            continue
        if ext in (".tscn", ".tres", ".res", ".scn"):
            decide.append((rel, "scene or resource that nothing uses: check by hand"))
            decide_dirs.add(os.path.dirname(rel))
            continue
        rest.append(rel)
    for rel in rest:
        ext = os.path.splitext(rel)[1].lower()
        d, base = os.path.split(rel)
        parent = next((m for m in unused_models if os.path.dirname(m) == d and base.startswith(models[m] + "_")), None)
        if ext in IMAGE_EXT and parent:
            junk.append((rel, "texture Godot extracted from %s, which nothing uses" % os.path.basename(parent)))
        elif d in decide_dirs and rel.startswith("assets/characters/") and not os.path.dirname(rel) == "assets/characters":
            decide.append((rel, "sits in the folder of an unused original: move the folder together with it"))
        else:
            junk.append((rel, "nothing references it"))
    # .import / .uid files whose file is gone
    for s in SCOPE:
        if os.path.isdir(s):
            for rel in walk_files(s):
                if (rel.endswith(".import") or rel.endswith(".uid")) and not os.path.exists(rel.rsplit(".", 1)[0]):
                    junk.append((rel, "leftover Godot file of a file that is gone"))
    return sorted(junk), sorted(decide), len(used)


def sized(rel):
    return size_of(rel) + sum(os.path.getsize(s) for s in sidecars(rel))


# ---------- commands ----------

def cmd_scan(args):
    junk, decide, nused = classify()
    say("Scope: " + ", ".join(SCOPE))
    say("Used by the game (referenced by a scene, resource, script, import file or manifest): %d files." % nused)
    say()
    total = 0
    say("JUNK: nothing uses these. `tidy` moves them to trash/%s/ (%d files)" % (TODAY, len(junk)))
    for rel, why in junk:
        n = sized(rel) if os.path.exists(rel) else 0
        total += n
        say("  %9s  %s\n             why: %s" % (human(n), rel, why))
    say("  total: %s" % human(total))
    say()
    say("NEEDS A DECISION: `tidy` leaves these alone (%d files)" % len(decide))
    for rel, why in decide:
        say("  %9s  %s\n             why: %s" % (human(sized(rel)), rel, why))
    say()
    say("Nothing was moved. Next: tools/cleanup.sh tidy")


def cmd_tidy(args):
    junk, decide, _ = classify()
    if not junk:
        prune_all()
        say("Nothing to tidy.")
        return
    n = files = 0
    for rel, why in junk:
        if not os.path.exists(rel):
            continue
        for _, _, b, f in move_to_trash(rel, why):
            n += b
            files += f
    prune_all()
    say("Moved %d files (%s) to %s/%s/. Log: %s/%s/MOVED.txt" % (files, human(n), TRASH, TODAY, TRASH, TODAY))
    if decide:
        say("%d files need a decision (see `scan`); they were left alone." % len(decide))


def cmd_keep(args):
    if len(args) != 2:
        die("usage: keep <path> <name>   (moves it to inbox/<name>/)")
    path, name = args
    if not os.path.exists(path):
        die("%s does not exist." % path)
    out = move_to_inbox(path, name)
    say("Moved %s to %s (%s)." % (out[0][0], out[0][1], human(out[0][2])))


def cmd_trash(args):
    if len(args) != 1:
        die("usage: trash <path>")
    if not os.path.exists(args[0]):
        die("%s does not exist." % args[0])
    out = move_to_trash(args[0], "moved by hand")
    prune_all()
    say("Moved %d item(s) to %s/%s/." % (len(out), TRASH, TODAY))


def trash_days():
    if not os.path.isdir(TRASH):
        return []
    return sorted(d for d in os.listdir(TRASH) if os.path.isdir(os.path.join(TRASH, d)))


def cmd_restore(args):
    if len(args) != 1:
        die("usage: restore <path>   (a trash/ or inbox/ path, or the original path)")
    p = norm(args[0])
    src = None
    if p.startswith(TRASH + "/") and os.path.exists(p):
        parts = p.split("/", 2)
        dest = parts[2] if len(parts) > 2 else None
        if not dest:
            die("Give a path inside a dated folder, e.g. trash/%s/assets/..." % TODAY)
        src = p
    elif p.startswith(INBOX + "/") and os.path.exists(p):
        src = p
        dest = None
        for line in open(INBOX + "/MOVED.txt") if os.path.exists(INBOX + "/MOVED.txt") else []:
            o, d = line.rstrip("\n").split("\t")[:2]
            if d == p or p.startswith(d + "/"):
                dest = o + p[len(d):]
        if not dest:
            die("I do not know where %s came from (not in inbox/MOVED.txt)." % p)
    else:
        for day in reversed(trash_days()):
            cand = "%s/%s/%s" % (TRASH, day, p)
            if os.path.exists(cand):
                src, dest = cand, p
                break
        if src is None and os.path.exists(INBOX + "/MOVED.txt"):
            for line in open(INBOX + "/MOVED.txt"):
                o, d = line.rstrip("\n").split("\t")[:2]
                if o == p and os.path.exists(d):
                    src, dest = d, o
        if src is None:
            die("Nothing found for %s in trash/ or inbox/." % p)
    moved = 0
    if os.path.isdir(src):
        for f in list(walk_files(src)):
            sub = f[len(src) + 1:]
            _move(f, dest + "/" + sub)
            moved += 1
        for dp, _, _ in sorted(os.walk(src), reverse=True):
            try:
                os.rmdir(dp)
            except OSError:
                pass
    else:
        _move(src, dest)
        moved = 1
        for side in (".import", ".uid"):  # bring the Godot files along when they are in trash too
            cands_ = [src + side] + ["%s/%s/%s%s" % (TRASH, day, dest, side) for day in reversed(trash_days())]
            s = next((c for c in cands_ if os.path.exists(c)), None)
            if s and not os.path.exists(dest + side):
                _move(s, dest + side)
                moved += 1
    say("Restored %d file(s) to %s." % (moved, dest))


def cmd_empty(args):
    # Only the owner empties trash/: an agent has no real terminal, so it is refused, with or without --yes.
    if not sys.stdin.isatty():
        die("REFUSED: only the owner empties trash/, by typing this in their own terminal (stdin is not a terminal here).")
    if not os.path.isdir(TRASH):
        say("trash/ does not exist. Nothing to empty.")
        return
    keep = {"README.md", ".gdignore"}
    items = [os.path.join(TRASH, n) for n in os.listdir(TRASH) if n not in keep]
    n = sum(size_of(i) for i in items)
    files = sum(count_files(i) for i in items)
    say("trash/ holds %d files, %s." % (files, human(n)))
    if not items:
        return
    if "--yes" not in args:
        say("Nothing deleted. To delete it for good:  tools/cleanup.sh empty --yes")
        return
    for i in items:
        shutil.rmtree(i) if os.path.isdir(i) else os.remove(i)
    say("Deleted %d files (%s)." % (files, human(n)))


def cmd_status(args):
    def line(name):
        if os.path.isdir(name):
            return "%-7s %5d files  %s" % (name + "/", sum(count_files(os.path.join(name, n)) for n in os.listdir(name) if n not in ("README.md", ".gdignore", "MOVED.txt")), human(sum(size_of(os.path.join(name, n)) for n in os.listdir(name) if n not in ("README.md", ".gdignore"))))
        return "%-7s (does not exist yet)" % (name + "/")
    junk, decide, nused = classify()
    say(line(INBOX) + "   (originals kept on purpose)")
    say(line(TRASH) + "   (junk: tools/cleanup.sh empty)")
    say("In scope, unused junk: %d files, %s   (tools/cleanup.sh tidy)" % (len(junk), human(sum(sized(r) for r, _ in junk if os.path.exists(r)))))
    say("In scope, needs a decision: %d files   (tools/cleanup.sh scan)" % len(decide))
    say("In scope, used: %d files." % nused)


COMMANDS = {"scan": cmd_scan, "tidy": cmd_tidy, "keep": cmd_keep, "trash": cmd_trash,
            "restore": cmd_restore, "empty": cmd_empty, "status": cmd_status}


def main():
    if len(sys.argv) < 2 or sys.argv[1] not in COMMANDS:
        say(__doc__)
        sys.exit(2)
    ensure_folders() if sys.argv[1] != "scan" else None
    COMMANDS[sys.argv[1]](sys.argv[2:])


if __name__ == "__main__":
    main()
