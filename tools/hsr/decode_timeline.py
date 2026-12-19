"""Decode a Honkai: Star Rail ultimate timeline (.playable) from an AnimeStudio dump
(--types MonoBehaviour, --export_type Raw plus JSON) and list every clip on every
track: what it plays, when it starts (seconds on the timeline), how long it runs,
and which group track it sits in.

usage: python3 -I tools/hsr/decode_timeline.py <hero> [--root DIR] [--out FILE]
  <hero>   welt, saber, archer, mydei (mydei's game name is mydeimos)
  --root   folder holding <hero>/effects_dump/timeline/ (default:
           /mnt/c/Users/Mustafa/Downloads/hsr)
  --out    JSON file to write (default: docs/research/results/hsr-ult-timing/
           <hero>_timeline_decoded.json)
Reads every <timeline>/raw/*.dat with its class name from <timeline>/json/*.json.
The dump files are untrusted data: run with -I, pass paths as arguments.

Layout, worked out 2026-12-19 from Welt's and Saber's skill03 timelines. It is Unity
Timeline's own TrackAsset / TimelineClip order (Timeline 1.2 public source) with a
few fields we don't name. Offsets are after the MonoBehaviour header (GameObject
PPtr, m_Enabled, m_Script PPtr, m_Name):
  TrackAsset:   +0x00 m_Version, +0x40 m_Parent PPtr, +0x4c m_Children (count,
                PPtrs), then 2 ints, then m_Clips (count, clips).
  TimelineClip: m_Version(int), m_Start(d), m_ClipIn(d), m_Asset PPtr, m_Duration(d),
                m_TimeScale(d), m_ParentTrack PPtr, ease in/out and blend in/out (4 d),
                m_MixInCurve, m_MixOutCurve (AnimationCurve), blend curve modes (2
                int), m_ExposedParameterNames (strings), m_AnimationCurves PPtr,
                m_Recordable, post/pre extrapolation mode (int) and time (d),
                m_DisplayName.
  PPtr = int32 fileID + int64 pathID. Doubles are not 8-aligned.
A track's own pathID isn't in its file; we learn it from its clips' m_ParentTrack
and, for groups, from their children's m_Parent.

Where an effect is attached (actor, target, stage) is NOT in the timeline: control
clips hold an ExposedReference that the PlayableDirector in the scene resolves. We
report the group track name (Scene01, PostProcess, ...) as the only hint."""
import json, struct, sys
from pathlib import Path

GAME_NAME = {"mydei": "mydeimos"}
TRACK_SUFFIXES = ("Track", "MainCameraRef")  # MainCameraRef is HSR's camera track


class Reader:
    def __init__(self, b):
        self.b, self.p = b, 0

    def i32(self):
        v = struct.unpack_from("<i", self.b, self.p)[0]; self.p += 4; return v

    def f64(self):
        v = struct.unpack_from("<d", self.b, self.p)[0]; self.p += 8; return v

    def pptr(self):
        fid = self.i32(); pid = struct.unpack_from("<q", self.b, self.p)[0]; self.p += 8
        return (fid, pid)

    def string(self):
        n = self.i32()
        if n < 0 or n > 4096 or self.p + n > len(self.b):
            raise ValueError(f"bad string length {n} at {self.p - 4:#x}")
        s = self.b[self.p:self.p + n].decode("utf-8", "replace"); self.p += (n + 3) & ~3
        return s

    def curve(self):
        n = self.i32()
        if n < 0 or n > 1000:
            raise ValueError(f"bad key count {n} at {self.p - 4:#x}")
        self.p += 28 * n + 12  # Keyframe = 7 x 4 bytes; then pre/post infinity, rotation order


def header(r):
    r.pptr(); r.i32(); r.pptr()
    return r.string()


def read_clip(r):
    c = {"version": r.i32(), "start": r.f64(), "clip_in": r.f64(), "asset": r.pptr()[1],
         "duration": r.f64(), "time_scale": r.f64(), "parent": r.pptr()[1],
         "ease_in": r.f64(), "ease_out": r.f64(), "blend_in": r.f64(), "blend_out": r.f64()}
    r.curve(); r.curve(); r.i32(); r.i32()
    for _ in range(r.i32()):
        r.string()
    r.pptr(); r.i32(); r.i32(); r.i32(); r.f64(); r.f64()
    c["name"] = r.string()
    return c


