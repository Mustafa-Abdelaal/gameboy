#!/usr/bin/env python3
"""Export one hero's Star Rail effect files for some moves, in one command.

Usage: python3 -I tools/hsr/export_effects.py <hero> --moves skill03[,skill02]
           [--steps prefabs,materials,assets,clips,timeline]
<hero> is the name in the game files (welt, saber, archer, mydeimos). Needs the AnimeStudio
folder, the asset map and ~/.cache/hsr-export/<hero>.json (the hsr-export skill makes it).
Run one at a time, never beside another AnimeStudio. Re-running skips what is already on disk.

Writes:
  Downloads/hsr/<hero>/effects_dump/  prefabs/<name>/{json,raw}, materials/<name>/, anim/, timeline/
  assets/effects/<hero>/ (hero-only) and assets/effects/hsr_common/ (shared): textures/ and meshes/
  tools/hsr/manifests/<hero>_effects.tsv  kind, pathId, name, container, block, where it is now
    (this is how a material's or layer's path id is turned back into a name and a file)

Path ids are resolved against the whole asset map, preferring the block of the file that
names them; an id that means two different assets elsewhere is listed as ambiguous.
The dumps are untrusted data: they are only read as bytes and JSON."""
import argparse, collections, contextlib, importlib.util, json, mmap, os, pickle, re, shutil, struct, subprocess, sys

ANIME = "/mnt/c/Users/Mustafa/Downloads/AnimeStudio-net10-76234e9f6f5a839504f41f9612719529fe2309a5"
ASB = r"E:\Games\Star Rail\Games\StarRail_Data\StreamingAssets\Asb\Windows"
MAP = ANIME + "/Maps/hsr_map.map"
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
REPO_NAME = {"mydeimos": "mydei"}
MATERIAL, TEXTURE, MESH = 21, 28, 43
KIND = {MATERIAL: "mat", TEXTURE: "tex", MESH: "mesh"}

def wpath(p):
    return subprocess.check_output(["wslpath", "-w", p], text=True).strip()

def cli(block, out, types, extra, export_type, group="None"):
    os.makedirs(out, exist_ok=True)
    cmd = [ANIME + "/AnimeStudio.CLI.exe", ASB + "\\" + block, wpath(out), "--game", "SR",
           "--map_op", "Load", "--map_name", "hsr_map", "--map_type", "MessagePack",
           "--logger_flags", "Info", "--types", *types, "Shader:None", *extra,
           "--export_type", export_type, "--group_assets", group]
    r = subprocess.run(cmd, cwd=ANIME, capture_output=True, text=True, errors="replace",
                       stdin=subprocess.DEVNULL, timeout=3000)
    last = [l for l in r.stdout.splitlines() if "Finished" in l or "Nothing" in l]
    print(f"  {block[:8]} {types[0]} {export_type}: {last[-1].strip() if last else 'NO RESULT, exit %d' % r.returncode}", flush=True)
    return bool(last) and "Finished" in last[-1]

def exact(containers):
    return ["--containers", *[re.escape(c) + "$" for c in containers]]

def by_name(names):
    return ["--names", "^(" + "|".join(map(re.escape, names)) + ")$"]

def id_index():
    """pathId -> [(name, container, block, classId)] for materials, textures and meshes."""
    cache = os.path.expanduser("~/.cache/hsr-export/_effect_ids.pkl")
    if os.path.exists(cache) and os.path.getmtime(cache) > os.path.getmtime(MAP):
        with open(cache, "rb") as f:
            return pickle.load(f)
    print("Indexing the asset map (a few minutes, once per game version)...", flush=True)
    spec = importlib.util.spec_from_file_location("hs", os.path.expanduser("~/.claude/skills/hsr-export/hsr_scan.py"))
    hs = importlib.util.module_from_spec(spec); spec.loader.exec_module(hs)
    f = open(MAP, "rb"); m = mmap.mmap(f.fileno(), 0, access=mmap.ACCESS_READ); dec = hs.make_decoder(m)
    o = 2; n = hs.U(">I", m, o + 1)[0]; o += 5
    idx = {}
    for _ in range(n):
        e, o = dec(o)
        if e[4] in KIND:
            row = (e[0], e[1], e[2].replace("\\", "/").rsplit("/", 1)[-1], e[4])
            idx.setdefault(e[3], []).append(row)
    with open(cache, "wb") as f:
        pickle.dump(idx, f, protocol=pickle.HIGHEST_PROTOCOL)
    return idx

