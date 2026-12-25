"""Unpack a Fate/Grand Order battle-sprite AssetBundle and render its animations.

A FGO "2.5D sprite" is a flat cut-out puppet: small textured pieces hung on a
skeleton of joints, animated by moving, turning and hiding those joints.

Run (needs UnityPy, Pillow, numpy; the bundle is untrusted data, so use -I):
    python -I tools/pipeline/fgo_sprite_export.py <bundle> <out_dir>
    python -I tools/pipeline/fgo_sprite_export.py <bundle> <out_dir> --no-render

Writes into <out_dir>:
    textures/*.png            texture sheets
    meshes/*.json             vertices, UVs, triangles, joint weights
    hierarchy.json            joint tree with rest pose
    clips/*.json              per-joint position / rotation / scale keys per frame
    events.json, fbxevent.txt hit and step timings (frames at 30 fps)
    other/*.json              materials, controller script, avatar, shader names
    anims/*.webp              one looping preview per clip and costume stage
    preview.html              page showing everything, works offline

Render limits: the game's shader is approximated by back-to-front alpha blending,
and game-side particle effects are not in the bundle.
"""
import argparse
import csv
import html
import io
import json
import os
import struct
import zlib

import numpy as np
import UnityPy
from PIL import Image, ImageDraw
from UnityPy.helpers.MeshHelper import MeshHandler

PIXELS_PER_UNIT = 320
BACKGROUND = (86, 92, 104)
ATTRS = {1: ("position", 3), 2: ("quaternion", 4), 3: ("scale", 3), 4: ("euler", 3)}


def safe(name):
    return "".join(c if c.isalnum() or c in "-_" else "_" for c in name) or "unnamed"


def dump(path, data):
    with open(path, "w", encoding="utf-8") as f:
        json.dump(data, f, ensure_ascii=False, indent=1,
                  default=lambda o: o.hex() if isinstance(o, (bytes, bytearray)) else str(o))


def vec(d):
    return [d[k] for k in "xyzw" if k in d]


class Bundle:
    def __init__(self, path):
        self.env = UnityPy.load(path)
        self.objects = {o.path_id: o for o in self.env.objects}
        self.trees = {}

    def tree(self, pid):
        if pid not in self.trees:
            self.trees[pid] = self.objects[pid].read_typetree()
        return self.trees[pid]

    def of(self, kind):
        return [o for o in self.env.objects if o.type.name == kind]


class Rig:
    """Joint tree under the prefab the game uses (the one with a MonoBehaviour)."""

    def __init__(self, bundle):
        roots = []
        for t in bundle.of("Transform"):
            tr = bundle.tree(t.path_id)
            if tr["m_Father"]["m_PathID"] == 0:
                go = bundle.tree(tr["m_GameObject"]["m_PathID"])
                kinds = [bundle.objects[c["component"]["m_PathID"]].type.name for c in go["m_Component"]]
                roots.append(("MonoBehaviour" in kinds, go["m_Name"] == "chr", t.path_id))
        root = max(roots)[2]
        self.ids, self.names, self.paths, self.parent, self.rest, self.renderers = [], [], [], [], [], []
        stack = [(root, -1, None)]
        while stack:
            tid, parent, path = stack.pop()
            tr = bundle.tree(tid)
            go = bundle.tree(tr["m_GameObject"]["m_PathID"])
            index = len(self.ids)
            self.ids.append(tid)
            self.names.append(go["m_Name"])
            self.paths.append("" if path is None else path)
            self.parent.append(parent)
            q = vec(tr["m_LocalRotation"])
            self.rest.append((np.array(vec(tr["m_LocalPosition"])), q, np.array(vec(tr["m_LocalScale"]))))
            for c in go["m_Component"]:
                comp = bundle.objects[c["component"]["m_PathID"]]
                if comp.type.name == "SkinnedMeshRenderer":
                    self.renderers.append(comp.read_typetree())
            for child in reversed(tr["m_Children"]):
                cid = child["m_PathID"]
                ctr = bundle.tree(cid)
                cname = bundle.tree(ctr["m_GameObject"]["m_PathID"])["m_Name"]
                stack.append((cid, index, cname if not path else f"{path}/{cname}"))
        self.by_id = {tid: i for i, tid in enumerate(self.ids)}
        self.by_hash = {zlib.crc32(p.encode()): i for i, p in enumerate(self.paths)}

    def world(self, pose):
        out = []
        for i, parent in enumerate(self.parent):
            position, rotation, scale = self.rest[i]
            override = pose.get(i, {})
            position = override.get("position", position)
            scale = override.get("scale", scale)
            if "euler" in override:
                matrix = euler_matrix(override["euler"])
            else:
                matrix = quat_matrix(override.get("quaternion", rotation))
            local = np.eye(4)
            local[:3, :3] = matrix * np.asarray(scale)
            local[:3, 3] = position
            out.append(local if parent < 0 else out[parent] @ local)
        return out


