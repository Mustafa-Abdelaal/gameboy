"""E02 scratch library: polish passes for recipes, tested in Python (no Godot here).
Builds on A06's Python rebuild of tools/anim/pose_lib.gd (recipe.py, fk.py, measure.py).
Every pass works on the dense 60 fps channel values (degrees in model axes, metres for Hips_pos)
that the builder makes before it solves the bones, so a real version would sit in pose_lib.gd
between eval_channel() and solve(). Own code for the E02 research; it changes nothing in the repo."""
import sys, os, json, copy, math, numpy as np
sys.path.insert(0, os.path.dirname(__file__))
import recipe, measure, fk
from fk import qmul, qinv
FPS = 60.0
SKIP = ('curl', 'FootPos', 'Foot', 'Toes')

# ---------------------------------------------------------------- dense evaluation
def channels(r):
    base = recipe.load_stance(r.get('base', 'stance_relaxed'))
    L = float(r['length']); keys = r['keys']; hold = r.get('hold_end', False)
    out = {}
    for ch in set(base) | set(keys):
        if ch.endswith(SKIP): continue
        bv = np.array(base.get(ch, [0, 0, 0]), float); lst = []
        for k in keys.get(ch, []):
            lst.append([float(k[0]), np.array(k[1:4], float), k[4] if len(k) > 4 else 'inout'])
        if not lst: lst = [[0.0, bv, 'inout']]
        if lst[0][0] > 0: lst.insert(0, [0.0, bv, 'inout'])
        if lst[-1][0] < L - 1e-5: lst.append([L, lst[-1][1] if hold else bv, 'inout'])
        out[ch] = lst
    return out

def eval_dense(r, fps=FPS):
    """channel -> (n, 3) array, the eased values at every frame (what pose_lib bakes)."""
    ch = channels(r); L = float(r['length']); n = int(round(L * fps)) + 1
    dense = {}
    for c, lst in ch.items():
        a = np.zeros((n, 3))
        for i in range(n):
            t = i / fps
            if t <= lst[0][0]: a[i] = lst[0][1]; continue
            if t >= lst[-1][0]: a[i] = lst[-1][1]; continue
            j = max(k for k in range(len(lst)) if lst[k][0] <= t)
            A, B = lst[j], lst[j + 1]; u = (t - A[0]) / (B[0] - A[0])
            a[i] = A[1] + (B[1] - A[1]) * recipe.ease(B[2], u)
        dense[c] = a
    return dense, n

def solve_dense(rig, dense, n, bones=('RightHand', 'LeftHand', 'Head')):
    need = []
    for b in bones:
        x = b
        while x: need.append(x); x = rig.c.parent[x]
    need = [b for b in rig.c.order if b in set(need)]
    P = {b: [] for b in need}; G = {b: [] for b in need}
    for i in range(n):
        pose = {c: list(v[i]) for c, v in dense.items()}
        g, p = rig.solve(pose, need)
        for b in need: P[b].append(p[b]); G[b].append(g[b])
    return {b: np.array(v) for b, v in P.items()}, {b: np.array(v) for b, v in G.items()}

# ---------------------------------------------------------------- pass 1: per-part delay (stagger)
# Frames, from A06 rules 1, 3, 5 and its worked example (Star Rail medians, contact = arm contact key).
# lead: how many frames before contact the part's "end of wait" key goes;
# contact: shift of the part's contact key; after: shift of each key after contact, by order.
STAGGER = {
  'Hips':       dict(lead=12, contact=-2, after=[+4, +4, -4]),
  'Hips_pos':   dict(lead=12, contact=-2, after=[+4, +4, -4]),
  'Spine':      dict(lead=8,  contact=-1, after=[+3, +2, -3]),
  'Chest':      dict(lead=8,  contact=-1, after=[+3, +2, -3]),
  'UpperChest': dict(lead=8,  contact=0,  after=[+5, +4, -2]),
  'Neck':       dict(lead=7,  contact=0,  after=[+5, +4, -6]),
  'Head':       dict(lead=6,  contact=+1, after=[+5, +6, -6]),
  'R_Shoulder': dict(lead=6,  contact=0,  after=[+5, +4, +1]),
  'R_UpperArm': dict(lead=5,  contact=0,  after=[+4, +5, +2]),
  'R_LowerArm': dict(lead=4,  contact=0,  after=[+6, +6, +3]),
  'R_Hand':     dict(lead=5,  contact=0,  after=[+3, +6, +4]),
  'L_UpperArm': dict(lead=6,  contact=+1, after=[+6, +5, +2]),
  'L_LowerArm': dict(lead=6,  contact=+1, after=[+6, +5, +2]),
}