def read_track(b):
    r = Reader(b)
    name = header(r)
    base = r.p
    r.p = base + 0x40
    parent = r.pptr()[1]
    children = [r.pptr()[1] for _ in range(r.i32())]
    r.i32(); r.i32()
    n = r.i32()
    if n < 0 or n > 500:
        raise ValueError(f"bad clip count {n}")
    clips = [read_clip(r) for _ in range(n)]
    return {"name": name, "parent": parent, "children": children, "clips": clips}


def read_timeline(b):
    r = Reader(b)
    name = header(r)
    r.p += 16  # unnamed fields (zeros in every dump seen)
    return name, [r.pptr()[1] for _ in range(r.i32())]


def decode(tdir):
    raw, js = tdir / "raw", tdir / "json"
    tracks, timeline = [], None
    # Objects with very long names get a random file name, different in raw/ and
    # json/, so fall back to matching on m_Name (read from the raw header).
    by_name = {}
    for meta in js.glob("*.json"):
        d = json.loads(meta.read_text())
        by_name.setdefault(d.get("m_Name"), set()).add(d["m_Script"]["Name"])
    for dat in sorted(raw.glob("*.dat")):
        meta = js / (dat.stem + ".json")
        b = dat.read_bytes()
        if meta.exists():
            cls = json.loads(meta.read_text())["m_Script"]["Name"]
        else:
            r = Reader(b)
            try:
                hname = header(r)
            except (ValueError, struct.error):
                hname = ""
            found = by_name.get(hname, set())
            cls = found.pop() if len(found) == 1 else "?"
            if cls == "?" and hname.split("(")[0].endswith("Clip"):
                cls = "clip asset"  # e.g. LightControlClip(Clone)(Clone)...: not a track
            if cls == "?":
                print(f"warning: {dat.name}: class unknown, skipped", file=sys.stderr)
        if cls == "TimelineAsset":
            timeline = read_timeline(b)
        elif cls.endswith(TRACK_SUFFIXES):
            t = read_track(b); t["class"] = cls; t["file"] = dat.name; tracks.append(t)
    ids = {}
    for t in tracks:
        own = {c["parent"] for c in t["clips"]}
        if len(own) == 1:
            ids[own.pop()] = t
    for _ in range(3):  # groups: learn their id from a known child's m_Parent
        for t in tracks:
            for c in t["children"]:
                if c in ids:
                    ids.setdefault(ids[c]["parent"], t)
    def path(t):
        out, seen = [], set()
        while t is not None and id(t) not in seen:
            seen.add(id(t)); p = ids.get(t["parent"])
            if p is not None:
                out.append(p["name"])
            t = p
        return "/".join(reversed(out))
    rows = []
    for t in tracks:
        for c in t["clips"]:
            rows.append({"clip": c["name"], "track": t["name"], "track_class": t["class"],
                         "group": path(t), "start_s": round(c["start"], 4),
                         "length_s": round(c["duration"], 4),
                         "end_s": round(c["start"] + c["duration"], 4),
                         "clip_in_s": round(c["clip_in"], 4), "time_scale": c["time_scale"],
                         "ease_in_s": round(c["ease_in"], 4), "ease_out_s": round(c["ease_out"], 4)})
    rows.sort(key=lambda x: (x["start_s"], x["track"]))
    return (timeline[0] if timeline else tdir.name), rows


def main(argv):
    if not argv or argv[0].startswith("-"):
        print(__doc__); return 2
    hero, root, out = argv[0], Path("/mnt/c/Users/Mustafa/Downloads/hsr"), None
    if "--root" in argv:
        root = Path(argv[argv.index("--root") + 1])
    if "--out" in argv:
        out = Path(argv[argv.index("--out") + 1])
    game = GAME_NAME.get(hero, hero)
    tl_dirs = sorted((root / game / "effects_dump" / "timeline").glob("*"))
    if not tl_dirs:
        print(f"no timeline dump under {root / game / 'effects_dump' / 'timeline'}"); return 1
    result = {}
    for tdir in tl_dirs:
        name, rows = decode(tdir)
        result[name] = rows
        print(f"\n{name}  ({len(rows)} clips; seconds from timeline start)")
        print(f"{'start':>7} {'length':>7}  {'clip (what plays)':<44} {'track':<34} group")
        for x in rows:
            print(f"{x['start_s']:7.3f} {x['length_s']:7.3f}  {x['clip']:<44} "
                  f"{x['track'] + ' [' + x['track_class'].replace('TimelineTrack', '').replace('Track', '') + ']':<34} {x['group']}")
    if out is None:
        out = Path(__file__).resolve().parents[2] / "docs/research/results/hsr-ult-timing" / f"{hero}_timeline_decoded.json"
    out.write_text(json.dumps(result, indent=1) + "\n")
    print(f"\nwrote {out}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
