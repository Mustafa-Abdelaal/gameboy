"""Find the beats of a ranged or casting clip: fast hand moves (with their direction), holds, and the pose
at each. Own code for C07. Usage: python -I events.py <source> [marks in seconds, comma separated]"""
import os, sys, numpy as np
sys.path.insert(0, os.path.dirname(__file__))
import c07_lib as L

FPS = 60.0
HOLD_TURN = 1.0     # deg/frame: every main bone turns less than this -> "holding"
HOLD_MIN = 6        # frames
PEAK_MIN = 1.5      # hip-metres per second


def hand_dir(b, side):
    H = b[side + 'Hand'][0]
    M = b.get(side + 'MiddleProximal', b.get(side + 'IndexProximal'))[0]
    d = M - H
    hz = np.linalg.norm(d[:, [0, 2]], axis=1)
    return np.degrees(np.arctan2(d[:, 1], hz)), np.degrees(np.arctan2(d[:, 0], d[:, 2]))


def runs(mask, minlen):
    out = []; i = 0; n = len(mask)
    while i < n:
        if mask[i]:
            j = i
            while j < n and mask[j]: j += 1
            if j - i >= minlen: out.append((i, j - 1))
            i = j
        else:
            i += 1
    return out


def describe(src, marks=()):
    b, n, h = L.load(src)
    s = L.signals(b, n)
    res = {'src': src, 'frames': n, 'holds': [], 'peaks': [], 'marks': list(marks)}
    hold = s['max_turn'] < HOLD_TURN
    res['holds'] = runs(hold, HOLD_MIN)
    for side in ['Left', 'Right']:
        sp = s[side + '_speed']; rel = s[side + '_rel']
        pitch, yawh = hand_dir(b, side)
        s[side + '_hpitch'] = pitch
        for i in range(1, n - 1):
            if sp[i] >= PEAK_MIN and sp[i] >= sp[i - 1] and sp[i] > sp[i + 1]:
                # extent of the move: back to under 25% of the peak on both sides
                a = i
                while a > 0 and sp[a] > 0.25 * sp[i]: a -= 1
                e = i
                while e < n - 1 and sp[e] > 0.25 * sp[i]: e += 1
                d = rel[e] - rel[a]
                res['peaks'].append(dict(side=side, frame=i, peak=round(float(sp[i]), 2), start=a, end=e,
                                         rise=i - a, fall=e - i,
                                         move_fwd=round(float(d[2]), 3), move_up=round(float(d[1]), 3), move_side=round(float(d[0]), 3),
                                         ext_end=round(float(s[side + '_ext'][e]), 2), yaw_end=round(float(s[side + '_aim_yaw'][e])),
                                         elev_end=round(float(s[side + '_aim_elev'][e])),
                                         fing_start=round(float(s.get(side + '_finger_curl', np.zeros(n))[a])),
                                         fing_end=round(float(s.get(side + '_finger_curl', np.zeros(n))[e])),
                                         hand_pitch_start=round(float(pitch[a])), hand_pitch_end=round(float(pitch[e]))))
    res['peaks'].sort(key=lambda p: (p['side'], p['start'], -p['peak']))
    merged = []
    for pk in res['peaks']:
        if merged and merged[-1]['side'] == pk['side'] and pk['start'] <= merged[-1]['end'] and pk['start'] >= merged[-1]['start'] - 2 and abs(pk['end'] - merged[-1]['end']) <= 3:
            if pk['peak'] > merged[-1]['peak']:
                keep = dict(pk); keep['start'] = min(pk['start'], merged[-1]['start']); merged[-1] = keep
            continue
        merged.append(pk)
    res['peaks'] = sorted(merged, key=lambda p: p['frame'])
    return res, b, s, n


def show(res, s):
    print(f"## {res['src']}  {res['frames']} frames ({res['frames']/FPS:.2f} s)  marks: " +
          ', '.join(f'{m:.3f} s = f{int(round(m*FPS))}' for m in res['marks']))
    print('holds (every main bone under 1 deg/frame):', ', '.join(f'f{a}-{e} ({e-a+1}f)' for a, e in res['holds']) or 'none')
    for p in res['peaks']:
        print(f"  {p['side'][0]} peak f{p['frame']:3d} {p['peak']:4.1f} m/s  f{p['start']}-{p['end']} (rise {p['rise']}, fall {p['fall']})"
              f"  move fwd {p['move_fwd']:+.2f} up {p['move_up']:+.2f} side {p['move_side']:+.2f}"
              f"  end: ext {p['ext_end']} yaw {p['yaw_end']} elev {p['elev_end']}  fingers {p['fing_start']}->{p['fing_end']}"
              f"  hand pitch {p['hand_pitch_start']}->{p['hand_pitch_end']}")


if __name__ == '__main__':
    os.environ.setdefault('GAMEBOY_REPO', '.')
    marks = [float(x) for x in sys.argv[2].split(',')] if len(sys.argv) > 2 and sys.argv[2] else []
    res, b, s, n = describe(sys.argv[1], marks)
    show(res, s)
