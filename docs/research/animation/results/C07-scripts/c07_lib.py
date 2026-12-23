"""C07 measurements: load a clip from any source in the repo as standard humanoid bones, then compute
per-frame signals for aiming, casting and releasing. Own code for C07 research.
Sources: 'hsr:<character>:<clip>' (imported Star Rail clips, via fk.py from A06),
'glb:<path>:<animation>' (glTF files: Quaternius UAL, and Mixamo FBX converted with assimp)."""
import os, sys, numpy as np
sys.path.insert(0, os.path.dirname(__file__))
# fk.py, anims.py, glbskel.py and gdres.py (Godot .res reader and forward kinematics) are the B03 copies
sys.path.insert(1, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'B03-scripts'))
import gltf_fk as G

FPS = 60.0
MAIN = ['Hips', 'Spine', 'Chest', 'UpperChest', 'Neck', 'Head', 'LeftShoulder', 'LeftUpperArm', 'LeftLowerArm', 'LeftHand',
        'RightShoulder', 'RightUpperArm', 'RightLowerArm', 'RightHand', 'LeftUpperLeg', 'LeftLowerLeg', 'LeftFoot',
        'RightUpperLeg', 'RightLowerLeg', 'RightFoot']
_hsr = {}


def load(src):
    kind, rest = src.split(':', 1)
    if kind == 'hsr':
        import fk
        cid, clip = rest.split(':', 1)
        if cid not in _hsr:
            _hsr[cid] = fk.Char(cid)
        c = _hsr[cid]
        rot, pos, n = c.sample(clip)
        Gq, P = c.fk(rot, pos, n)
        bones = {b: (np.asarray(P[b]), np.asarray(Gq[b])) for b in P}
    else:
        path, anim = rest.rsplit(':', 1)
        bones, n = G.clip(path, anim)
    # scale: hip height at frame 0 -> 1.0 m ("hip metres")
    feet = min(bones['LeftFoot'][0][0, 1], bones['RightFoot'][0][0, 1])
    h = bones['Hips'][0][0, 1] - feet
    # floor offset: ankles are ~0.08 hip units above the floor; keep relative
    sc = 1.0 / h
    out = {b: (p * sc, q) for b, (p, q) in bones.items()}
    return out, n, h


def qangle(a, b):
    d = np.abs(np.sum(a * b, -1))
    return np.degrees(2 * np.arccos(np.clip(d, 0, 1)))


def qinv(q):
    return q * np.array([-1, -1, -1, 1.0])