def find_contact(r, driver='R_UpperArm'):
    """Index of the driver channel's contact key: the key reached fastest (largest angle / time)."""
    lst = r['keys'][driver]; best, bi = -1, 1; prev_t, prev_v = 0.0, None
    base = recipe.load_stance(r.get('base', 'stance_relaxed'))
    prev_v = np.array(base.get(driver, [0, 0, 0]), float)
    for i, k in enumerate(lst):
        v = np.array(k[1:4], float); dt = max(k[0] - prev_t, 1e-3)
        rate = np.abs(v - prev_v).max() / dt
        if rate > best: best, bi = rate, i
        prev_t, prev_v = k[0], v
    return bi

def stagger(r, table=STAGGER, driver='R_UpperArm', torso_ease='inout'):
    """Shift key times per part. Keeps each channel's key order; clamps inside 0..length."""
    r = copy.deepcopy(r); ci = find_contact(r, driver); tc = r['keys'][driver][ci][0]
    L = float(r['length'])
    for ch, lst in r['keys'].items():
        s = table.get(ch)
        if s is None or len(lst) <= ci: continue
        new = [k[0] for k in lst]
        new[ci] = tc + s['contact'] / FPS
        if ci >= 1: new[ci - 1] = tc - s['lead'] / FPS
        for j, d in enumerate(s['after']):
            if ci + 1 + j < len(lst): new[ci + 1 + j] = lst[ci + 1 + j][0] + d / FPS
        # keep order and a 1-frame gap
        for j in range(1, len(new)):
            new[j] = max(new[j], new[j - 1] + 1 / FPS)
        for j, k in enumerate(lst):
            k[0] = round(min(max(new[j], 0.0), L - 1 / FPS), 4)
        if ch in ('Hips', 'Hips_pos', 'Spine', 'Chest') and len(lst[ci]) > 4:
            lst[ci][4] = torso_ease   # rule 3: the torso brakes into contact instead of whipping
    return r

# ---------------------------------------------------------------- pass 2: second-order spring (t3ssel8r form)
def sod_coeffs(f, z, r):
    k1 = z / (math.pi * f); k2 = 1.0 / ((2 * math.pi * f) ** 2); k3 = r * z / (2 * math.pi * f)
    return k1, k2, k3

def sod_filter(x, f, z, r, fps=FPS, substeps=4):
    """y + k1 y' + k2 y'' = x + k3 x'. x: (n, d). Starts at rest on x[0]. Semi-implicit Euler with substeps."""
    x = np.asarray(x, float); k1, k2, k3 = sod_coeffs(f, z, r)
    dt = 1.0 / fps / substeps
    k2s = max(k2, dt * dt / 2 + dt * k1 / 2, dt * k1)
    y = x[0].copy(); yd = np.zeros_like(y); out = np.zeros_like(x)
    xp = x[0].copy()
    for i in range(len(x)):
        xv = (x[i] - xp) * fps; 
        for s in range(substeps):
            xi = xp + (x[i] - xp) * (s + 1) / substeps
            y = y + dt * yd
            yd = yd + dt * (xi + k3 * xv - y - k1 * yd) / k2s
        out[i] = y; xp = x[i].copy()
    return out

def sod_two_pass(x, f, z, r, fps=FPS):
    """Zero-lag version for baking: filter forward, then the result backward (like filtfilt).
    Kills the lag but makes the response symmetric (it adds a pre-swing too)."""
    y = sod_filter(x, f, z, r, fps)
    return sod_filter(y[::-1], f, z, r, fps)[::-1]

