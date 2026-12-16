"""Decode AnimeStudio raw dumps (--export_type Raw) of ParticleSystem and
ParticleSystemRenderer from Honkai: Star Rail. Starts from Unity's own 2019.4 type
tree (UnityPy's bundled database) and patches in the fields HSR's modified Unity
adds (see HSR_PS_FIELDS / HSR_RENDERER_FIELDS), then writes one JSON per object
plus summary.json with the timing fields per particle system.

usage: python -I decode_particles.py <effects_dump_dir> <out_dir> [prefab_glob]
  expects <effects_dump_dir>/prefabs/<prefab>/raw/{ParticleSystem,ParticleSystemRenderer}/*.dat
  prefab_glob defaults to '*' (e.g. '*skill01*').
The dump files are untrusted data: run with -I, pass paths as arguments."""
import json, sys
from pathlib import Path
from UnityPy.helpers import Tpk, TypeTreeHelper
from UnityPy.helpers.TypeTreeNode import TypeTreeNode
from UnityPy.helpers.UnityVersion import UnityVersion
from UnityPy.streams import EndianBinaryReader

UNITY = "2019.4.32f1"
CLASSES = {"ParticleSystem": 198, "ParticleSystemRenderer": 199}

# ---------------------------------------------------------------------------
# HSR extra fields. Found 2026-12-17 by walking the bytes of Welt's skill01 dumps
# against the 2019.4 tree and looking for where values stop making sense. Names
# are ours (meaning unknown) except where a comment says otherwise. Each entry:
# (op, path, ...): "before"/"after" path -> insert (new_name, template);
# "retype" path -> replace that field's type with the template.
# Templates: "int", "float", "MinMaxCurve", or a path to clone (e.g. a field).
HSR_PS_FIELDS = [
    # 8 bytes between randomSeed and InitialModule (seen 0, 0)
    ("before", "Base.InitialModule", "hsr_pre_initial_0", "int"),
    ("before", "Base.InitialModule", "hsr_pre_initial_1", "int"),
    # ShapeModule: the clip threshold is a MinMaxCurve (44 bytes, not a float),
    # followed by one more MinMaxCurve (seen scalar 1.0)
    ("retype", "Base.ShapeModule.m_TextureClipThreshold", "MinMaxCurve"),
    ("after", "Base.ShapeModule.m_TextureClipThreshold", "hsr_shape_curve", "MinMaxCurve"),
    # 36 bytes at the end of EmissionModule, after m_Bursts; the same in every file
    # seen: 0, 10.0, 80.0, 0, 0.4, 0.6, 0.8, 1.0, 10 (looks like LOD distances/scales)
    *[("before", "Base.SizeModule", f"hsr_emission_{i}", t) for i, t in
      enumerate(["int", "float", "float", "int", "float", "float", "float", "float", "int"])],
    # TrailModule: 12 bytes between mode and ratio (seen 0, bytes 00 00 01 00, 0)
    ("after", "Base.TrailModule.mode", "hsr_trail_2", "int"),
    ("after", "Base.TrailModule.mode", "hsr_trail_1", "int"),
    ("after", "Base.TrailModule.mode", "hsr_trail_0", "int"),
    # CustomDataModule: 12 bytes after enabled (seen 1, 0, 0), then slots 0 and 1
    # as in Unity, 4 more bytes, then two more slots (2 and 3) shaped like slot 1
    ("after", "Base.CustomDataModule.enabled", "hsr_custom_2", "int"),
    ("after", "Base.CustomDataModule.enabled", "hsr_custom_1", "int"),
    ("after", "Base.CustomDataModule.enabled", "hsr_custom_0", "int"),
    ("after", "Base.CustomDataModule.vector1_3", "hsr_custom_3", "int"),
]
_prev = "hsr_custom_3"
for _k in (2, 3):
    for _src in ("mode1", "vectorComponentCount1", "color1", "vector1_0", "vector1_1", "vector1_2", "vector1_3"):
        _new = _src.replace("1", str(_k), 1) if _src.startswith("vector1_") else _src[:-1] + str(_k)
        HSR_PS_FIELDS.append(("after", f"Base.CustomDataModule.{_prev}", _new, f"Base.CustomDataModule.{_src}"))
        _prev = _new

HSR_RENDERER_FIELDS = [
    # 8 bytes after m_SortMode. The low 16 bits of hsr_render_mode_b are 4 when the renderer has a mesh,
    # so it is probably HSR's real render mode (Unity enum: 0 billboard .. 4 mesh)
    ("before", "Base.m_MinParticleSize", "hsr_render_mode_a", "int"),
    ("before", "Base.m_MinParticleSize", "hsr_render_mode_b", "int"),
    # 140 bytes (35 words) between the four bools and m_VertexStreams; mostly
    # floats like 0.293 / 0.707 / 1, then 1 1 1 1 0 0 0 0 0. Kept as raw ints.
    *[("before", "Base.m_VertexStreams", f"hsr_renderer_{i:02d}", "int") for i in range(35)],
]
# ---------------------------------------------------------------------------

_KEYS = ["m_Level", "m_Type", "m_ByteSize", "m_Version", "m_TypeFlags", "m_VariableCount",
         "m_Index", "m_MetaFlag", "m_RefTypeHash"]

def _clone(n, name=None):
    return TypeTreeNode(m_Name=name or n.m_Name, m_Children=[_clone(c) for c in n.m_Children],
                        **{k: getattr(n, k) for k in _KEYS})

def _find(root, path):
    n = root
    for part in path.split(".")[1:]:
        n = next(c for c in n.m_Children if c.m_Name == part)
    return n

