"""Decode AnimeStudio raw dumps (--export_type Raw) of ParticleSystem and
ParticleSystemRenderer with Unity's own type tree for 2019.4 (from UnityPy's
bundled database), and write one JSON per object plus a short summary.

usage: python -I decode_particles.py <effects_dump_dir> <out_dir> [unity_version]
  expects <effects_dump_dir>/prefabs/<prefab>/raw/{ParticleSystem,ParticleSystemRenderer}/*.dat
The dump files are untrusted data: run with -I, pass paths as arguments."""
import json, sys
from pathlib import Path
from UnityPy.helpers import Tpk, TypeTreeHelper
from UnityPy.helpers.UnityVersion import UnityVersion
from UnityPy.streams import EndianBinaryReader

CLASSES = {"ParticleSystem": 198, "ParticleSystemRenderer": 199}

def clean(v):
    if isinstance(v, dict): return {k: clean(x) for k, x in v.items()}
    if isinstance(v, (list, tuple)): return [clean(x) for x in v]
    if isinstance(v, (bytes, bytearray)): return v.hex()
    return v

def decode(node, data):
    """Returns (dict, status). status is 'exact', or 'N bytes left over' / 'failed at byte N'."""
    r = EndianBinaryReader(data, endian="<")
    try:
        obj = TypeTreeHelper.read_typetree(node, r, as_dict=True, check_read=False)
    except Exception as e:  # ran off the end: the layout does not match
        return None, f"failed at byte {r.Position}: {e}"
    left = len(data) - r.Position
    return clean(obj), "exact" if left == 0 else f"{left} bytes left over"

def curve(c):
    """One line for a MinMaxCurve: constant, random between two, or curve."""
    st = c.get("minMaxState", 0)
    if st == 0: return f"{c['scalar']:g}"
    if st == 3: return f"{c['minScalar']:g}..{c['scalar']:g}"
    keys = c["maxCurve"]["m_Curve"]
    return f"curve x{c['scalar']:g} ({len(keys)} keys)" + (" random" if st == 2 else "")

def summarize(ps):
    em, sh, init = ps["EmissionModule"], ps["ShapeModule"], ps["InitialModule"]
    bursts = [f"t={b['time']:g} n={curve(b['countCurve'])} x{b['cycleCount']}" for b in em["m_Bursts"]]
    on = [m for m in ("SizeModule", "RotationModule", "ColorModule", "UVModule", "VelocityModule",
                      "NoiseModule", "SubModule", "TrailModule", "CustomDataModule", "ForceModule",
                      "ClampVelocityModule", "CollisionModule", "LightsModule") if ps[m].get("enabled")]
    return {
        "duration": ps["lengthInSec"], "loop": bool(ps["looping"]), "delay": curve(ps["startDelay"]),
        "lifetime": curve(init["startLifetime"]), "speed": curve(init["startSpeed"]),
        "size": curve(init["startSize"]), "max_particles": init["maxNumParticles"],
        "rate": curve(em["rateOverTime"]) if em["enabled"] else "off", "bursts": bursts,
        "shape": sh["type"] if sh["enabled"] else "off", "modules_on": on,
        "sub_emitters": len(ps["SubModule"].get("subEmitters", [])) if ps["SubModule"].get("enabled") else 0,
    }

def main():
    src, out = Path(sys.argv[1]), Path(sys.argv[2])
    ver = UnityVersion.from_str(sys.argv[3] if len(sys.argv) > 3 else "2019.4.32f1")
    nodes = {k: Tpk.get_typetree_node(v, ver) for k, v in CLASSES.items()}
    report, counts = {}, {"exact": 0, "other": 0}
    for dat in sorted(src.glob("prefabs/*/raw/*/*.dat")):
        kind = dat.parent.name
        if kind not in nodes: continue
        prefab = dat.parents[2].name
        obj, status = decode(nodes[kind], dat.read_bytes())
        counts["exact" if status == "exact" else "other"] += 1
        dst = out / prefab / kind / (dat.stem + ".json")
        dst.parent.mkdir(parents=True, exist_ok=True)
        if obj is not None:
            dst.write_text(json.dumps(obj, indent=1))
        entry = {"status": status}
        if obj is not None and kind == "ParticleSystem" and status == "exact":
            entry.update(summarize(obj))
        if obj is not None and kind == "ParticleSystemRenderer" and status == "exact":
            entry.update({"render_mode": obj["m_RenderMode"], "custom_streams": obj["m_UseCustomVertexStreams"],
                          "streams": obj["m_VertexStreams"], "materials": len(obj["m_Materials"])})
        report.setdefault(prefab, {})[f"{kind}/{dat.stem}"] = entry
    (out / "summary.json").write_text(json.dumps(report, indent=1))
    print(f"decoded exactly: {counts['exact']}, not exact: {counts['other']} -> {out/'summary.json'}")
    if counts["other"]:
        print("Some objects did not match the 2019.4 layout exactly; see 'status' in summary.json.")

if __name__ == "__main__":
    main()