def quat_matrix(q):
    x, y, z, w = np.asarray(q) / np.linalg.norm(q)
    return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                     [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                     [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])


def euler_matrix(degrees):
    x, y, z = np.radians(degrees)
    rx = np.array([[1, 0, 0], [0, np.cos(x), -np.sin(x)], [0, np.sin(x), np.cos(x)]])
    ry = np.array([[np.cos(y), 0, np.sin(y)], [0, 1, 0], [-np.sin(y), 0, np.cos(y)]])
    rz = np.array([[np.cos(z), -np.sin(z), 0], [np.sin(z), np.cos(z), 0], [0, 0, 1]])
    return ry @ rx @ rz  # Unity applies Z, then X, then Y


class Clip:
    def __init__(self, tree, rig):
        self.name = tree["m_Name"]
        self.rate = tree["m_SampleRate"]
        muscle = tree["m_MuscleClip"]
        self.length = muscle["m_StopTime"] - muscle["m_StartTime"]
        self.start = muscle["m_StartTime"]
        self.loop = bool(muscle["m_LoopTime"])
        data = muscle["m_Clip"]["data"]
        if data["m_DenseClip"]["m_CurveCount"]:
            raise ValueError(f"{self.name}: dense curves are not supported")
        streamed = data["m_StreamedClip"]
        self.streamed_count = streamed["curveCount"]
        self.constant = data["m_ConstantClip"]["data"]
        self.keys = [[] for _ in range(self.streamed_count)]
        words = streamed["data"]
        raw = struct.pack(f"<{len(words)}I", *words)
        offset = 0
        while offset < len(raw):
            time, count = struct.unpack_from("<fi", raw, offset)
            offset += 8
            for _ in range(count):
                index, *coeff = struct.unpack_from("<i4f", raw, offset)
                offset += 20
                self.keys[index].append((time, coeff))
        self.bindings, self.unresolved = [], 0
        first = 0
        for b in tree["m_ClipBindingConstant"]["genericBindings"]:
            if b["typeID"] != 4 or b["attribute"] not in ATTRS:
                raise ValueError(f"{self.name}: unsupported curve {b['typeID']}/{b['attribute']}")
            kind, size = ATTRS[b["attribute"]]
            joint = rig.by_hash.get(b["path"])
            if joint is None:
                self.unresolved += 1
            else:
                self.bindings.append((joint, kind, first, size))
            first += size

    def value(self, index, time):
        if index >= self.streamed_count:
            return self.constant[index - self.streamed_count]
        keys = self.keys[index]
        best = keys[0]
        for key in keys:
            if key[0] > time + 1e-5:
                break
            best = key
        dt = max(0.0, time - best[0]) if best[0] > -1e30 else 0.0
        a, b, c, d = best[1]
        return ((a * dt + b) * dt + c) * dt + d

    def pose(self, time):
        pose = {}
        for joint, kind, first, size in self.bindings:
            pose.setdefault(joint, {})[kind] = np.array([self.value(first + i, time) for i in range(size)])
        return pose

    def times(self):
        count = max(1, int(round(self.length * self.rate)))
        # a looping clip's last frame equals its first, so leave it out
        total = count if self.loop or count == 1 else count + 1
        return [self.start + i / self.rate for i in range(total)]


class Part:
    """One skinned mesh: the whole set of puppet pieces for a body or weapon."""

    def __init__(self, renderer, bundle, rig):
        mesh = bundle.objects[renderer["m_Mesh"]["m_PathID"]].read()
        handler = MeshHandler(mesh)
        handler.process()
        self.name = mesh.m_Name
        self.vertices = np.array(handler.m_Vertices, dtype=float)
        self.uv = np.array(handler.m_UV0, dtype=float)[:, :2]
        self.triangles = np.array([t for sub in handler.get_triangles() for t in sub])
        indices = np.array(handler.m_BoneIndices)
        weights = (np.array(handler.m_BoneWeights, dtype=float) if handler.m_BoneWeights
                   else np.ones_like(indices, dtype=float))
        self.indices, self.weights = indices, weights
        self.joints = [rig.by_id[b["m_PathID"]] for b in renderer["m_Bones"]]
        tree = bundle.tree(renderer["m_Mesh"]["m_PathID"])
        self.bind = np.array([[[m[f"e{r}{c}"] for c in range(4)] for r in range(4)] for m in tree["m_BindPose"]])
        material = bundle.tree(renderer["m_Materials"][0]["m_PathID"])
        textures = dict(material["m_SavedProperties"]["m_TexEnvs"])
        self.texture = textures["_MainTex"]["m_Texture"]["m_PathID"]

    def skin(self, world):
        bones = np.array([world[j] @ self.bind[i] for i, j in enumerate(self.joints)])
        homogeneous = np.c_[self.vertices, np.ones(len(self.vertices))]
        out = np.zeros((len(self.vertices), 3))
        for k in range(self.indices.shape[1]):
            moved = np.einsum("nij,nj->ni", bones[self.indices[:, k]], homogeneous)
            out += self.weights[:, k:k + 1] * moved[:, :3]
        return out


