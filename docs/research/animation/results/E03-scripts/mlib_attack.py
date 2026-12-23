"""T2: feed an attack's key poses to ML Motion Inbetweener v1.0.0 (ONNX, CPU) and measure what comes back.

usage: python mlib_attack.py <ml_inbetweener package dir> <out dir>
The package dir is the unzipped Blender release (it holds inference/ and model/). Nothing is written there.
"""
import json, math, sys
from pathlib import Path
import numpy as np
from scipy.spatial.transform import Rotation as R

PKG, OUT = Path(sys.argv[1]), Path(sys.argv[2])
OUT.mkdir(parents=True, exist_ok=True)
sys.path.insert(0, str(PKG))
from inference.pipeline import run_inference_request  # noqa: E402

meta = json.loads((PKG / "model/model_meta.json").read_text())
names, parents = meta["joint_names"], meta["parents"]
offs = np.array(meta["offsets_m"], dtype=float)
J = {n: i for i, n in enumerate(names)}

def fk(root, local):
    """root [T,3], local [T,J,3,3] -> world positions [T,J,3]."""
    T = local.shape[0]
    gr = np.zeros((T, len(names), 3, 3)); gp = np.zeros((T, len(names), 3))
    for j, p in enumerate(parents):
        if p < 0:
            gr[:, j] = local[:, j]; gp[:, j] = root
        else:
            gr[:, j] = gr[:, p] @ local[:, j]
            gp[:, j] = gp[:, p] + np.einsum("tij,j->ti", gr[:, p], offs[j])
    return gp

# standing hip height = leg length (hip->knee->ankle->toe y offsets) -- feet on y=0
leg = -(offs[J["RightKnee"]][1] + offs[J["RightAnkle"]][1])
toe_drop = -offs[J["RightToe"]][1]
HIP_Y = leg + max(toe_drop, 0) + 0.06   # ankle height above floor (guess, 6 cm)
rest = fk(np.zeros((1, 3)), np.repeat(np.eye(3)[None, None], len(names), 1))[0]
HEIGHT = rest[J["Head"]][1] - min(rest[J["RightToe"]][1], rest[J["RightAnkle"]][1])

def align(a, b):
    a = np.asarray(a, float) / np.linalg.norm(a); b = np.asarray(b, float) / np.linalg.norm(b)
    rot, _ = R.align_vectors([b], [a]); return rot.as_matrix()

def pose(twist_deg, r_upper, r_fore, l_upper, l_fore, crouch=0.0, lean_deg=0.0):
    """Arm directions are world vectors for a character facing +Z (its right is -X)."""
    L = np.repeat(np.eye(3)[None], len(names), 0)
    tw = R.from_euler("y", twist_deg, degrees=True).as_matrix()
    ln = R.from_euler("x", lean_deg, degrees=True).as_matrix()
    L[J["Chest4"]] = ln @ tw
    g_chest = L[J["Chest4"]]
    for side, up, fo, rest_dir in (("Right", r_upper, r_fore, [-1, 0, 0]), ("Left", l_upper, l_fore, [1, 0, 0])):
        g_up = align(rest_dir, up)
        L[J[side + "Shoulder"]] = g_chest.T @ g_up
        g_fo = align(rest_dir, fo)
        L[J[side + "Elbow"]] = g_up.T @ g_fo
    if crouch:
        for side in ("Right", "Left"):
            L[J[side + "Hip"]] = R.from_euler("x", -crouch, degrees=True).as_matrix()
            L[J[side + "Knee"]] = R.from_euler("x", 2 * crouch, degrees=True).as_matrix()
            L[J[side + "Ankle"]] = R.from_euler("x", -crouch, degrees=True).as_matrix()
    drop = leg * (1 - math.cos(math.radians(crouch)))
    return np.array([0.0, HIP_Y - drop, 0.0]), L

def as_req(root, L):
    return {"root_pos_m": root.tolist(), "local_rots": {n: L[i].tolist() for i, n in enumerate(names)}}