# ---------------------------------------------------------------- pass 3: cartoon animation filter (Wang 2006)
def log_kernel(sigma, fps=FPS):
    """Inverted-LoG convolution as in Wang et al.: x* = x - A * (x'' smoothed by a Gaussian of width sigma).
    Returns the Gaussian-smoothed second-difference operator applied later. sigma in frames."""
    rad = int(math.ceil(4 * sigma)); t = np.arange(-rad, rad + 1, dtype=float)
    g = np.exp(-0.5 * (t / sigma) ** 2); g /= g.sum()
    return g

def cartoon_filter(x, sigma, A):
    x = np.asarray(x, float); g = log_kernel(sigma)
    pad = len(g) // 2
    xp = np.pad(x, ((pad + 1, pad + 1), (0, 0)), mode='edge')
    acc = xp[2:] - 2 * xp[1:-1] + xp[:-2]                  # second difference per frame
    sm = np.stack([np.convolve(acc[:, d], g, mode='valid') for d in range(x.shape[1])], 1)
    return x - A * sm

def apply(dense, fn, chans=None, **kw):
    out = {}
    for c, v in dense.items():
        out[c] = fn(v, **kw) if (chans is None or c in chans) else v
    return out

# ---------------------------------------------------------------- measuring (A06 method)
CH_BONE = {'Hips': 'Hips', 'Spine': 'Spine', 'Chest': 'Chest', 'UpperChest': 'UpperChest', 'Neck': 'Neck', 'Head': 'Head',
           'R_Shoulder': 'RightShoulder', 'R_UpperArm': 'RightUpperArm', 'R_LowerArm': 'RightLowerArm', 'R_Hand': 'RightHand'}

def metrics(rig, P, G, n, label, tip=True):
    hips = P['Hips']; hand = P['RightHand'] - hips
    steps = np.linalg.norm(np.diff(hand, axis=0), axis=1)
    sp = np.r_[steps * FPS, 0]
    f0 = int(np.argmax(sp)); on = measure.onset(sp, f0); off = measure.offset(sp, f0)
    big = steps[steps > 0.25 * steps.max()]
    ratio = max((steps[i] / max(steps[i - 1], 1e-6) for i in range(1, len(steps)) if steps[i] > 0.25 * steps.max()), default=0)
    res = dict(label=label, f0=f0, peak=float(sp[f0]), burst=off - on + 1, jump=float(steps.max()), step_ratio=float(ratio), parts={})
    for ch, b in CH_BONE.items():
        p = rig.c.parent[b]
        Ql = np.array([qmul(qinv(G[p][i]), G[b][i]) for i in range(n)]) if p in G else G[b]
        spd = measure.ang_speed(Ql)
        win = spd[max(0, f0 - 20):min(n, f0 + 7)]
        if win.max() < 0.5: continue
        pk = int(np.argmax(win)) + max(0, f0 - 20)
        o = measure.onset(spd, pk, 0.25, max(0, f0 - 30))
        hf = measure.hold_frame(spd, pk + 2)
        ov = measure.overshoot(Ql, o, pk, hf) if hf and hf - pk < 90 else None
        vl = measure.valley(spd, pk, max(0, f0 - 30))
        # second swing: after the overshoot peak, how far back past the held pose (deg)
        res['parts'][b] = dict(start=vl - f0, peak=pk - f0, settle_end=(pk - f0 + ov['settle']) if ov else None,
                               over=ov['over'] if ov else None, over_pct=ov['over_pct'] if ov else None,
                               back=ov.get('second') if ov else None, spd_at_f0=float(spd[f0] / max(spd[pk], 1e-9)))
    i0 = max(0, on - 2); i1 = min(n - 1, off + 2)
    res['arc_hand'] = measure.arc_metrics(P['RightHand'], i0, i1)
    if tip:
        tp = measure.tip_path(rig.c, G, P, 'R'); res['arc_tip'] = measure.arc_metrics(tp, i0, i1)
        res['arc_tip']['rev_cm'] = reversal_cm(tp, max(0, i0 - 10), i1)
    return res