def rasterise(canvas, points, uvs, texture):
    """Alpha-blend one textured triangle onto the premultiplied float canvas."""
    (x0, y0), (x1, y1), (x2, y2) = points
    area = (x1 - x0) * (y2 - y0) - (x2 - x0) * (y1 - y0)
    if abs(area) < 0.5:
        return
    height, width = canvas.shape[:2]
    left, right = max(int(min(x0, x1, x2)), 0), min(int(max(x0, x1, x2)) + 2, width)
    top, bottom = max(int(min(y0, y1, y2)), 0), min(int(max(y0, y1, y2)) + 2, height)
    if left >= right or top >= bottom:
        return
    px = np.arange(left, right) + 0.5
    py = (np.arange(top, bottom) + 0.5)[:, None]
    w1 = ((px - x0) * (y2 - y0) - (x2 - x0) * (py - y0)) / area
    w2 = ((x1 - x0) * (py - y0) - (px - x0) * (y1 - y0)) / area
    w0 = 1 - w1 - w2
    inside = (w0 >= -1e-6) & (w1 >= -1e-6) & (w2 >= -1e-6)
    if not inside.any():
        return
    a, b, c = w0[inside], w1[inside], w2[inside]
    th, tw = texture.shape[:2]
    u = np.clip((a * uvs[0, 0] + b * uvs[1, 0] + c * uvs[2, 0]) * tw - 0.5, 0, tw - 1.001)
    v = np.clip((1 - (a * uvs[0, 1] + b * uvs[1, 1] + c * uvs[2, 1])) * th - 0.5, 0, th - 1.001)
    ui, vi = u.astype(int), v.astype(int)
    fu, fv = (u - ui)[:, None], (v - vi)[:, None]
    sample = ((texture[vi, ui] * (1 - fu) + texture[vi, ui + 1] * fu) * (1 - fv)
              + (texture[vi + 1, ui] * (1 - fu) + texture[vi + 1, ui + 1] * fu) * fv)
    region = canvas[top:bottom, left:right]
    region[inside] = sample + region[inside] * (1 - sample[:, 3:4])


def scene(rig, parts, pose):
    """Skinned triangles of the given parts, far to near, as screen-space units."""
    world = rig.world(pose)
    tris, uvs, depth, owner = [], [], [], []
    for part in parts:
        v = part.skin(world)
        # Camera sits on -X looking towards +X: screen right is -Z, up is +Y.
        screen = np.c_[-v[:, 2], v[:, 1]]
        t = screen[part.triangles]
        e1, e2 = t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]
        area = np.abs(e1[:, 0] * e2[:, 1] - e1[:, 1] * e2[:, 0])
        keep = area > 1e-7
        tris.append(t[keep])
        uvs.append(part.uv[part.triangles][keep])
        depth.append(v[:, 0][part.triangles][keep].mean(1))
        owner += [part.texture] * int(keep.sum())
    tris, uvs, depth = np.concatenate(tris), np.concatenate(uvs), np.concatenate(depth)
    order = np.argsort(-depth, kind="stable")
    return tris[order], uvs[order], [owner[i] for i in order]


def draw(tris, uvs, owner, textures, box):
    left, bottom, right, top = box
    width = int((right - left) * PIXELS_PER_UNIT)
    height = int((top - bottom) * PIXELS_PER_UNIT)
    canvas = np.zeros((height, width, 4), dtype=np.float32)
    for t, uv, tex in zip(tris, uvs, owner):
        points = np.c_[(t[:, 0] - left) * PIXELS_PER_UNIT, (top - t[:, 1]) * PIXELS_PER_UNIT]
        rasterise(canvas, points, uv, textures[tex])
    background = np.array(BACKGROUND, dtype=np.float32) / 255
    rgb = canvas[..., :3] + background * (1 - canvas[..., 3:4])
    image = Image.fromarray((np.clip(rgb, 0, 1) * 255 + 0.5).astype(np.uint8))
    floor = int(top * PIXELS_PER_UNIT)
    if 0 <= floor < height:
        ImageDraw.Draw(image).line([(0, floor), (width, floor)], fill=(120, 126, 138))
    return image


