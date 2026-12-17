#!/usr/bin/env python3
"""Put Unity text animation clips (.anim, YAML) onto a rigged .glb, so the normal clip importer can read them.

Made for Honkai: Star Rail exports from AnimeStudio (the hsr-export skill): the model FBX and the clips come from
the same Unity skeleton, so bones are matched by NAME (the last part of the curve path) or, when a clip only
has "path_<number>" names, by the CRC32 hash of the bone path ("Main/Root_M/Hip_L").

    python3 -I tools/anim/unity_anim_to_glb.py <rigged.glb> <out.glb> <clip.anim> [<clip.anim> ...] [--fps 30]
                                               [--strip-prefix REGEX] [--skip REGEX] [--skip-bones Main,Other]

- <rigged.glb>  the model after `tools/pipeline.sh convert <id>` (pipeline/<id>/work/<id>_rigged.glb)
- <out.glb>     the same model with ONE glTF animation per clip, named after the clip with the
                "Avatar_<Name>_<NN>_" prefix removed (e.g. Ani_Hit_L, Adv_Ani_Run)
- Clips are sampled at --fps (default 30; Unity clips are usually 60) and tracks that never move are cut
  to two equal keys. Camera clips and clips that match no bone of the rig are skipped and reported.
- Axis mapping (found by comparing frame 0 of a clip with the rig's rest pose, Welt 2026-12-12):
  Unity is left handed, the glb was written from the same data mirrored on x:
  position (x, y, z) -> (-x, y, z);   rotation quaternion (x, y, z, w) -> (x, -y, -z, w).
  Check a new character with `tools/anim/sheet.sh` before trusting it.
- Tracks on the top bone `Main` are dropped (--skip-bones): in the glb that node carries a 90 degree up-axis turn added by
  Blender, which the Unity data does not know about. Keeping its track stands the character on its back. (Welt, 2026-12-12)
- Unity files are untrusted data: this script only reads them as text, it never runs anything from them.
"""
import json
import os
import re
import struct
import sys
import zlib


def read_glb(path):
    with open(path, "rb") as f:
        data = f.read()
    magic, _ver, _len = struct.unpack("<4sII", data[:12])
    if magic != b"glTF":
        sys.exit("not a .glb: " + path)
    off = 12
    js = None
    binary = b""
    while off < len(data):
        n, kind = struct.unpack("<I4s", data[off:off + 8])
        chunk = data[off + 8:off + 8 + n]
        if kind == b"JSON":
            js = json.loads(chunk)
        elif kind == b"BIN\x00":
            binary = chunk
        off += 8 + n
    return js, binary


def write_glb(path, js, binary):
    jb = json.dumps(js, separators=(",", ":")).encode()
    jb += b" " * (-len(jb) % 4)
    binary += b"\x00" * (-len(binary) % 4)
    total = 12 + 8 + len(jb) + 8 + len(binary)
    with open(path, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, total))
        f.write(struct.pack("<I4s", len(jb), b"JSON") + jb)
        f.write(struct.pack("<I4s", len(binary), b"BIN\x00") + binary)


KEY = re.compile(r"value: \{x: ([^,]+), y: ([^,]+), z: ([^,}]+)(?:, w: ([^}]+))?\}")
SECTIONS = {"m_RotationCurves:": "rot", "m_PositionCurves:": "pos", "m_ScaleCurves:": "scl"}


def parse_anim(path):
    """-> (clip name, {'rot': {path: [(t, [x,y,z,w])]}, 'pos': {...}, 'scl': {...}})"""
    name = os.path.splitext(os.path.basename(path))[0]
    sec = None
    cur = []
    t = 0.0
    out = {"rot": {}, "pos": {}, "scl": {}}
    with open(path, "r", errors="replace") as f:
        for line in f:
            if line.startswith("  m_Name:"):
                name = line.split(":", 1)[1].strip() or name
            if line.startswith("  m_"):
                sec = SECTIONS.get(line.strip())
                cur = []
                continue
            if sec is None:
                continue
            s = line.strip()
            if s.startswith("time:"):
                t = float(s[5:])
            elif s.startswith("value:"):
                m = KEY.match(s)
                if m:
                    cur.append((t, [float(g) for g in m.groups() if g is not None]))
            elif s.startswith("path:"):
                out[sec][s[5:].strip()] = cur
                cur = []
    return name, out


def resample(keys, fps):
    """Keep about one key per 1/fps seconds, always the first and last. Unity keys are dense already."""
    if len(keys) <= 2:
        return keys
    step = 1.0 / fps
    res = [keys[0]]
    nxt = step
    for k in keys[1:-1]:
        if k[0] + 1e-6 >= nxt:
            res.append(k)
            nxt = k[0] + step * 0.999
    res.append(keys[-1])
    return res


def is_constant(vals, eps=1e-5):
    first = vals[0]
    return all(all(abs(a - b) < eps for a, b in zip(v, first)) for v in vals)


def fix_quat_sign(vals):
    """Make neighbouring quaternions point the same way so the player does not spin the long way round."""
    out = [vals[0]]
    for v in vals[1:]:
        p = out[-1]
        if sum(a * b for a, b in zip(p, v)) < 0:
            v = [-a for a in v]
        out.append(v)
    return out