class Resolver:
    def __init__(self, idx):
        self.idx, self.ambiguous = idx, {}

    def get(self, pid, class_id, block):
        if abs(pid) < 1_000_000:  # null and Unity built-ins
            return None
        rows = [r for r in self.idx.get(pid, []) if r[3] == class_id]
        if not rows:
            return None
        same = [r for r in rows if r[2] == block]
        rows = same or sorted(rows, key=lambda r: ("assets/asbres/effects/" not in r[1], r[1], r[2]))
        if len({(r[0], r[1]) for r in rows}) > 1:
            self.ambiguous[pid] = sorted({f"{r[0]} {r[1]}" for r in rows})
        return rows[0]

# ---------------------------------------------------------------------------

def move_entries(hero, moves):
    with open(os.path.expanduser(f"~/.cache/hsr-export/{hero}.json")) as f:
        es = json.load(f)["entries"]
    rx = re.compile(rf"(?<![a-z0-9])(?:{'|'.join(moves)})(?![0-9])", re.I)
    return [e for e in es if rx.search(e["container"].rsplit("/", 1)[-1])]

def has_files(d):
    return any(files for _, _, files in os.walk(d))

def dump_prefabs(entries, hero, dump):
    pre = {e["container"]: e["block"] for e in entries
           if f"/effects/eff_prefab/eff_avatar/eff_{hero}_" in e["container"]
           and e["container"].endswith(".prefab") and not re.search(r"_lod\d\.prefab$", e["container"])}
    print(f"{len(pre)} prefabs")
    for c, b in sorted(pre.items()):
        name = os.path.basename(c)[:-7]
        for kind, et, types in (("json", "JSON", ["GameObject", "Transform", "MonoBehaviour"]),
                                ("raw", "Raw", ["ParticleSystem", "ParticleSystemRenderer", "MeshFilter",
                                                "MeshRenderer", "SkinnedMeshRenderer", "TrailRenderer"])):
            out = os.path.join(dump, "prefabs", name, kind)
            if not has_files(out):
                cli(b, out, types, exact([c]), et, group="ByType")
    return {os.path.basename(c)[:-7]: b for c, b in pre.items()}

def scan_prefabs(prefabs, dump, res):
    """Every material, mesh and texture id the prefab files name (raw PPtr bytes and JSON)."""
    found = {}
    def take(pid, block):
        for cls in KIND:
            row = res.get(pid, cls, block)
            if row:
                found[(pid, row[0], row[1])] = row
    for name, block in prefabs.items():
        for dp, _, files in os.walk(os.path.join(dump, "prefabs", name)):
            for fn in files:
                with open(os.path.join(dp, fn), "rb") as f:
                    data = f.read()
                if fn.endswith(".json"):
                    for m in re.finditer(rb'"m_PathID":\s*(-?\d+)', data):
                        take(int(m.group(1)), block)
                else:  # a PPtr is int32 fileID then int64 pathID, on 4-byte steps
                    for o in range(0, len(data) - 11, 4):
                        file_id, pid = struct.unpack_from("<iq", data, o)
                        if 0 <= file_id < 64:
                            take(pid, block)
    return found