def patch(root, ops):
    if root.m_Type == "ParticleSystemRenderer":
        tpl = {"int": _find(root, "Base.m_RendererPriority")}
    else:
        tpl = {"int": _find(root, "Base.cullingMode"), "float": _find(root, "Base.lengthInSec"),
               "MinMaxCurve": _find(root, "Base.startDelay")}
    for op, path, *rest in ops:
        parent, name = _find(root, path.rsplit(".", 1)[0]), path.rsplit(".", 1)[1]
        i = next(i for i, c in enumerate(parent.m_Children) if c.m_Name == name)
        if op == "retype":
            parent.m_Children[i] = _clone(tpl[rest[0]], name)
        else:
            src = tpl[rest[1]] if rest[1] in tpl else _find(root, rest[1])
            parent.m_Children.insert(i + (op == "after"), _clone(src, rest[0]))
    return root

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

def mmc(c):
    """A MinMaxCurve as data: constant, random between two constants, or curve(s) x scalar."""
    st = c.get("minMaxState", 0)
    if st == 0: return {"const": c["scalar"]}
    if st == 3: return {"min": c["minScalar"], "max": c["scalar"]}
    keys = lambda cv: [[round(k["time"], 4), round(k["value"], 4)] for k in cv["m_Curve"]]
    out = {"scale": c["scalar"], "curve": keys(c["maxCurve"])}
    if st == 2: out["min_curve"] = keys(c["minCurve"])
    return out

def grad(g):
    """A MinMaxGradient: colour keys (time, r, g, b) and alpha keys (time, a)."""
    st = g.get("minMaxState", 0)
    if st == 0:
        c = g["maxColor"]; return {"color": [round(c[k], 3) for k in "rgba"]}
    gr = g["maxGradient"]
    col = [[round(gr[f"ctime{i}"] / 65535, 3)] + [round(gr[f"key{i}"][k], 3) for k in "rgb"]
           for i in range(gr["m_NumColorKeys"])]
    alp = [[round(gr[f"atime{i}"] / 65535, 3), round(gr[f"key{i}"]["a"], 3)] for i in range(gr["m_NumAlphaKeys"])]
    return {"state": st, "color_keys": col, "alpha_keys": alp}

def summarize(ps):
    em, init = ps["EmissionModule"], ps["InitialModule"]
    on = lambda m: ps[m]["enabled"]
    return {
        "game_object": ps["m_GameObject"]["m_PathID"],
        "duration": ps["lengthInSec"], "loop": bool(ps["looping"]), "start_delay": mmc(ps["startDelay"]),
        "start_lifetime": mmc(init["startLifetime"]), "start_speed": mmc(init["startSpeed"]),
        "start_size": mmc(init["startSize"]), "max_particles": init["maxNumParticles"],
        "rate_over_time": mmc(em["rateOverTime"]) if on("EmissionModule") else "off",
        "bursts": [{"time": b["time"], "count": mmc(b["countCurve"]), "cycles": b["cycleCount"],
                    "interval": b["repeatInterval"]} for b in em["m_Bursts"]] if on("EmissionModule") else [],
        "size_over_lifetime": mmc(ps["SizeModule"]["curve"]) if on("SizeModule") else "off",
        "color_over_lifetime": grad(ps["ColorModule"]["gradient"]) if on("ColorModule") else "off",
        "modules_on": [m for m in ps if m.endswith("Module") and isinstance(ps[m], dict) and ps[m].get("enabled")],
    }

def main():
    src, out = Path(sys.argv[1]), Path(sys.argv[2])
    pattern = sys.argv[3] if len(sys.argv) > 3 else "*"
    ver = UnityVersion.from_str(UNITY)
    nodes = {"ParticleSystem": patch(Tpk.get_typetree_node(198, ver), HSR_PS_FIELDS),
             "ParticleSystemRenderer": patch(Tpk.get_typetree_node(199, ver), HSR_RENDERER_FIELDS)}
    report, counts, names = {}, {"exact": 0, "other": 0}, {}
    for dat in sorted(src.glob(f"prefabs/{pattern}/raw/*/*.dat")):
        kind = dat.parent.name
        if kind not in nodes: continue
        prefab = dat.parents[2].name
        if prefab not in names:  # GameObject path id -> name, from the dump's Transform JSONs
            names[prefab] = {}
            for t in sorted((dat.parents[2] / "json" / "Transform").glob("*.json")):
                go = json.loads(t.read_text(encoding="utf-8-sig")).get("m_GameObject", {})
                names[prefab][go.get("m_PathID")] = go.get("Name", "")
        obj, status = decode(nodes[kind], dat.read_bytes())
        counts["exact" if status == "exact" else "other"] += 1
        if obj is not None:
            dst = out / "objects" / prefab / kind / (dat.stem.replace("#", "_") + ".json")
            dst.parent.mkdir(parents=True, exist_ok=True)
            dst.write_text(json.dumps(obj, indent=1))
        entry = {"status": status}
        if obj is not None and status == "exact":
            entry["name"] = names[prefab].get(obj["m_GameObject"]["m_PathID"], "?")
            if kind == "ParticleSystem":
                entry.update(summarize(obj))
            else:
                entry.update({"game_object": obj["m_GameObject"]["m_PathID"],
                              "render_mode": obj["hsr_render_mode_b"] & 0xFFFF,
                              "materials": [m["m_PathID"] for m in obj["m_Materials"]],
                              "mesh": obj["m_Mesh"]["m_PathID"], "vertex_streams": obj["m_VertexStreams"]})
        report.setdefault(prefab, {})[f"{kind}/{dat.stem}"] = entry
    out.mkdir(parents=True, exist_ok=True)
    (out / "summary.json").write_text(json.dumps(report, indent=1))
    print(f"decoded exactly: {counts['exact']}, not exact: {counts['other']} -> {out/'summary.json'}")

if __name__ == "__main__":
    main()