def main():
    argv = sys.argv[1:]
    fps = 30.0
    strip = r"^(?:Avatar_[A-Za-z0-9]+_\d+_|Monster_.+?_\d\d_)"  # hero clips, or monster clips (Monster_AML_Minion03_00_Ani_X)
    skip = r"(?i)camera"
    skip_bones = {"Main"}
    pos = []
    i = 0
    while i < len(argv):
        if argv[i] == "--fps":
            fps = float(argv[i + 1])
            i += 2
        elif argv[i] == "--strip-prefix":
            strip = argv[i + 1]
            i += 2
        elif argv[i] == "--skip-bones":
            skip_bones = set(argv[i + 1].split(","))
            i += 2
        elif argv[i] == "--skip":
            skip = argv[i + 1]
            i += 2
        else:
            pos.append(argv[i])
            i += 1
    if len(pos) < 3:
        print(__doc__)
        sys.exit(2)
    rig, dst, clips = pos[0], pos[1], pos[2:]
    js, binary = read_glb(rig)
    binary = bytearray(binary)
    by_name = {}
    for idx, n in enumerate(js["nodes"]):
        by_name.setdefault(n.get("name", ""), idx)
    # Clips from AnimeStudio often name a bone only by a hash, "path_<number>": the CRC32 of the bone's path from
    # the skeleton root ("Main/Root_M/Hip_L"). So hash the path from every ancestor down to every node.
    parent = {}
    for idx, n in enumerate(js["nodes"]):
        for c in n.get("children", []):
            parent[c] = idx
    by_hash = {}
    for idx in range(len(js["nodes"])):
        chain, j = [], idx
        while j is not None:
            chain.append(js["nodes"][j].get("name", ""))
            j = parent.get(j)
        chain.reverse()
        for start in range(len(chain)):
            by_hash.setdefault(zlib.crc32("/".join(chain[start:]).encode()), idx)

    def find_bone(cpath):
        m = re.fullmatch(r"path_(\d+)", cpath)
        if m:
            return by_hash.get(int(m.group(1)))
        return by_name.get(cpath.split("/")[-1])

    js.setdefault("bufferViews", [])
    js.setdefault("accessors", [])
    js["animations"] = []
    time_cache = {}

    def add_accessor(values, ctype, minmax=False):
        while len(binary) % 4:
            binary.append(0)
        start = len(binary)
        flat = [x for v in values for x in (v if isinstance(v, (list, tuple)) else [v])]
        binary.extend(struct.pack("<%df" % len(flat), *flat))
        js["bufferViews"].append({"buffer": 0, "byteOffset": start, "byteLength": len(flat) * 4})
        acc = {"bufferView": len(js["bufferViews"]) - 1, "componentType": 5126, "count": len(values), "type": ctype}
        if minmax:
            acc["min"] = [min(values)]
            acc["max"] = [max(values)]
        js["accessors"].append(acc)
        return len(js["accessors"]) - 1

    def time_accessor(times):
        key = tuple(round(t, 6) for t in times)
        if key not in time_cache:
            time_cache[key] = add_accessor(list(key), "SCALAR", True)
        return time_cache[key]

    used = {}
    for path in clips:
        name, data = parse_anim(path)
        short = re.sub(strip, "", name)
        if re.search(skip, name):
            print("skip (camera clip):", name)
            continue
        samplers, channels = [], []
        length = max([k[-1][0] for sec in data.values() for k in sec.values() if k] or [0])
        missing = set()
        for sec, target, ctype in (("rot", "rotation", "VEC4"), ("pos", "translation", "VEC3"), ("scl", "scale", "VEC3")):
            for cpath, keys in data[sec].items():
                if not keys:
                    continue
                node = find_bone(cpath)
                if node is not None and js["nodes"][node].get("name") in skip_bones:
                    continue
                if node is None:
                    missing.add(cpath)
                    continue
                keys = resample(keys, fps)
                times = [k[0] for k in keys]
                vals = [k[1] for k in keys]
                if sec == "rot":
                    vals = fix_quat_sign([[v[0], -v[1], -v[2], v[3]] for v in vals])
                elif sec == "pos":
                    vals = [[-v[0], v[1], v[2]] for v in vals]
                if is_constant(vals):
                    times, vals = [0.0, max(length, 0.0333)], [vals[0], vals[0]]
                samplers.append({"input": time_accessor(times), "output": add_accessor(vals, ctype), "interpolation": "LINEAR"})
                channels.append({"sampler": len(samplers) - 1, "target": {"node": node, "path": target}})
        if not channels:
            print("skip (no bone matches the rig):", name)
            continue
        used[short] = used.get(short, 0) + 1
        js["animations"].append({"name": short if used[short] == 1 else "%s_%d" % (short, used[short]),
                                 "samplers": samplers, "channels": channels})
        print("%-40s %5.2fs  %3d tracks%s" % (short, length, len(channels),
              ("   (no bone for %d paths)" % len(missing)) if missing else ""))
    js["buffers"] = [{"byteLength": len(binary)}]
    os.makedirs(os.path.dirname(os.path.abspath(dst)), exist_ok=True)
    write_glb(dst, js, bytes(binary))
    print("wrote %s with %d animations" % (dst, len(js["animations"])))


if __name__ == "__main__":
    main()