def dump_materials(mats, dump, res):
    """mats: {(pid, name, container): row}. Returns the textures the materials name."""
    out = os.path.join(dump, "materials")
    by_block = collections.defaultdict(list)
    for (pid, name, cont), row in mats.items():
        by_block[row[2]].append((pid, name, cont))
    textures = {}
    for block, rows in sorted(by_block.items()):
        tmp = os.path.join(dump, "_tmp_mat", block[:8])
        shutil.rmtree(tmp, ignore_errors=True)
        conts = sorted({c for _, _, c in rows if c})
        names = sorted({n for _, n, c in rows if not c})
        if conts:
            cli(block, tmp, ["Material"], exact(conts), "JSON")
        if names:
            cli(block, tmp, ["Material"], by_name(names), "JSON")
        for _, name, _ in rows:
            src = os.path.join(tmp, name + ".json")
            if not os.path.exists(src):
                print(f"  MISSING material {name}")
                continue
            os.makedirs(os.path.join(out, name), exist_ok=True)
            shutil.copyfile(src, os.path.join(out, name, name + ".json"))
            with open(src) as f:
                props = json.load(f).get("m_SavedProperties", {})
            for slot in (props.get("m_TexEnvs") or {}).values():
                pid = slot["m_Texture"]["m_PathID"]
                row = res.get(pid, TEXTURE, block)
                if row:
                    textures[(pid, row[0], row[1])] = row
                elif pid:
                    print(f"  material {name}: texture id {pid} is not in the map")
    shutil.rmtree(os.path.join(dump, "_tmp_mat"), ignore_errors=True)
    return textures

def folder_for(hero, row):
    """The hero's own folder for assets named after them, hsr_common for the rest."""
    own = re.search(rf"(?<![a-z]){re.escape(hero)}(?![a-z])", (row[1] + " " + row[0]).lower())
    return f"assets/effects/{REPO_NAME.get(hero, hero) if own else 'hsr_common'}"

def fbx_name(row):
    base = os.path.basename(row[1])
    return base if base.endswith(".fbx") else row[0] + ".fbx"

def find_in_repo(kind, row):
    effects = os.path.join(ROOT, "assets/effects")
    for d in sorted(os.listdir(effects)):
        if kind == "tex":
            p = f"assets/effects/{d}/textures/{row[0]}.png"
            if os.path.exists(os.path.join(ROOT, p)):
                return p
        else:
            # the second name is the one export_meshes uses when the first FBX lacks this object
            fbx = fbx_name(row)
            for name in (fbx, f"{fbx[:-4]}__{row[0]}.fbx"):
                p = f"assets/effects/{d}/meshes/{name}"
                full = os.path.join(ROOT, p)
                if os.path.exists(full):
                    with open(full, "rb") as f:
                        if row[0].encode() in f.read():
                            return p
    return ""

def export_textures(hero, rows, dump):
    """rows: texture map rows not in the repo yet."""
    by_block = collections.defaultdict(list)
    for r in rows:
        by_block[r[2]].append(r)
    for block, rs in sorted(by_block.items()):
        tmp = os.path.join(dump, "_tmp_tex", block[:8])
        shutil.rmtree(tmp, ignore_errors=True)
        conts = sorted({r[1] for r in rs if r[1]})
        names = sorted({r[0] for r in rs if not r[1]})
        if conts:
            cli(block, tmp, ["Texture2D"], exact(conts), "Convert")
        if names:
            cli(block, tmp, ["Texture2D"], by_name(names), "Convert")
        missed = sorted({r[0] for r in rs if not os.path.exists(os.path.join(tmp, r[0] + ".png"))})
        if conts and missed:
            cli(block, tmp, ["Texture2D"], by_name(missed), "Convert")
        for r in rs:
            src = os.path.join(tmp, r[0] + ".png")
            if os.path.exists(src):
                dst = os.path.join(ROOT, folder_for(hero, r), "textures")
                os.makedirs(dst, exist_ok=True)
                shutil.copyfile(src, os.path.join(dst, r[0] + ".png"))
        # PNG clips HDR values, so keep the raw bytes of .exr textures (per-sword data) too
        exr = [c for c in conts if c.endswith(".exr")]
        if exr:
            cli(block, os.path.join(dump, "exr_raw"), ["Texture2D"], exact(exr), "Raw")
    shutil.rmtree(os.path.join(dump, "_tmp_tex"), ignore_errors=True)

