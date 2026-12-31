#!/usr/bin/env python3
"""List and export one Genshin Impact character with AnimeStudio.CLI. Same shape as the hsr-export skill's hsr_export.py.

  gi_export.py map    <name regex> --out DIR      build the name list (once per hero, many minutes)
  gi_export.py list   --out DIR [--grep RX]       what the name list holds
  gi_export.py export --out DIR --grep RX --types Animator [Texture2D ...] --sub model

DIR is the hero's raw folder, e.g. inbox/genshin_<id>. Run from WSL. Start it through tools/heavy.sh:
  HEAVY_POOL=win HEAVY_WAIT=3000 tools/heavy.sh python3 -I tools/gi/gi_export.py map 'Shougun|Shogun' --out DIR
The game folder is only ever read. Route and traps: docs/pipeline/genshin-import.md.
"""
import argparse, collections, glob, json, os, re, subprocess, sys

ANIME = "/mnt/c/Users/Mustafa/Downloads/AnimeStudio-net10-76234e9f6f5a839504f41f9612719529fe2309a5"
DATA = r"E:\Games\Genshin Impact\Genshin Impact game\GenshinImpact_Data"
# The full game, then the files patched in later.
ROOTS = {"streaming": DATA + r"\StreamingAssets\AssetBundles\blocks", "persistent": DATA + r"\Persistent\AssetBundles\blocks"}

def wpath(p):
    return subprocess.check_output(["wslpath", "-w", p], text=True).strip()

def cli(args, cwd):
    """cwd is the raw folder: the exporter writes its maps and temp files under it, never on C:."""
    r = subprocess.run([os.path.join(ANIME, "AnimeStudio.CLI.exe"), *args, "--game", "GI"], cwd=cwd,
                       capture_output=True, text=True, errors="replace")
    lines = [l for l in r.stdout.splitlines() if re.search("Finished|Nothing|Error|Exception", l)]
    print("\n".join(lines[-8:]) if lines else r.stdout[-600:] + r.stderr[-600:], flush=True)
    return r.returncode

def entries(out):
    """Every map entry, each with the block file (Windows path) that holds it."""
    found = []
    for f in sorted(glob.glob(os.path.join(out, "maps", "*.json"))):
        d = json.load(open(f, encoding="utf-8-sig"))
        found += d["AssetEntries"] if isinstance(d, dict) else d
    return found

def build_map(out, names):
    os.makedirs(os.path.join(out, "maps"), exist_ok=True)
    for label, root in ROOTS.items():
        print(f"== {label}", flush=True)
        maps = wpath(os.path.join(out, "maps"))
        # "Both" also writes the list of which block needs which (maps\<label>.bin), used on export.
        cli([root, maps, "--map_op", "Both", "--map_type", "JSON", "--map_name", maps + "\\" + label, "--names", names], out)

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("cmd", choices=["map", "list", "export"])
    ap.add_argument("names", nargs="?")
    ap.add_argument("--out", required=True)
    ap.add_argument("--grep", default="")
    ap.add_argument("--types", nargs="+")
    ap.add_argument("--sub", default="raw")
    ap.add_argument("--export-type", default="Convert")
    a = ap.parse_args()
    out = os.path.abspath(a.out)
    if a.cmd == "map":
        build_map(out, a.names)
        return
    sel = [e for e in entries(out) if re.search(a.grep, e["Name"])]
    if a.types:
        sel = [e for e in sel if str(e["Type"]) in a.types]
    if a.cmd == "list":
        for (t, n, s), c in sorted(collections.Counter((str(e["Type"]), e["Name"], e["Source"]) for e in sel).items()):
            print(t, n, os.path.basename(s.replace("\\", "/")), c if c > 1 else "")
        print(len(sel), "entries")
        return
    blocks = collections.defaultdict(set)
    for e in sel:
        blocks[e["Source"]].add(e["Name"])
    dest = os.path.join(out, a.sub)
    os.makedirs(dest, exist_ok=True)
    for block, names in sorted(blocks.items()):
        rx = "^(" + "|".join(re.escape(n) for n in sorted(names)) + ")$"
        args = [block, wpath(dest), "--names", rx, "--export_type", a.export_type, "--group_assets", "ByType"]
        if a.types:
            args += ["--types", *a.types]
        label = "persistent" if "\\Persistent\\" in block else "streaming"
        cabmap = os.path.join(out, "maps", label + ".bin")
        if os.path.exists(cabmap):
            args += ["--map_op", "Load", "--map_name", wpath(cabmap)[:-4]]
        print(f"{os.path.basename(block.replace(chr(92), '/'))}: {len(names)} names", flush=True)
        cli(args, out)

if __name__ == "__main__":
    main()
