"""E04 reference checker (own research code, Python, no Godot): runs the rules proposed in E04 on one sampled clip
and prints PASS / WARN / FAIL lines with frame numbers (60 frames a second).
  python3 -I quality_checks.py <character> <clip> <moment> [--fault=<kind>]
It reads the repo's imported Star Rail clips through fk.py. A port into tools/anim (GDScript) is future work."""
import os, sys, zlib
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import clipdata as cd

FPS = 60.0
QUIET = {'idle', 'stagger_loop', 'victory', 'ready_loop'}
STRIKES = {'basic', 'light', 'heavy'}
ATTACKS = STRIKES | {'ultimate'}
LOOPS = {'idle', 'stagger_loop', 'ready_loop'}
# limits (degrees, metres, frames at 60 per second); see the E04 rules table for the evidence
SPIKE_SCORE = 8.0        # (in + out turn) / straight-line turn, both over 16 degrees
SNAP_RATIO = 10.0        # a step over 8 degrees and 10 times both neighbours
CALM_DEG = 12.0          # every other main bone turns less than this per frame within +-6 frames (Star Rail's calmest real spike: 15.9)
CALM_WINDOW = 6
REVERSAL_MOVE = 0.12     # share of neighbouring turns that point against each other (Star Rail max 0.067, 0.7 deg noise min 0.22)
REVERSAL_QUIET = 0.02
REPEAT_SHARE = 0.05      # share of moving frames where the whole body does not change (< 0.02 degree)
QUIET_WARN_DEG, QUIET_FAIL_DEG = 1.5, 4.0   # same as tools/anim/lint_recipe.py for calm moments
GLIDE_M = 0.05
LONE_SLIDE_QUIET_M = 0.02
BURST_WARN, PEAK_RATIO_WARN = 10, 8.0
HOME_M = 0.1
SEAM_POSE_DEG, SEAM_SPEED_WARN, SEAM_SPEED_FAIL = 1.0, 0.15, 0.30   # Star Rail loops reach 0.23