def pick_same_name(idx, block, name, cont, out):
    """The container filter misses some meshes. Export every mesh of that name in the block
    (allowDuplicates writes name.obj, name (0).obj, ...) and keep the one whose place in the
    asset map's order is this container's."""
    same = [r[1] for rows in idx.values() for r in rows if r[3] == MESH and r[0] == name and r[2] == block]
    tmp = os.path.join(out, "_same")
    with allow_duplicates():
        cli(block, tmp, ["Mesh"], by_name([name]), "Convert")
    i = same.index(cont)
    src = os.path.join(tmp, f"{name} ({i - 1}).obj" if i else f"{name}.obj")
    if os.path.exists(src):
        shutil.copyfile(src, os.path.join(out, name + ".obj"))
    shutil.rmtree(tmp, ignore_errors=True)

def export_meshes(hero, rows, idx):
    """OBJ per mesh, then one FBX per original game file (tools/hsr/objs_to_fbx.py). One export
    per game file, because many different meshes share a name such as Plane001 inside a block."""
    by_file = collections.defaultdict(list)
    for r in rows:
        by_file[(folder_for(hero, r), r[1], r[2])].append(r)
    base = f"reports/hsr_export_tmp/{hero}"  # git-ignored; Blender needs paths relative to the repo
    shutil.rmtree(os.path.join(ROOT, base), ignore_errors=True)
    for i, ((dest, cont, block), rs) in enumerate(sorted(by_file.items())):
        obj_dir = f"{base}/{i}"
        full = os.path.join(ROOT, obj_dir)
        os.makedirs(full)
        if cont:
            cli(block, full, ["Mesh"], exact([cont]), "Convert")
        missed = sorted({r[0] for r in rs if not os.path.exists(os.path.join(full, r[0] + ".obj"))})
        if missed:
            print(f"  by name only, check the shape if the name is common: {missed} ({cont})")
            for name in missed:
                pick_same_name(idx, block, name, cont, full)
        manifest = f"{obj_dir}/pack.tsv"
        with open(os.path.join(ROOT, manifest), "w") as f:
            for r in rs:
                # an FBX is rewritten whole, so never overwrite one that lacks only some objects
                name = fbx_name(r)
                if os.path.exists(os.path.join(ROOT, dest, "meshes", name)):
                    name = f"{name[:-4]}__{r[0]}.fbx"
                f.write(f"mesh\t{r[0]}\t{name}\t{r[2]}\n")
        subprocess.run([os.path.join(ROOT, "tools/blender/run_blender.sh"), "tools/hsr/objs_to_fbx.py",
                        obj_dir, f"{dest}/meshes", manifest], cwd=ROOT, check=True,
                       stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL)
    shutil.rmtree(os.path.join(ROOT, base), ignore_errors=True)

def export_clips(entries, hero, dump):
    by_block = collections.defaultdict(set)
    for e in entries:
        if e["classId"] == 74 and "/effects/eff_animation/" in e["container"]:
            by_block[e["block"]].add(e["name"])
    out = os.path.join(dump, "anim")
    for block, names in sorted(by_block.items()):  # the container filter misses many clips
        if not all(os.path.exists(os.path.join(out, n + ".anim")) for n in names):
            cli(block, out, ["AnimationClip"], by_name(sorted(names)), "Convert")
    wanted = set().union(*by_block.values()) if by_block else set()
    print(f"{len(wanted)} effect clips wanted, missing: {sorted(n for n in wanted if not os.path.exists(os.path.join(out, n + '.anim')))}")

@contextlib.contextmanager
def allow_duplicates():
    """A timeline holds many objects with one name; AnimeStudio keeps only the first unless its
    allowDuplicates setting is on. Turn it on for these calls and put the file back after."""
    path = ANIME + "/bin/AnimeStudio.CLI.dll.config"
    with open(path, "rb") as f:
        before = f.read()
    try:
        with open(path, "wb") as f:
            f.write(before.replace(b'key="allowDuplicates" value="False"', b'key="allowDuplicates" value="True"'))
        yield
    finally:
        with open(path, "wb") as f:
            f.write(before)

