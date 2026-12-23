"""C02 research: measure what makes a skill (heavy or light attack) differ from a basic attack in the body.
Reads the project's imported clips (no Godot needed), using the forward-kinematics reader from B03.
Usage: GAMEBOY_REPO=<repo> python3 -I c02_measure.py <out.jsonl> <character>[:clip,clip...] ...
Every number is at 60 frames per second."""
import sys, os, re, json, math
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import fk

REPO = os.environ.get('GAMEBOY_REPO', '/root/gameboy')
MAIN = ['Hips', 'Spine', 'Chest', 'UpperChest', 'Neck', 'Head', 'LeftShoulder', 'LeftUpperArm', 'LeftLowerArm', 'LeftHand',
        'RightShoulder', 'RightUpperArm', 'RightLowerArm', 'RightHand', 'LeftUpperLeg', 'LeftLowerLeg', 'LeftFoot',
        'RightUpperLeg', 'RightLowerLeg', 'RightFoot']
EFF = ['RightHand', 'LeftHand', 'RightFoot', 'LeftFoot']


def marks_for(cid):
    p = f'{REPO}/content/clip_marks/{cid}.tres'
    if not os.path.exists(p):
        return {}
    out = {}
    for k, v in re.findall(r'"(?:imported/)?([^"]+)": PackedFloat32Array\(([^)]*)\)', open(p).read()):
        out[k] = [float(x) for x in v.split(',') if x.strip()]
    return out


def heading(a, b):
    """heading in degrees of the line a->b turned 90 degrees (the way the body faces), from above"""
    d = b - a
    return math.degrees(math.atan2(d[0], d[2])) if d.ndim == 1 else np.degrees(np.arctan2(d[:, 0], d[:, 2]))


def unwrap_deg(x):
    return np.degrees(np.unwrap(np.radians(x)))


def runs(mask):
    r = []; s = None
    for i, v in enumerate(mask):
        if v and s is None: s = i
        if not v and s is not None: r.append((s, i - 1)); s = None
    if s is not None: r.append((s, len(mask) - 1))
    return r


