"""E04 research (own code): candidate quality numbers for one sampled clip (60 frames a second).
Run as a module from experiments.py. Every threshold here is a test setting, not a project rule."""
import numpy as np
import clipdata as cd

FPS = cd.FPS


def sparc(speed, fs=FPS, padlevel=4, fc=10.0, amp_th=0.05):
    """Spectral arc length (Balasubramanian et al. 2015). More negative = less smooth."""
    n = len(speed)
    if n < 4 or np.max(speed) <= 0:
        return np.nan
    nfft = int(2 ** (np.ceil(np.log2(n)) + padlevel))
    f = np.arange(0, fs, fs / nfft)
    m = np.abs(np.fft.fft(speed, nfft)); m = m / np.max(m)
    sel = f <= fc
    f_sel = f[sel]; m_sel = m[sel]
    inx = np.nonzero(m_sel >= amp_th)[0]
    if len(inx) == 0:
        return np.nan
    f_sel = f_sel[inx[0]:inx[-1] + 1]; m_sel = m_sel[inx[0]:inx[-1] + 1]
    df = np.diff(f_sel) / (f_sel[-1] - f_sel[0] if f_sel[-1] > f_sel[0] else 1.0)
    dm = np.diff(m_sel)
    return -np.sum(np.sqrt(df ** 2 + dm ** 2))


def ldlj(speed, fs=FPS):
    """Log dimensionless jerk from the speed profile (Balasubramanian et al. 2015). Less negative = smoother."""
    dt = 1.0 / fs
    T = len(speed) * dt
    vp = np.max(np.abs(speed))
    if vp <= 0:
        return np.nan
    jerk = np.diff(speed, 2) / dt ** 2
    dlj = (T ** 3 / vp ** 2) * np.sum(jerk ** 2) * dt
    return -np.log(dlj) if dlj > 0 else np.nan


def bone_steps(rot):
    return {b: cd.step_deg(rot[b]) for b in cd.MAIN if b in rot}