def show(m):
    a = m['arc_hand']; t = m.get('arc_tip') or {}
    print(f"\n## {m['label']}\n   hand peak {m['peak']:.1f} m/s at f{m['f0']}, fast part {m['burst']} frames, biggest jump {m['jump']:.2f} m, step ratio {m['step_ratio']:.1f}")
    print(f"   hand arc bow {a['bow']:.2f} plane {a['plan']:.3f} fast-part bend spike {a['fast_spike']:.0f}" + (f" | tip bow {t['bow']:.2f} fast-part bend spike {t['fast_spike']:.0f}, reversal step {t.get('rev_cm',0):.1f} cm" if t else ''))
    print('   part            start peak settle  over deg (%)  back  spd@contact')
    for b, p in m['parts'].items():
        ov = ('%.1f (%.0f%%)' % (p['over'], p['over_pct'])) if p['over'] is not None else '-'
        bk = ('%.1f' % p['back']) if p.get('back') is not None else '-'
        print(f"   {b:15} {p['start']:+4d} {p['peak']:+4d} {str(p['settle_end']):>6}  {ov:>12} {bk:>5}  {p['spd_at_f0']:.2f}")

def stagger_relative(r, table=STAGGER, driver='R_UpperArm', arm=('R_Shoulder','R_UpperArm','R_LowerArm','R_Hand')):
    """Like stagger(), but never changes the striking arm's own strike length: the arm keeps the
    template's wait-to-contact gap g, and every other part leads by g + (its table lead - 5)."""
    r0 = r; ci = find_contact(r, driver)
    g = round((r['keys'][driver][ci][0] - r['keys'][driver][ci - 1][0]) * FPS)
    t = {}
    for ch, s in table.items():
        s = dict(s)
        s['lead'] = g if ch in arm else max(g, g + s['lead'] - 5)
        t[ch] = s
    return stagger(r0, t, driver)

def spring_after(x, i0, f, z, r=1.0, fps=FPS, substeps=8):
    """Leave frames up to i0 (contact) as they are; from there a second-order spring follows the
    recipe curve, starting with the curve's own speed at contact. Gives follow-through and settle."""
    x = np.asarray(x, float); k1, k2, k3 = sod_coeffs(f, z, r)
    out = x.copy(); dt = 1.0 / fps / substeps
    k2s = max(k2, dt * dt / 2 + dt * k1 / 2, dt * k1)
    y = x[i0].copy(); yd = (x[i0] - x[i0 - 1]) * fps
    for i in range(i0 + 1, len(x)):
        xv = (x[i] - x[i - 1]) * fps
        for s in range(substeps):
            xi = x[i - 1] + (x[i] - x[i - 1]) * (s + 1) / substeps
            y = y + dt * yd
            yd = yd + dt * (xi + k3 * xv - y - k1 * yd) / k2s
        out[i] = y
    return out

def fade_to(raw, filt, start, length):
    """Blend filtered back to raw over [start, start+length) so the clip ends exactly on its last pose."""
    out = filt.copy(); n = len(raw)
    for i in range(start, n):
        w = min(1.0, (i - start) / max(length, 1)); w = w * w * (3 - 2 * w)
        out[i] = filt[i] * (1 - w) + raw[i] * w
    return out

# ---------------------------------------------------------------- pass 2b: automatic settle keys (A06 rule 9)
# For each part: frames after ITS contact key for the "farthest" key and the "settled" key, and how far past
# the held pose the farthest key goes (share of the move from contact to held pose). A06 worked example 5.1.
SETTLE = {
  'Hips':       dict(far=6, settled=17, share=0.10),
  'Hips_pos':   dict(far=6, settled=17, share=0.10),
  'Spine':      dict(far=4, settled=12, share=0.10),
  'Chest':      dict(far=4, settled=12, share=0.10),
  'UpperChest': dict(far=5, settled=15, share=0.10),
  'Neck':       dict(far=5, settled=15, share=0.10),
  'Head':       dict(far=4, settled=17, share=0.10),
  'R_Shoulder': dict(far=5, settled=13, share=0.10),
  'R_UpperArm': dict(far=4, settled=19, share=0.15),
  'R_LowerArm': dict(far=6, settled=20, share=0.15),
  'R_Hand':     dict(far=3, settled=14, share=0.0),
  'L_UpperArm': dict(far=5, settled=15, share=0.10),
  'L_LowerArm': dict(far=5, settled=15, share=0.10),
}