def run(cid, rot, pos, n, moment, glide_f0=None):
    lines = []
    def add(level, rule, text):
        lines.append((level, rule, text))
    G, P = cd.fk_fast(cid, rot, pos, n)
    if glide_f0 is not None:
        off = np.zeros((n, 3)); off[:, 0] = np.clip((np.arange(n) - glide_f0) / 30.0, 0, 1) * 0.3
        P = {b: v + off for b, v in P.items()}
    bones = [b for b in cd.MAIN if b in rot]
    steps = {b: cd.step_deg(rot[b]) for b in bones}
    S = np.stack([steps[b] for b in bones], 0)

    def calm(bi, f):
        others = np.delete(S, bi, 0)
        lo = max(0, f - CALM_WINDOW); hi = min(S.shape[1], f + CALM_WINDOW + 1)
        return others[:, lo:hi].max() < CALM_DEG, others[:, lo:hi].max()

    # R1 out-and-back spike
    for bi, b in enumerate(bones):
        q = rot[b]; s = steps[b]
        if len(s) < 3:
            continue
        d01, d12 = s[:-1], s[1:]
        d02 = np.degrees(2 * np.arccos(np.clip(np.abs(np.sum(q[2:] * q[:-2], -1)), 0, 1)))
        sc = np.where(d01 + d12 > 16, (d01 + d12) / np.maximum(d02, 1.0), 0)
        for i in np.nonzero(sc > SPIKE_SCORE)[0]:
            f = i + 1; ok, act = calm(bi, f)
            add('FAIL' if ok or moment in QUIET else 'WARN', 'R1 one-frame spike',
                f'{b} leaves its path by {d01[i]:.0f} deg and comes back at frame {f} (score {sc[i]:.0f}); '
                f'fastest other bone nearby {act:.0f} deg/frame')
    # R2 lone snap
    for bi, b in enumerate(bones):
        s = steps[b]
        if len(s) < 3:
            continue
        nb = np.maximum(np.maximum(s[:-2], s[2:]), 1.0)
        r = np.where(s[1:-1] > 8, s[1:-1] / nb, 0)
        for i in np.nonzero(r > SNAP_RATIO)[0]:
            f = i + 2; ok, act = calm(bi, f - 1)
            add('FAIL' if ok or moment in QUIET else 'WARN', 'R2 snap',
                f'{b} jumps {s[i + 1]:.0f} deg between frames {f - 1} and {f}, {r[i]:.0f} times its neighbours; '
                f'fastest other bone nearby {act:.0f} deg/frame')
    # R4 shaking
    rev = cnt = 0
    for b in bones:
        w = cd.axis_angle_deltas(rot[b]); mag = np.degrees(np.linalg.norm(w, axis=1))
        ok = (mag[:-1] > 0.1) & (mag[1:] > 0.1); rev += np.sum(ok & (np.sum(w[:-1] * w[1:], 1) < 0)); cnt += np.sum(ok)
    share = rev / cnt if cnt else 0.0
    lim = REVERSAL_QUIET if moment in QUIET else REVERSAL_MOVE
    add('FAIL' if share > lim else 'PASS', 'R4 shaking', f'{share:.3f} of turns reverse (limit {lim})')
    # R5 repeated frames
    tot = S.max(0); movingb = np.convolve(tot, np.ones(7) / 7, mode='same') > 0.5
    rep = np.sum((tot < 0.02) & movingb) / max(1, movingb.sum())
    add('FAIL' if rep > REPEAT_SHARE else 'PASS', 'R5 repeated frames', f'{rep:.3f} of moving frames repeat (limit {REPEAT_SHARE})')
    # R14 quiet moments stay quiet
    if moment in QUIET:
        bi, f = np.unravel_index(np.argmax(S), S.shape); m = S[bi, f]
        lvl = 'FAIL' if m > QUIET_FAIL_DEG else 'WARN' if m > QUIET_WARN_DEG else 'PASS'
        add(lvl, 'R14 quiet stays quiet', f'largest turn {m:.2f} deg/frame ({bones[bi]}, frame {f + 1})')
    # feet
    hips = P['Hips']; hv = np.diff(hips[:, [0, 2]], axis=0) * FPS; sp = np.linalg.norm(hv, axis=1)
    tv = {}; low = {}
    for t in ('LeftToes', 'RightToes'):
        p = P[t]; h = p[:, 1] - p[:, 1].min()
        tv[t] = np.diff(p[:, [0, 2]], axis=0) * FPS; low[t] = (h[:-1] < 0.03) & (h[1:] < 0.03)
    same = (np.linalg.norm(tv['LeftToes'] - hv, axis=1) < 0.15) & (np.linalg.norm(tv['RightToes'] - hv, axis=1) < 0.15)
    g = low['LeftToes'] & low['RightToes'] & same & (sp > 0.2)
    gm = np.sum(sp[g]) / FPS
    gf = np.nonzero(g)[0]
    where = f' (frames {gf[0]} to {gf[-1] + 1})' if len(gf) else ''
    add('PASS' if gm <= GLIDE_M else 'FAIL' if moment in QUIET else 'WARN', 'R6 body glides on flat feet',
        f'{gm:.2f} m{where}')
    if moment in QUIET:
        ls = 0.0
        for t in tv:
            m_ = low[t] & (np.linalg.norm(tv[t], axis=1) > 0.3) & (sp < 0.1)
            ls = max(ls, np.sum(np.linalg.norm(tv[t], axis=1)[m_]) / FPS)
        add('FAIL' if ls > LONE_SLIDE_QUIET_M else 'PASS', 'R7 planted foot slides', f'{ls:.3f} m')
    # R10 strike timing (warning only: compare with the source clip or the A03 targets)
    if moment in STRIKES:
        best = None
        for h in ('LeftHand', 'RightHand'):
            s = np.linalg.norm(np.diff(P[h] - hips, axis=0), axis=1) * FPS
            if best is None or s.max() > best.max():
                best = s
        s = best; pk = int(np.argmax(s)); thr = 0.25 * s[pk]; a = pk; b2 = pk
        while a > 0 and s[a - 1] > thr: a -= 1
        while b2 < len(s) - 1 and s[b2 + 1] > thr: b2 += 1
        burst = b2 - a + 1; mv = s > 0.25; ratio = s[pk] / np.median(s[mv]) if mv.sum() >= 3 else float('nan')
        lvl = 'WARN' if burst > BURST_WARN or ratio < PEAK_RATIO_WARN else 'PASS'
        add(lvl, 'R10 strike timing', f'fast part frames {a} to {b2 + 1} ({burst} frames), top hand speed {s[pk]:.1f} m/s at frame {pk}, '
            f'{ratio:.1f} times its usual speed')
    # R13 home
    if moment in ATTACKS:
        d = np.linalg.norm(hips[-1, [0, 2]] - hips[0, [0, 2]])
        add('FAIL' if d > HOME_M else 'PASS', 'R13 ends where it started', f'hips end {d:.2f} m from the start')
    # R15 loop seam
    if moment in LOOPS:
        worst_p = max(np.degrees(2 * np.arccos(min(1, abs(float(np.dot(rot[b][0], rot[b][-1])))))) for b in bones)
        worst_v = max(abs(steps[b][0] - steps[b][-1]) for b in bones)
        add('FAIL' if worst_p > SEAM_POSE_DEG else 'PASS', 'R15 loop seam pose', f'{worst_p:.2f} deg')
        add('FAIL' if worst_v > SEAM_SPEED_FAIL else 'WARN' if worst_v > SEAM_SPEED_WARN else 'PASS', 'R15 loop seam speed',
            f'{worst_v:.3f} deg/frame')
    return lines


def main():
    args = [a for a in sys.argv[1:] if not a.startswith('--')]
    cid, clip, moment = args
    fault = next((a.split('=', 1)[1] for a in sys.argv if a.startswith('--fault=')), None)
    rot, pos, n = cd.sample(cid, clip); g0 = None; info = ''
    if fault:
        rng = np.random.default_rng(zlib.crc32((cid + '/' + clip + '/' + fault).encode()))
        rot, pos, n, info = cd.fault(fault, rot, pos, n, rng)
        if fault == 'glide':
            g0 = info
    print(f'{cid} {clip} ({moment}), {n} frames' + (f', planted fault: {fault} {info}' if fault else ''))
    for lvl, rule, text in run(cid, rot, pos, n, moment, g0):
        print(f'{lvl:4s}  {rule}: {text}')


if __name__ == '__main__':
    main()