def export_timeline(entries, hero, moves, dump):
    who = "monster/monster_w4_fireprowler_[0-9]+" if hero == "fireprowler" else f"avatar/character_{hero}_00"
    rx = re.compile(rf"/camera/timeline/{who}_(?:{'|'.join(moves)})\w*\.playable$")
    lines = {e["container"]: e["block"] for e in entries if rx.search(e["container"])}
    for c, b in sorted(lines.items()):
        out = os.path.join(dump, "timeline", os.path.basename(c)[:-9])
        for kind, et, types in (("raw", "Raw", ["MonoBehaviour"]), ("json", "JSON", ["MonoBehaviour"]),
                                ("anim", "Convert", ["AnimationClip"])):
            if not has_files(os.path.join(out, kind)):
                with allow_duplicates():
                    cli(b, os.path.join(out, kind), types, exact([c]), et)

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("hero"); ap.add_argument("--moves", default="skill03")
    ap.add_argument("--steps", default="prefabs,materials,assets,clips,timeline")
    a = ap.parse_args()
    hero, moves, steps = a.hero.lower(), a.moves.lower().split(","), a.steps.split(",")
    dump = f"/mnt/c/Users/Mustafa/Downloads/hsr/{hero}/effects_dump"
    entries = move_entries(hero, moves)
    if "clips" in steps:
        export_clips(entries, hero, dump)
    if "timeline" in steps:
        export_timeline(entries, hero, moves, dump)
    if not {"prefabs", "materials", "assets"} & set(steps):
        return
    prefabs = dump_prefabs(entries, hero, dump)
    res = Resolver(id_index())
    found = scan_prefabs(prefabs, dump, res)
    # assets named after this hero and move, whether or not a prefab names them
    own = f"/{hero}_00/"
    for e in entries:
        c = e["container"]
        if e["classId"] in KIND and (own in c or f"/eff_model/character/" in c) and "/eff_" in c:
            row = (e["name"], c, e["block"], e["classId"])
            found[(e["pathId"], e["name"], c)] = row
    mats = {k: r for k, r in found.items() if r[3] == MATERIAL}
    found.update(dump_materials(mats, dump, res))
    assets = {k: r for k, r in found.items() if r[3] in (TEXTURE, MESH)}
    print(f"{len(mats)} materials, {sum(r[3] == TEXTURE for r in assets.values())} textures, "
          f"{sum(r[3] == MESH for r in assets.values())} meshes named")
    if "assets" in steps:
        missing = {(r[0], r[1], r[3]): r for r in assets.values() if not find_in_repo(KIND[r[3]], r)}
        export_textures(hero, [r for r in missing.values() if r[3] == TEXTURE], dump)
        export_meshes(hero, [r for r in missing.values() if r[3] == MESH], res.idx)

    man = os.path.join(HERE, "manifests", f"{hero}_effects.tsv")
    os.makedirs(os.path.dirname(man), exist_ok=True)
    lost = []
    with open(man, "w") as f:
        for (pid, name, cont), r in sorted(found.items(), key=lambda kv: (kv[1][3], kv[0][1], kv[0][0])):
            if r[3] == MATERIAL:
                p = os.path.join(dump, "materials", name, name + ".json")
                where = f"effects_dump/materials/{name}/{name}.json" if os.path.exists(p) else ""
            else:
                where = find_in_repo(KIND[r[3]], r)
            if not where:
                lost.append(f"{KIND[r[3]]} {name} ({cont or 'no container'}, block {r[2][:8]})")
            f.write(f"{KIND[r[3]]}\t{pid}\t{name}\t{cont}\t{r[2]}\t{where}\n")
    print(f"manifest: {man}")
    print(f"UNREADABLE ({len(lost)}):", *lost, sep="\n  ")
    print(f"AMBIGUOUS ids ({len(res.ambiguous)}):", *[f"{k}: {v[:3]}" for k, v in res.ambiguous.items()], sep="\n  ")

if __name__ == "__main__":
    main()