def add_settle(r, table=SETTLE, driver='R_UpperArm'):
    """Replace each part's follow-through key (the key after contact) by two keys: 'farthest' (a share past
    the held pose, ease out) and 'settled' (the held pose, ease inout). Skips parts whose follow-through key
    is within 1 frame of the settled time it would need, or whose next key comes too soon."""
    r = copy.deepcopy(r); ci = find_contact(r, driver)
    for ch, lst in r['keys'].items():
        s = table.get(ch)
        if s is None or len(lst) <= ci + 1: continue
        tc = lst[ci][0]; held = np.array(lst[ci + 1][1:4], float); con = np.array(lst[ci][1:4], float)
        t_far = tc + s['far'] / FPS; t_set = tc + s['settled'] / FPS
        nxt = lst[ci + 2][0] if len(lst) > ci + 2 else float(r['length'])
        if t_set >= nxt - 2 / FPS: t_set = nxt - 2 / FPS
        if t_far >= t_set - 2 / FPS: continue
        far = held + s['share'] * (held - con)
        k_far = [round(t_far, 4)] + [round(float(v), 2) for v in far] + ['out']
        k_set = [round(t_set, 4)] + [float(v) for v in held] + ['inout']
        lst[ci + 1:ci + 2] = [k_far, k_set]
    return r

def reversal_cm(path, i0, i1):
    """A06 rule 18: largest 'smaller step' (cm) where the path turns more than 90 degrees between frames."""
    st = np.diff(path[i0:i1 + 1], axis=0); L = np.linalg.norm(st, axis=1); worst = 0.0
    for k in range(len(st) - 1):
        if L[k] > 1e-5 and L[k + 1] > 1e-5 and np.dot(st[k], st[k + 1]) < 0:
            worst = max(worst, min(L[k], L[k + 1]) * 100)
    return worst

def settle_metrics(rig, G, n, r, ci_hold, driver='R_UpperArm'):
    """Per part: overshoot past the held pose and the last frame (after contact) it is more than
    max(1 deg, 5% of its move) away from it. Held pose = pose at the driver's end-of-hold key."""
    tc = r['keys'][driver][find_contact(r, driver)][0]; ic = int(round(tc * FPS))
    ih = int(round(r['keys'][driver][ci_hold][0] * FPS))
    out = {}
    for ch, b in CH_BONE.items():
        p = rig.c.parent[b]
        Q = np.array([qmul(qinv(G[p][i]), G[b][i]) for i in range(n)]) if p in G else G[b]
        qh = Q[ih]; travel = measure.qangle(Q[max(0, ic - 6)], qh)
        if travel < 3: continue
        u = measure.qlog(qmul(qinv(qh), Q[max(0, ic - 6)])); u = u / np.linalg.norm(u)
        proj = np.array([np.degrees(np.dot(measure.qlog(qmul(qinv(qh), Q[i])), u)) for i in range(ic, ih + 1)])
        dev = np.array([measure.qangle(qh, Q[i]) for i in range(ic, ih + 1)])
        tol = max(1.0, 0.05 * travel); far = np.where(dev > tol)[0]
        over = max(0.0, -proj.min()); k = int(np.argmin(proj))
        second = max(0.0, float(proj[k:].max())) if over > 0 else 0.0
        out[b] = dict(travel=travel, over=over, over_frame=k, settle=int(far[-1] + 1) if len(far) else 0, second=second)
    return out

def show_settle(sm):
    print('   part           move  over deg @frame  2nd swing  at rest (frames after contact)')
    for b, d in sm.items():
        print(f"   {b:14} {d['travel']:5.0f}  {d['over']:6.1f} @{d['over_frame']:+3d}   {d['second']:5.1f}    {d['settle']:+3d}")