def analyse(ch, clip, marks):
    rot, pos, n = ch.sample(clip)
    need = [b for b in MAIN if b in ch.parent]
    G, P = ch.fk(rot, pos, n, need)
    # local rotation speed of main bones (deg per frame)
    sp = {}
    for b in need:
        q = rot.get(b)
        if q is None: continue
        sp[b] = np.array([0.0] + [fk.qangle(q[i - 1], q[i]) for i in range(1, n)])
    body_max = np.max(np.array([sp[b] for b in sp]), axis=0)
    # distance of each main bone from its first-frame turn, averaged: how far the whole pose leaves its start
    dist = np.mean(np.array([[fk.qangle(rot[b][0], rot[b][i]) for i in range(n)] for b in sp]), axis=0)
    hips = P['Hips']; y0 = hips[0, 1]
    head0 = P['Head'][0, 1]
    # effector speeds in metres per second, in the skeleton's own space
    es = {e: np.r_[0.0, np.linalg.norm(np.diff(P[e], axis=0), axis=1) * 60.0] for e in EFF if e in P}
    allmax = max(float(v.max()) for v in es.values())
    # strikes: local peaks of the fastest effector at each frame
    fast = np.max(np.array([es[e] for e in es]), axis=0)
    thr = max(4.0, 0.4 * allmax)
    peaks = []
    for i in range(1, n - 1):
        if fast[i] >= thr and fast[i] >= fast[i - 1] and fast[i] >= fast[i + 1]:
            if peaks and i - peaks[-1] < 8:
                if fast[i] > fast[peaks[-1]]: peaks[-1] = i
            else:
                peaks.append(i)
    # facing of the hips and the chest (line between thighs / between upper arms)
    hh = unwrap_deg(heading(P['LeftUpperLeg'], P['RightUpperLeg']))
    cc = unwrap_deg(heading(P['LeftUpperArm'], P['RightUpperArm']))
    hh -= hh[0]; cc -= cc[0]
    twist = cc - hh  # chest turned against hips
    # facing is only well defined while the trunk is fairly upright and the hip / shoulder lines are fairly level
    up = P['Head'] - P['Hips']; upc = up[:, 1] / np.linalg.norm(up, axis=1)
    def level(a, b):
        d = P[b] - P[a]; return np.abs(d[:, 1]) / np.linalg.norm(d, axis=1) < 0.5
    ok = (upc > 0.6) & level('LeftUpperLeg', 'RightUpperLeg') & level('LeftUpperArm', 'RightUpperArm')
    if not ok.any(): ok[:] = True
    tilt = np.degrees(np.arccos(np.clip(upc, -1, 1)))
    mk = [int(round(t * 60)) for t in marks]
    out = dict(char=ch.cid, clip=clip, frames=n - 1, marks=mk, hits=len(mk))
    f1 = mk[0] if mk else (peaks[0] if peaks else None)
    fl = mk[-1] if mk else (peaks[-1] if peaks else None)
    out.update(first_hit=f1, last_hit=fl, after_last=None if fl is None else n - 1 - fl,
               hit_gaps=[b - a for a, b in zip(mk, mk[1:])])
    out['strike_peaks'] = peaks
    out['peak_eff_mps'] = round(allmax, 1)
    out['peak_eff'] = max(es, key=lambda e: es[e].max())
    out['hips_rise_m'] = round(float(hips[:, 1].max() - y0), 3)
    out['hips_drop_m'] = round(float(y0 - hips[:, 1].min()), 3)
    out['hips_out_m'] = round(float(np.max(np.linalg.norm((hips - hips[0])[:, [0, 2]], axis=1))), 3)
    out['hips_turn_range_deg'] = round(float(hh[ok].max() - hh[ok].min()), 1)
    out['chest_turn_range_deg'] = round(float(cc[ok].max() - cc[ok].min()), 1)
    out['twist_range_deg'] = round(float(twist[ok].max() - twist[ok].min()), 1)
    out['turn_frames_used'] = int(ok.sum())
    out['trunk_tilt_max_deg'] = round(float(tilt.max()), 0)
    out['trunk_tilt_start_deg'] = round(float(tilt[0]), 0)
    out['hand_over_head_m'] = round(float(max(P['RightHand'][:, 1].max(), P['LeftHand'][:, 1].max()) - head0), 3)
    out['pose_dist_peak_deg'] = round(float(dist.max()), 1)
    out['pose_dist_peak_at'] = int(dist.argmax())
    out['pose_dist_end_deg'] = round(float(dist[-1]), 1)
    if f1 is not None:
        pre = slice(0, max(1, f1))
        out['pose_dist_before_first_hit_deg'] = round(float(dist[pre].max()), 1)
        out['hips_drop_before_first_hit_m'] = round(float(y0 - hips[pre, 1].min()), 3)
        out['hips_rise_before_first_hit_m'] = round(float(hips[pre, 1].max() - y0), 3)
        out['twist_before_first_hit_deg'] = round(float(np.max(np.abs(twist[pre]))), 1)
        # the wind-up: frames from the last moment the body was nearly still before the first hit, to the hit
        st = np.where(body_max[:f1] < 1.0)[0]
        out['windup_from_last_still'] = int(f1 - st[-1]) if len(st) else f1
        # quiet just before the strike: frames in a row before f1's rise where the fastest effector is under 15% of its local peak
        loc = int(np.argmax(fast[max(0, f1 - 10):min(n, f1 + 10)]) + max(0, f1 - 10))
        pk = fast[loc]; a = loc
        while a > 0 and fast[a - 1] >= 0.25 * pk: a -= 1
        out['strike_rise'] = loc - a
        q = 0; i = a - 1
        while i >= 0 and fast[i] < 0.15 * pk: q += 1; i -= 1
        out['quiet_before_strike'] = q
    if fl is not None:
        # body hold after the last hit: longest stretch of main bones all under 1 deg/frame starting within 30 frames after it
        best = 0; start = None
        for a, b in runs(body_max < 1.0):
            if fl <= a <= fl + 30 or (a < fl <= b):
                L = b - max(a, fl) + 1
                if L > best: best = L; start = max(a, fl)
        out['hold_after_last'] = best
        out['hold_after_last_start'] = start
        # recovery: from the last hit to the last frame the body moves more than 1 deg/frame
        mv = np.where(body_max > 1.0)[0]
        out['last_moving_frame'] = int(mv[-1]) if len(mv) else 0
    out['still_end_frames'] = int(n - 1 - (np.where(body_max > 0.3)[0][-1] if np.any(body_max > 0.3) else 0))
    out['body_deg_per_s'] = round(float(sum(sp[b].sum() for b in sp) / ((n - 1) / 60.0)), 0)
    return out, dict(fast=fast.round(2).tolist(), dist=dist.round(2).tolist(), hips_y=(hips[:, 1] - y0).round(3).tolist(),
                     hips_turn=hh.round(1).tolist(), twist=twist.round(1).tolist(), body_max=body_max.round(2).tolist())


if __name__ == '__main__':
    out = open(sys.argv[1], 'w')
    curves = {}
    for arg in sys.argv[2:]:
        cid, _, clips = arg.partition(':')
        ch = fk.Char(cid)
        mk = marks_for(cid)
        names = clips.split(',') if clips else list(ch.clips)
        for c in names:
            if c not in ch.clips:
                print('missing', cid, c, file=sys.stderr); continue
            try:
                r, cv = analyse(ch, c, mk.get(c, []))
            except Exception as e:
                print('fail', cid, c, repr(e), file=sys.stderr); continue
            out.write(json.dumps(r) + '\n'); out.flush()
            curves[f'{cid}/{c}'] = cv
            print(cid, c, r['frames'], r['hits'], r.get('first_hit'), file=sys.stderr)
    json.dump(curves, open(sys.argv[1] + '.curves.json', 'w'))
