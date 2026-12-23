"""T1: turn Kimodo's shipped demo outputs (somaskel30 global rotations) into SOMA-77 BVH with Kimodo's own code,
then measure them. usage: PYTHONPATH=<kimodo repo> python kimodo_sample_to_bvh.py <examples dir> <out dir>"""
import json, sys
from pathlib import Path
import numpy as np, torch
if not hasattr(torch.jit, "script"):          # PyTorch 2.16 has no torch.jit.script; Kimodo still decorates with it
    torch.jit.script = lambda f: f
from kimodo.skeleton.registry import build_skeleton
from kimodo.skeleton.transforms import global_rots_to_local_rots
from kimodo.exports.bvh import save_motion_bvh
from kimodo.assets import skeleton_asset_path

ex_dir, out = Path(sys.argv[1]), Path(sys.argv[2]); out.mkdir(parents=True, exist_ok=True)
sk30 = build_skeleton(30)
rows = []
for d in sorted(ex_dir.iterdir()):
    z = np.load(d / "motion.npz"); meta = json.loads((d / "meta.json").read_text())
    g = torch.tensor(z["global_rot_mats"]); pj = z["posed_joints"]
    loc = global_rots_to_local_rots(g, sk30)
    o77 = sk30.output_to_SOMASkeleton77({"local_rot_mats": loc, "root_positions": torch.tensor(pj[:, 0])})
    save_motion_bvh(out / f"{d.name}.bvh", o77["local_rot_mats"], o77["root_positions"], skeleton=sk30.somaskel77, fps=30.0, standard_tpose=True)
    # check: FK of the rebuilt local rotations must give back the shipped joint positions
    err = float(np.abs(sk30.fk(loc, torch.tensor(pj[:, 0]))[1].numpy() - pj).max())
    names = [n for n, _ in sk30.bone_order_names_with_parents]
    J = {n: i for i, n in enumerate(names)}
    height = float(np.median(pj[:, J["Head"], 1] - np.minimum(pj[:, J["LeftFoot"], 1], pj[:, J["RightFoot"], 1])))
    s = 1.7 / max(height, 1e-3) * (1.0)
    hand = pj[:, [J["RightHand"], J["LeftHand"]]] - pj[:, [J["Hips"]]]
    spd = np.linalg.norm(np.diff(hand, axis=0), axis=-1) * 30 * s
    fc = z["foot_contacts"]   # [T,4]: L heel, L toe, R heel, R toe
    feet = [J["LeftFoot"], J["LeftToeBase"], J["RightFoot"], J["RightToeBase"]]
    slide = []
    for c, j in enumerate(feet):
        v = np.linalg.norm(np.diff(pj[:, j][:, [0, 2]], axis=0), axis=1) * 30
        m = fc[1:, c] & fc[:-1, c]
        if m.any(): slide.append(float(np.mean(v[m]) * 100))
    rows.append({"example": d.name, "prompt": meta.get("text") or meta.get("texts"), "frames": int(pj.shape[0]),
                 "seconds_at_30fps": pj.shape[0] / 30, "fk_check_max_err_m": round(err, 5),
                 "peak_hand_speed_mps": round(float(spd.max()), 1),
                 "foot_skate_cm_per_s_when_in_contact": round(float(np.mean(slide)), 2) if slide else None})
(out / "t1_results.json").write_text(json.dumps(rows, indent=1))
for r in rows: print(r)
