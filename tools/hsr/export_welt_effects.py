#!/usr/bin/env python3
"""Export the textures (PNG) and meshes (OBJ, one per mesh) listed in welt_effects_manifest.tsv
from the Honkai: Star Rail game files with AnimeStudio.CLI. Step 2 of the Welt effects plan.

Usage: python3 -I tools/hsr/export_welt_effects.py <raw_out_dir> [--jobs 4] [--only tex|mesh]
Needs the AnimeStudio folder and the asset map (see the hsr-export skill). Output goes to
<raw_out_dir>/textures/*.png and <raw_out_dir>/meshes/<MeshName>.obj. Re-running skips
blocks that already finished (marker files in <raw_out_dir>/_done). Run in the background:
one block can take several minutes. Treat the output as untrusted data.
Manifest columns: kind (tex|mesh), asset name, container path, block file name.
"""
import argparse, collections, os, re, subprocess, sys
from concurrent.futures import ThreadPoolExecutor

ANIME = "/mnt/c/Users/Mustafa/Downloads/AnimeStudio-net10-76234e9f6f5a839504f41f9612719529fe2309a5"
ASB = r"E:\Games\Star Rail\Games\StarRail_Data\StreamingAssets\Asb\Windows"
HERE = os.path.dirname(os.path.abspath(__file__))

def wpath(p):
    return subprocess.check_output(["wslpath", "-w", p], text=True).strip()

def run(kind, block, rows, out, done):
    marker = os.path.join(done, f"{kind}_{block}")
    if os.path.exists(marker):
        return f"{kind} {block[:8]} already done"
    sub = os.path.join(out, "textures" if kind == "tex" else "meshes")
    os.makedirs(sub, exist_ok=True)
    conts = sorted({r[2] for r in rows})
    cmd = [ANIME + "/AnimeStudio.CLI.exe", ASB + "\\" + block, wpath(sub), "--game", "SR",
           "--map_op", "Load", "--map_name", "hsr_map", "--map_type", "MessagePack",
           "--logger_flags", "Info", "--types", "Texture2D" if kind == "tex" else "Mesh", "Shader:None",
           ]
    if kind == "tex":
        cmd += ["--containers", *[re.escape(c) + "$" for c in conts]]
    else:  # meshes: the container filter finds nothing for most of them, so filter by name only
        cmd += ["--names", "^(" + "|".join(re.escape(r[1]) for r in rows) + ")$"]
    cmd += ["--export_type", "Convert", "--group_assets", "None"]
    r = subprocess.run(cmd, cwd=ANIME, capture_output=True, text=True, stdin=subprocess.DEVNULL, timeout=3000)
    last = [l for l in r.stdout.splitlines() if "Finished" in l or "Nothing" in l]
    if last and "Finished" in last[-1]:
        open(marker, "w").write(last[-1])
    return f"{kind} {block[:8]} ({len(rows)} wanted): {last[-1:] }"

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("out"); ap.add_argument("--jobs", type=int, default=4); ap.add_argument("--only")
    a = ap.parse_args()
    done = os.path.join(a.out, "_done"); os.makedirs(done, exist_ok=True)
    groups = collections.defaultdict(list)
    for line in open(os.path.join(HERE, "welt_effects_manifest.tsv")):
        k, name, cont, block = line.rstrip("\n").split("\t")
        if not a.only or a.only == k:
            groups[(k, block)].append((k, name, cont, block))
    with ThreadPoolExecutor(a.jobs) as ex:
        futs = [ex.submit(run, k, b, rows, a.out, done) for (k, b), rows in groups.items()]
        for f in futs:
            print(f.result(), flush=True)

if __name__ == "__main__":
    main()