def metrics(cid, rot, pos, n, glide_f0=None):
    G, P = cd.fk_fast(cid, rot, pos, n)
    if glide_f0 is not None:
        off = np.zeros((n, 3)); off[:, 0] = np.clip((np.arange(n) - glide_f0) / 30.0, 0, 1) * 0.3
        P = {b: v + off for b, v in P.items()}
    hips = P['Hips']
    out = {}
    # fastest hand, measured from the hips (whole-body travel removed)
    best = None
    for h in ('LeftHand', 'RightHand'):
        rel = P[h] - hips
        v = np.diff(rel, axis=0) * FPS
        s = np.linalg.norm(v, axis=1)
        if best is None or s.max() > best[1].max():
            best = (rel, s, v)
    rel, s, v = best
    pk = int(np.argmax(s)); vmax = s[pk]
    out['peak_mps'] = vmax
    thr = 0.25 * vmax
    a = pk
    while a > 0 and s[a - 1] > thr:
        a -= 1
    b = pk
    while b < len(s) - 1 and s[b + 1] > thr:
        b += 1
    out['burst_frames'] = (b - a + 1) if vmax >= 1.0 else np.nan
    moving = s > 0.25
    out['still_frac'] = 1.0 - moving.mean()
    out['peak_ratio'] = vmax / np.median(s[moving]) if moving.sum() >= 3 else np.nan
    out['ldlj'] = ldlj(s)
    out['sparc'] = sparc(s)
    jerk = np.diff(rel, 3, axis=0) * FPS ** 3
    out['mean_jerk'] = np.mean(np.linalg.norm(jerk, axis=1))
    acc = np.diff(rel, 2, axis=0) * FPS ** 2
    out['mean_acc'] = np.mean(np.linalg.norm(acc, axis=1))
    # share of hand velocity power above 10 Hz
    pw = 0.0; hi = 0.0
    for j in range(3):
        F = np.abs(np.fft.rfft(v[:, j] - v[:, j].mean())) ** 2
        f = np.fft.rfftfreq(len(v), 1 / FPS)
        pw += F.sum(); hi += F[f > 10].sum()
    out['hf_share'] = hi / pw if pw > 0 else np.nan
    # bone turns
    steps = bone_steps(rot)
    allst = np.stack([steps[b] for b in steps], 0)          # bones x (n-1)
    out['max_step60'] = allst.max()
    st30 = np.stack([cd.step_deg(rot[b][::2]) for b in steps], 0)
    out['max_step30'] = st30.max()
    # relative pop: a step much bigger than its neighbours 1..3 frames away on both sides
    pop = 0.0
    for row in allst:
        for i in range(3, len(row) - 3):
            if row[i] > 8.0:
                nb = np.concatenate([row[i - 3:i], row[i + 1:i + 4]])
                pop = max(pop, row[i] / max(np.median(nb), 1.0))
    out['pop_ratio'] = pop
    # out-and-back spike: one frame leaves the line its neighbours lie on and comes back (a one-frame glitch)
    spike = 0.0
    for bname in steps:
        q = rot[bname]
        d01 = cd.step_deg(q)[:-1]; d12 = cd.step_deg(q)[1:]
        dd = np.abs(np.sum(q[2:] * q[:-2], -1)); d02 = np.degrees(2 * np.arccos(np.clip(dd, 0, 1)))
        tot2 = d01 + d12
        sc = np.where(tot2 > 16.0, tot2 / np.maximum(d02, 1.0), 0.0)
        spike = max(spike, sc.max() if len(sc) else 0.0)
    out['spike_score'] = spike
    # lone snap: one step far bigger than both of its direct neighbours (a pose that jumps and stays)
    snap = 0.0
    for row in allst:
        if len(row) > 2:
            nb = np.maximum(np.maximum(row[:-2], row[2:]), 1.0)
            r = np.where(row[1:-1] > 8.0, row[1:-1] / nb, 0.0)
            snap = max(snap, r.max())
    out['snap_score'] = snap
    # shaking: neighbouring turns pointing against each other, while the bone is turning
    rev = 0; cnt = 0
    for bname in steps:
        w = cd.axis_angle_deltas(rot[bname])
        mag = np.degrees(np.linalg.norm(w, axis=1))
        ok = (mag[:-1] > 0.1) & (mag[1:] > 0.1)
        dots = np.sum(w[:-1] * w[1:], 1)
        rev += np.sum(ok & (dots < 0)); cnt += np.sum(ok)
    out['reversal_frac'] = rev / cnt if cnt else np.nan
    # repeated frames while moving
    tot = allst.max(0)
    k = np.ones(7) / 7
    movingb = np.convolve(tot, k, mode='same') > 0.5
    out['repeat_frac'] = np.sum((tot < 0.02) & movingb) / max(1, movingb.sum())
    # foot skate (Kimodo-style test on the toes, height relative to the lowest toe height in this clip)
    sk = 0; cc = 0; worst_run = 0.0
    for t in ('LeftToes', 'RightToes'):
        p = P[t]; h = p[:, 1] - p[:, 1].min()
        con = (h[:-1] < 0.05) & (h[1:] < 0.05)
        hv = np.linalg.norm(np.diff(p[:, [0, 2]], axis=0), axis=1) * FPS
        sk += np.sum(con & (hv > 0.2)); cc += np.sum(con)
        run = 0.0
        for i in range(len(con)):
            if con[i]:
                run += hv[i] / FPS; worst_run = max(worst_run, run)
            else:
                run = 0.0
    out['skate_ratio'] = sk / cc if cc else np.nan
    out['slide_run_m'] = worst_run
    # glide: both toes low and moving together with the hips (the whole body slides, legs do nothing)
    hv_h = np.diff(hips[:, [0, 2]], axis=0) * FPS
    tv = {}; low = {}
    for t in ('LeftToes', 'RightToes'):
        p = P[t]; h = p[:, 1] - p[:, 1].min()
        tv[t] = np.diff(p[:, [0, 2]], axis=0) * FPS; low[t] = (h[:-1] < 0.03) & (h[1:] < 0.03)
    both = low['LeftToes'] & low['RightToes']
    sp = np.linalg.norm(hv_h, axis=1)
    same = (np.linalg.norm(tv['LeftToes'] - hv_h, axis=1) < 0.15) & (np.linalg.norm(tv['RightToes'] - hv_h, axis=1) < 0.15)
    g = both & same & (sp > 0.2)
    out['glide_m'] = np.sum(sp[g]) / FPS
    # lone slide: a low toe slides while the hips stay put (moonwalk / dragged foot during a still body)
    ls = 0.0
    for t in ('LeftToes', 'RightToes'):
        m_ = low[t] & (np.linalg.norm(tv[t], axis=1) > 0.3) & (sp < 0.1)
        ls = max(ls, np.sum(np.linalg.norm(tv[t], axis=1)[m_]) / FPS)
    out['lone_slide_m'] = ls
    return out