idle = pose(0, [-0.2, -1, 0], [-0.15, -1, 0.25], [0.2, -1, 0], [0.15, -1, 0.25], crouch=8)
windup = pose(-45, [-0.7, 0.35, -0.6], [-0.2, 0.6, -0.8], [0.6, -0.5, 0.6], [0.2, -0.3, 0.9], crouch=18)
wait = pose(-50, [-0.7, 0.4, -0.65], [-0.15, 0.7, -0.75], [0.6, -0.5, 0.65], [0.2, -0.3, 0.95], crouch=20)
contact = pose(40, [0.55, 0.05, 0.85], [0.75, 0.0, 0.65], [-0.5, -0.6, -0.3], [-0.3, -0.8, 0.2], crouch=22, lean_deg=10)
hold = pose(45, [0.6, 0.0, 0.8], [0.8, -0.05, 0.6], [-0.5, -0.6, -0.35], [-0.3, -0.8, 0.15], crouch=22, lean_deg=12)
KEYS = [(0, idle), (12, windup), (15, wait), (18, contact), (28, hold), (50, idle)]   # 30 fps frames
N = 51

def baseline():
    """Per-joint slerp between keys (what a plain recipe with linear easing gives)."""
    root = np.zeros((N, 3)); L = np.zeros((N, len(names), 3, 3))
    for (f0, p0), (f1, p1) in zip(KEYS[:-1], KEYS[1:]):
        for f in range(f0, f1 + 1):
            t = (f - f0) / (f1 - f0)
            root[f] = (1 - t) * p0[0] + t * p1[0]
            for j in range(len(names)):
                r = R.from_matrix([p0[1][j], p1[1][j]])
                from scipy.spatial.transform import Slerp
                L[f, j] = Slerp([0, 1], r)([t]).as_matrix()[0]
    return root, L

def measure(label, root, L):
    pos = fk(root, L)
    s = 1.7 / HEIGHT                       # scale to a 1.7 m person, like C01
    w = pos[:, J["RightWrist"]] - pos[:, J["Hips"]]
    spd = np.linalg.norm(np.diff(w, axis=0), axis=1) * 30.0 * s
    peak_f = int(np.argmax(spd[10:30]) + 10)
    key_err = {f: round(float(np.linalg.norm((fk(p[0][None], p[1][None])[0][J["RightWrist"]] - p[0]) - (pos[f, J["RightWrist"]] - root[f])) * 100 * s), 1)
               for f, p in KEYS}
    feet = [J["RightAnkle"], J["LeftAnkle"]]
    foot_travel = float(max(np.abs(pos[:, j, [0, 2]] - pos[0, j, [0, 2]]).max() for j in feet)) * 100 * s
    root_travel = float(np.linalg.norm(root[:, [0, 2]] - root[0, [0, 2]], axis=1).max()) * 100 * s
    over = spd > 0.25 * spd[peak_f]
    rise = peak_f - max(i for i in range(peak_f + 1) if not over[i]) if not over[:peak_f + 1].all() else peak_f
    return {"label": label, "peak_wrist_speed_mps": round(float(spd[peak_f]), 1), "peak_frame_30fps": peak_f + 1,
            "strike_rise_frames_30fps": int(rise), "wrist_error_at_keys_cm": key_err,
            "max_foot_slide_cm": round(foot_travel, 1), "max_root_travel_cm": round(root_travel, 1),
            "wrist_speed_curve": [round(float(v), 1) for v in spd]}

results = [measure("baseline_slerp", *baseline())]
for style in ("None", "KarateChop", "Punch"):
    for be in (True, False):
        req = {"model_dir": str(PKG / "model"), "device": "cpu", "frames": N, "style": style, "boundary_ease": be,
               "start_pose": as_req(*KEYS[0][1]), "end_pose": as_req(*KEYS[-1][1]),
               "inbetweens": [{"pose": as_req(*p), "frame": f} for f, p in KEYS[1:-1]],
               "return_motion_data": True, "write_bvh": True,
               "out_bvh": str(OUT / f"mlib_{style}_ease{int(be)}.bvh"), "seed": 42}
        resp = run_inference_request(req)
        m = resp["motion"]
        q = np.array(m["local_quats_wxyz"]); root = np.array(m["root_pos_m"])
        L = R.from_quat(q[..., [1, 2, 3, 0]].reshape(-1, 4)).as_matrix().reshape(q.shape[0], q.shape[1], 3, 3)
        r = measure(f"mlib style={style} boundary_ease={be}", root, L)
        r["elapsed_ms"] = resp["elapsed_ms"]; r["frames_out"] = resp["frames"]; r["provider"] = resp["provider"]
        results.append(r)
(OUT / "t2_results.json").write_text(json.dumps({"height_m": HEIGHT, "hip_y": HIP_Y, "keys_30fps": [k for k, _ in KEYS], "results": results}, indent=1))
for r in results:
    print(r["label"], {k: v for k, v in r.items() if k not in ("label", "wrist_speed_curve")})
