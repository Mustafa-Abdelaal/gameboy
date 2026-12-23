"""D06: suggest when a move's sounds should start, from the clip itself and the sound files.

Reads one attack clip of an imported character (no Godot needed) with the D05 forward-kinematics
reader, finds the weapon hand's top speed near the hit mark and the frames where a foot lands, reads
where the whoosh file is loudest, and prints the start frame of each sound in clip frames (60 a
second) and timeline frames (30 a second, 0 = contact, as in content/presentation/timelines/*.tres).

Usage, from the repo root:
  python3 -I docs/research/animation/results/D06-scripts/sound_cues.py <char> <clip>
         [--mark SECONDS] [--hand RightHand] [--weapon-bone weapon_JNT]
         [--whoosh res_path_or_file.wav ...] [--light | --heavy]
Without --whoosh it reads assets/audio/sfx/swoosh/swing_light_*.wav (or swing_heavy_* with --heavy).
Rules are the D06 rules (results/D06-sound-and-voice-sync.md). Reads data, writes nothing."""
import argparse, glob, os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', 'D05-scripts'))
sys.path.insert(0, HERE)
os.environ.setdefault('GAMEBOY_REPO', os.getcwd())
import fk                      # D05 copy of the A06 reader
from fx_timing import read_mark, GROUND_BAND, LIFTED, STILL
from sound_shape import load   # wav reader

FPS = 60
LIGHT_HURT_DELAY = 6   # frames: Star Rail's LightHitVODelayTime 0.1 s
STEP_MERGE = 3         # a foot plant this close to contact is covered by the impact

def loudest_frame(path):
    x, sr = load(path)
    win = int(sr * 0.010); m = len(x) // win
    rms = np.sqrt((x[:m * win].reshape(m, win) ** 2).mean(axis=1) + 1e-12)
    return float(np.argmax(rms)) * 0.010 * FPS

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('char'); ap.add_argument('clip')
    ap.add_argument('--mark', type=float); ap.add_argument('--hand', default='RightHand')
    ap.add_argument('--weapon-bone', default=None)
    ap.add_argument('--whoosh', nargs='*'); ap.add_argument('--heavy', action='store_true')
    a = ap.parse_args()
    repo = os.environ['GAMEBOY_REPO']
    mark = a.mark if a.mark is not None else read_mark(repo, a.char, a.clip)
    if mark is None:
        sys.exit('no hit mark: pass --mark SECONDS')
    files = a.whoosh or sorted(glob.glob(os.path.join(repo, 'assets/audio/sfx/swoosh', 'swing_%s_*.wav' % ('heavy' if a.heavy else 'light'))))
    files = [os.path.join(repo, f[6:]) if f.startswith('res://') else f for f in files]
    peaks = [loudest_frame(f) for f in files]
    wl = int(round(float(np.median(peaks)))) if peaks else 6
    c = fk.Char(a.char)
    rot, pos, n = c.sample(a.clip)
    lead = a.weapon_bone or a.hand
    G, P = c.fk(rot, pos, n, [lead, 'LeftFoot', 'RightFoot'])
    hit = int(round(mark * FPS))
    spd = np.r_[0, np.linalg.norm(np.diff(P[lead], axis=0), axis=1) * FPS]
    lo, hi = max(hit - 12, 1), min(hit + 4, n - 1)
    top = lo + int(np.argmax(spd[lo:hi + 1]))
    thr = 0.25 * spd[top]; start = top
    while start > 1 and spd[start - 1] > thr:
        start -= 1
    plants = []
    for foot in ('LeftFoot', 'RightFoot'):
        y = P[foot][:, 1]; base = float(np.percentile(y, 10))
        fs = np.r_[0, np.linalg.norm(np.diff(P[foot], axis=0), axis=1) * FPS]
        on = (y <= base + GROUND_BAND) & (fs < STILL); air = y > base + LIFTED; was = bool(air[0])
        for i in range(1, n):
            if air[i]: was = True
            elif on[i] and was:
                plants.append((i, foot)); was = False
    tl = lambda f: int(np.floor((f - hit) / 2.0)) if f < hit else int(np.ceil((f - hit) / 2.0))
    whoosh = max(top - wl, 0)
    baked = wl > 40  # a whole-move file (Star Rail style): it must start on clip frame 0
    rows = [(1, 'shout (attack voice)', 'with the move, clip frame 1; it peaks in the wind-up'),
            (0, 'whole-move sound (baked)', f'clip frame 0; its loudest point is {wl} f in, so it lands at {wl-hit:+d} from contact') if baked else
            (whoosh, 'whoosh start', f'its loudest point ({wl} f into the file, median of {len(peaks)}) lands on top hand speed, frame {top}'),
            (hit, 'impact + style sound', 'on contact; the transient is in the first frame of the file'),
            (hit, 'target hurt voice, heavy hit', 'on contact'),
            (hit + LIGHT_HURT_DELAY, 'target hurt voice, light hit', '6 frames after contact (Star Rail delays light-hit voice 0.1 s)')]
    for i, foot in plants:
        if abs(i - hit) <= STEP_MERGE:
            rows.append((i, f'step {foot} (skip)', 'within 3 frames of contact: the impact covers it'))
        elif -60 <= i - hit <= 60:
            rows.append((i, f'step {foot}', 'on the frame the foot lands, same frame as its dust'))
    print(f'{a.char} {a.clip}: {n} frames at 60/s, contact (hit mark) frame {hit}; {lead} fast part from {start}, top speed at {top} ({top-hit:+d})')
    print('  clip f  timeline f  sound                              why')
    for f, what, why in sorted(rows):
        print(f'  {f:6d}  {tl(f):+10d}  {what:34s} {why}')
    if not baked and whoosh < start - 4:
        print('  NOTE: the whoosh starts more than 4 frames before the fast part; use a shorter whoosh file')

if __name__ == '__main__':
    main()