def parse_events(text):
    events = {}
    for row in csv.reader(io.StringIO(text.lstrip("\ufeff"))):
        if not row or not row[0].isdigit():
            continue
        items = [{"frame": int(row[i]), "tag": row[i + 1], "parameter": row[i + 2] if i + 2 < len(row) else ""}
                 for i in range(2, len(row) - 1, 3) if row[i].isdigit()]
        events.setdefault(row[1], {})[row[0]] = items
    return events


def export_data(bundle, rig, parts, clips, out):
    for sub in ("textures", "meshes", "clips", "other", "anims"):
        os.makedirs(os.path.join(out, sub), exist_ok=True)
    textures, events = [], {}
    for o in bundle.of("Texture2D"):
        data = o.read()
        name = safe(data.m_Name) + ".png"
        data.image.save(os.path.join(out, "textures", name))
        textures.append((name, data.m_Width, data.m_Height))
    for o in bundle.of("TextAsset"):
        data = o.read()
        text = data.m_Script
        with open(os.path.join(out, safe(data.m_Name) + ".txt"), "w", encoding="utf-8",
                  errors="surrogateescape") as f:
            f.write(text)
        if data.m_Name == "fbxevent":
            events = parse_events(text)
    dump(os.path.join(out, "events.json"), events)
    for part in parts:
        dump(os.path.join(out, "meshes", safe(part.name) + ".json"), {
            "vertices": part.vertices.round(6).tolist(), "uv": part.uv.round(6).tolist(),
            "triangles": part.triangles.tolist(), "joint_indices": part.indices.tolist(),
            "joint_weights": part.weights.round(4).tolist(),
            "joints": [rig.paths[j] for j in part.joints]})
    dump(os.path.join(out, "hierarchy.json"), [
        {"index": i, "name": rig.names[i], "path": rig.paths[i], "parent": rig.parent[i],
         "position": rig.rest[i][0].tolist(), "rotation": rig.rest[i][1], "scale": rig.rest[i][2].tolist()}
        for i in range(len(rig.ids))])
    for kind in ("Material", "MonoBehaviour", "MonoScript", "Avatar", "Animator", "AssetBundle"):
        for n, o in enumerate(bundle.of(kind)):
            dump(os.path.join(out, "other", f"{kind}_{n}.json"), o.read_typetree())
    dump(os.path.join(out, "other", "shaders.json"),
         [o.read_typetree()["m_ParsedForm"]["m_Name"] for o in bundle.of("Shader")])
    dump(os.path.join(out, "inventory.json"), [
        {"path_id": o.path_id, "type": o.type.name, "name": getattr(o.read(), "m_Name", "")}
        for o in bundle.env.objects])
    for clip in clips:
        frames = [clip.pose(t) for t in clip.times()]
        joints = {}
        for joint, kind, _, _ in clip.bindings:
            values = [f[joint][kind].round(5).tolist() for f in frames]
            if all(v == values[0] for v in values):
                values = values[:1]
            joints.setdefault(rig.paths[joint], {})[kind] = values
        dump(os.path.join(out, "clips", safe(clip.name) + ".json"), {
            "name": clip.name, "length_seconds": round(clip.length, 4), "frame_rate": clip.rate,
            "loop": clip.loop, "frames": len(frames), "unresolved_curves": clip.unresolved,
            "events_by_ascension": events.get(clip.name, {}), "joints": joints})
    return textures, events


def face_overlay(clip, clips):
    """eye_open / eye_close only switch the eyes; their other keys are the raw rest pose,
    which shows spare arms. So show their changed joints on top of the idle pose."""
    named = {c.name: c for c in clips}
    opened, closed = named["eye_open"].pose(named["eye_open"].start), named["eye_close"].pose(named["eye_close"].start)
    pose = named["wait"].pose(named["wait"].start)
    own = clip.pose(clip.start)
    for joint in own:
        if any(not np.allclose(opened[joint][k], closed[joint][k], atol=1e-3) for k in opened[joint]):
            pose[joint] = own[joint]
    return pose