def signals(bones, n, forward=np.array([0, 0, 1.0])):
    s = {}
    hips = bones['Hips'][0]
    for side in ['Left', 'Right']:
        H = bones[side + 'Hand'][0]; U = bones[side + 'UpperArm'][0]; L = bones[side + 'LowerArm'][0]
        rel = H - hips
        v = np.gradient(rel, axis=0) * FPS
        s[side + '_speed'] = np.linalg.norm(v, axis=1)
        s[side + '_rel'] = rel
        s[side + '_abs'] = H
        arm = H - U
        lu = np.linalg.norm(L - U, axis=1).mean(); ll = np.linalg.norm(H - L, axis=1).mean()
        s[side + '_ext'] = np.linalg.norm(arm, axis=1) / (lu + ll)
        horiz = arm.copy(); horiz[:, 1] = 0
        f = forward
        yaw = np.degrees(np.arctan2(horiz[:, 0] * f[2] - horiz[:, 2] * f[0], horiz[:, 0] * f[0] + horiz[:, 2] * f[2]))
        s[side + '_aim_yaw'] = yaw  # 0 = arm points forward; + = toward model's +x (its left)
        s[side + '_aim_elev'] = np.degrees(np.arctan2(arm[:, 1], np.linalg.norm(horiz, axis=1) + 1e-9))
        s[side + '_aim_off'] = np.degrees(np.arccos(np.clip((arm @ f) / (np.linalg.norm(arm, axis=1) + 1e-9), -1, 1)))
        s[side + '_hand_h'] = H[:, 1] - bones[side + 'UpperArm'][0][:, 1]  # hand height over shoulder
        # finger bend: index chain
        try:
            pts = [L, H, bones[side + 'IndexProximal'][0], bones[side + 'IndexIntermediate'][0], bones[side + 'IndexDistal'][0]]
            tot = 0
            for a, b, c in zip(pts, pts[1:], pts[2:]):
                d1 = b - a; d2 = c - b
                cos = np.sum(d1 * d2, 1) / (np.linalg.norm(d1, axis=1) * np.linalg.norm(d2, axis=1) + 1e-9)
                tot = tot + np.degrees(np.arccos(np.clip(cos, -1, 1)))
            s[side + '_index_bend'] = tot  # wrist bend + 2 knuckles; open flat ~ small, fist ~ 200+
            pts = [H, bones[side + 'IndexProximal'][0], bones[side + 'IndexIntermediate'][0], bones[side + 'IndexDistal'][0]]
            tot = 0
            for a, b, c in zip(pts, pts[1:], pts[2:]):
                d1 = b - a; d2 = c - b
                cos = np.sum(d1 * d2, 1) / (np.linalg.norm(d1, axis=1) * np.linalg.norm(d2, axis=1) + 1e-9)
                tot = tot + np.degrees(np.arccos(np.clip(cos, -1, 1)))
            s[side + '_finger_curl'] = tot  # two knuckles only
            # wrist: angle between forearm and hand->index knuckle
            d1 = H - L; d2 = bones[side + 'IndexProximal'][0] - H
            cos = np.sum(d1 * d2, 1) / (np.linalg.norm(d1, axis=1) * np.linalg.norm(d2, axis=1) + 1e-9)
            s[side + '_wrist'] = np.degrees(np.arccos(np.clip(cos, -1, 1)))
        except KeyError:
            pass
    # torso
    neck = bones.get('Neck', bones['Head'])[0]
    tor = neck - hips
    s['lean_fwd'] = np.degrees(np.arctan2(tor @ forward, tor[:, 1]))
    sh = bones['LeftUpperArm'][0] - bones['RightUpperArm'][0]
    s['shoulder_yaw'] = np.degrees(np.arctan2(-sh[:, 2], sh[:, 0]))  # 0 = square to +z; + = left shoulder back (turned right)
    hp = bones['LeftUpperLeg'][0] - bones['RightUpperLeg'][0]
    s['hip_yaw'] = np.degrees(np.arctan2(-hp[:, 2], hp[:, 0]))
    s['hips_pos'] = hips
    # whole-body motion: largest main-bone turn per frame, relative to parent-free (world) but minus hips turn
    hq = bones['Hips'][1]
    mx = np.zeros(n)
    for b in MAIN:
        if b not in bones: continue
        q = bones[b][1]
        rel = G.qmul(qinv(hq), q) if b != 'Hips' else q
        d = np.zeros(n); d[1:] = qangle(rel[1:], rel[:-1])
        mx = np.maximum(mx, d)
    s['max_turn'] = mx
    s['chest_turn'] = np.r_[0, qangle(bones['Chest'][1][1:], bones['Chest'][1][:-1])] if 'Chest' in bones else np.zeros(n)
    return s


def dump(src, step=3, sides=('Left', 'Right'), t0=0, t1=None):
    b, n, h = load(src)
    s = signals(b, n)
    t1 = n if t1 is None else min(n, int(t1 * FPS) + 1)
    print(f'# {src}  frames={n}  hip height (raw units)={h:.3f}')
    hdr = 'fr    t  ' + ' '.join(f'{x[0]}spd {x[0]}ext {x[0]}yaw {x[0]}elv {x[0]}hh {x[0]}fing' for x in sides) + '  lean shYaw hipYaw maxT'
    print(hdr)
    for i in range(int(t0 * FPS), t1, step):
        row = f'{i:3d} {i/FPS:5.2f} '
        for x in sides:
            row += f' {s[x+"_speed"][i]:4.1f} {s[x+"_ext"][i]:4.2f} {s[x+"_aim_yaw"][i]:5.0f} {s[x+"_aim_elev"][i]:4.0f} {s[x+"_hand_h"][i]:5.2f} {s.get(x+"_finger_curl", np.zeros(n))[i]:4.0f}'
        row += f'  {s["lean_fwd"][i]:4.0f} {s["shoulder_yaw"][i]:5.0f} {s["hip_yaw"][i]:5.0f} {s["max_turn"][i]:5.1f}'
        print(row)
    return b, s, n


if __name__ == '__main__':
    os.environ.setdefault('GAMEBOY_REPO', '.')
    step = int(sys.argv[2]) if len(sys.argv) > 2 else 3
    dump(sys.argv[1], step)