def render(rig, parts, clips, textures, out, only=None):
    """One animated WebP per clip and costume stage. Returns {clip: {stage: (file, w)}}."""
    weapons = [p for p in parts if p.name.startswith("weapon")]
    stages = {p.name.rsplit("_", 1)[1]: [p] + weapons for p in parts if p.name.startswith("body")}
    result = {}
    for clip in clips:
        if only and clip.name not in only:
            continue
        if clip.name in ("eye_open", "eye_close"):
            poses = [face_overlay(clip, clips)]
        else:
            poses = [clip.pose(t) for t in clip.times()]
        for stage, group in sorted(stages.items()):
            frames = [scene(rig, group, pose) for pose in poses]
            points = np.concatenate([f[0].reshape(-1, 2) for f in frames])
            low, high = points.min(0) - 0.06, points.max(0) + 0.06
            box = (low[0], low[1], high[0], high[1])
            images = [draw(*f, textures, box) for f in frames]
            name = f"{safe(clip.name)}_stage{stage}.webp"
            path = os.path.join(out, "anims", name)
            duration = round(1000 / clip.rate)
            if len(images) == 1 or clip.length < 0.05:
                images[0].save(path, quality=90)
            else:
                images[0].save(path, save_all=True, append_images=images[1:], loop=0,
                               duration=duration, quality=85, method=3)
            result.setdefault(clip.name, {})[stage] = (name, images[0].width)
            print(clip.name, "stage", stage, len(images), "frames", images[0].size, flush=True)
    return result


def write_page(out, clips, rendered, textures, events):
    order = ["wait", "step_front", "step_back", "attack_a", "attack_b", "attack_q", "attack_gen",
             "spell", "spell_loop", "damage_01"]
    clips = sorted(clips, key=lambda c: (order.index(c.name) if c.name in order else len(order), c.name))
    page = ["<!doctype html><meta charset='utf-8'><title>Battle sprite preview</title>",
            "<style>body{background:#22252c;color:#eee;font:15px sans-serif;margin:24px}"
            "section{border-top:1px solid #444;padding:8px 0}.row{display:flex;flex-wrap:wrap;gap:12px}"
            "figure{margin:0}img{max-width:460px;height:auto;background:#565c68}"
            ".sheet img{max-width:100%}</style><h1>Battle sprite preview</h1>",
            "<p>Each animation loops, once per costume stage (body_level_1, 2 and 3 in the file). "
            "A still picture means the clip is a single pose. Effects such as slashes and barriers "
            "are not in this file.</p>",
            "<p>treasureArms = Noble Phantasm (ultimate) pieces. eye_open and eye_close are not real "
            "animations: they swap the eyes, shown here on top of the standing pose.</p>"]
    for clip in clips:
        marks = events.get(clip.name, {}).get("1", [])
        text = ", ".join(f"{m['tag']} at frame {m['frame']}" for m in marks)
        page.append(f"<section><h2>{html.escape(clip.name)} &mdash; {clip.length:.2f} s "
                    f"({len(clip.times())} frames at {clip.rate:g} per second"
                    f"{', loops in game' if clip.loop else ''})</h2>")
        if text:
            page.append(f"<p>Timing marks: {html.escape(text)}</p>")
        page.append("<div class='row'>")
        for stage, (name, width) in sorted(rendered.get(clip.name, {}).items()):
            page.append(f"<figure><figcaption>stage {stage}</figcaption>"
                        f"<img loading='lazy' src='anims/{name}' width='{min(width, 460)}'></figure>")
        page.append("</div></section>")
    page.append("<h1>Texture sheets</h1><div class='sheet'>")
    for name, width, height in textures:
        page.append(f"<p>{name} ({width}x{height})</p><img src='textures/{name}'>")
    page.append("</div>")
    with open(os.path.join(out, "preview.html"), "w", encoding="utf-8") as f:
        f.write("\n".join(page))


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("bundle")
    parser.add_argument("out_dir")
    parser.add_argument("--no-render", action="store_true")
    args = parser.parse_args()
    bundle = Bundle(args.bundle)
    rig = Rig(bundle)
    parts = sorted((Part(r, bundle, rig) for r in rig.renderers), key=lambda p: p.name)
    clips = [Clip(o.read_typetree(), rig) for o in bundle.of("AnimationClip")]
    textures, events = export_data(bundle, rig, parts, clips, args.out_dir)
    if args.no_render:
        return
    pixels = {}
    for o in bundle.of("Texture2D"):
        a = np.asarray(o.read().image.convert("RGBA"), dtype=np.float32) / 255
        a[..., :3] *= a[..., 3:4]
        pixels[o.path_id] = a
    rendered = render(rig, parts, clips, pixels, args.out_dir)
    write_page(args.out_dir, clips, rendered, textures, events)


if __name__ == "__main__":
    main()
