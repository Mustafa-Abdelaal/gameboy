"""D05: suggest when a move's trail, hit effect and dust should start and stop, from the clip itself.

Reads one attack clip of an imported character (no Godot needed), finds the weapon hand's fast part
around a hit mark, the follow-through, and the frames where a foot lands or leaves the floor, and
prints the cue frames for the move timeline (30 frames a second, 0 = contact, as in
content/presentation/timelines/*.tres).

Usage, from the repo root:
  python3 -I docs/research/animation/results/D05-scripts/fx_timing.py <char> <clip> [--mark SECONDS]
         [--hand RightHand] [--weapon-bone weapon_JNT]
  <clip> is the name in assets/characters/<char>/<char>_imported.res, e.g. Ani_Skill01.
  Without --mark the first mark of imported/<clip> in content/clip_marks/<char>.tres is used.

Thresholds are the D05 rules (results/D05-trails-and-effects-with-motion.md); change them only
with a reason. Reads data, writes nothing."""
import argparse, os, re, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
os.environ.setdefault('GAMEBOY_REPO', os.getcwd())
import fk

FPS = 60
FAST_SHARE = 0.25     # the fast part: weapon hand above this share of its top speed (A06 uses a quarter)
GROUND_BAND = 0.025   # m above the foot's lowest height in the clip that still counts as on the floor
LIFTED = 0.05         # m above that lowest height that counts as clearly in the air
STILL = 0.6           # m/s: a foot slower than this on the floor is planted

def read_mark(repo, char, clip):
    p = os.path.join(repo, 'content', 'clip_marks', char + '.tres')
    if not os.path.exists(p):
        return None
    m = re.search(r'"imported/%s": PackedFloat32Array\(([^)]*)\)' % re.escape(clip), open(p).read())
    return float(m.group(1).split(',')[0]) if m else None

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('char'); ap.add_argument('clip')
    ap.add_argument('--mark', type=float); ap.add_argument('--hand', default='RightHand')
    ap.add_argument('--weapon-bone', default=None)
    a = ap.parse_args()
    repo = os.environ['GAMEBOY_REPO']
    mark = a.mark if a.mark is not None else read_mark(repo, a.char, a.clip)
    if mark is None:
        sys.exit('no hit mark: pass --mark SECONDS')
    c = fk.Char(a.char)
    rot, pos, n = c.sample(a.clip)
    lead = a.weapon_bone or a.hand
    bones = [lead, 'LeftFoot', 'RightFoot', 'Hips']
    G, P = c.fk(rot, pos, n, bones)
    hit = int(round(mark * FPS))
    spd = np.r_[0, np.linalg.norm(np.diff(P[lead], axis=0), axis=1) * FPS]
    lo, hi = max(hit - 12, 1), min(hit + 4, n - 1)
    peak = lo + int(np.argmax(spd[lo:hi + 1]))
    thr = FAST_SHARE * spd[peak]
    start = peak
    while start > 1 and spd[start - 1] > thr:
        start -= 1
    end = peak
    while end < n - 1 and spd[end + 1] > thr:
        end += 1
    print(f'{a.char} {a.clip}: {n} frames at 60/s, hit mark {mark:.3f} s = frame {hit}')
    print(f'  {lead}: fast part frames {start} to {end}, top speed {spd[peak]:.1f} m/s at frame {peak} ({peak-hit:+d} from the mark)')
    if peak > hit + 1:
        print('  WARNING: the weapon is still speeding up after the mark; check the mark (contact should be at or just after the top speed)')
    events = []
    for foot in ('LeftFoot', 'RightFoot'):
        y = P[foot][:, 1]; base = float(np.percentile(y, 10))  # the floor: low, but not one odd frame
        fs = np.r_[0, np.linalg.norm(np.diff(P[foot], axis=0), axis=1) * FPS]
        on = (y <= base + GROUND_BAND) & (fs < STILL)
        air = y > base + LIFTED
        was_air = bool(air[0])  # a clip that starts in the air reports only its landing
        for i in range(1, n):
            if air[i]:
                if not was_air:
                    j = i
                    while j > 1 and y[j - 1] > base + GROUND_BAND:
                        j -= 1  # back to the last frame on the floor: the push-off
                    events.append((j, foot, 'leaves the floor'))
                was_air = True
            elif on[i] and was_air:
                events.append((i, foot, 'lands (plant)'))
                was_air = False
    hy = P['Hips'][:, 1]
    print('  feet:', '; '.join(f'{f} {w} at {i} ({i-hit:+d})' for i, f, w in sorted(events)) or 'no lift-off or landing found')
    def tl(frame):  # 60/s clip frame -> 30/s timeline frame from contact
        return int(np.floor((frame - hit) / 2.0)) if frame < hit else int(np.ceil((frame - hit) / 2.0))
    on_f = start - 1
    off_f = min(max(end, hit) + 2, hit + 8)
    print('\n  Suggested cues (timeline frames at 30/s, 0 = contact):')
    print(f'    trail_on   frame {tl(on_f):+d}   (clip frame {on_f}: one frame before the fast part)')
    print(f'    vfx (hit)  frame +0    (clip frame {hit}: the hit spark and ring start on contact)')
    print(f'    trail_off  frame {tl(off_f):+d}   (clip frame {off_f}: 2 after contact or after the fast part, whichever is later; at most 8)')
    for i, f, w in sorted(events):
        if 'lands' in w and abs(i - hit) <= 40:
            print(f'    dust at {f} frame {tl(i):+d}   (clip frame {i}: {w})')
        if 'leaves' in w and abs(i - hit) <= 40:
            print(f'    dust at {f} frame {tl(i):+d}   (clip frame {i}: push-off, only if the move jumps or dashes)')
    print(f'    trail lifetime: at least {max(0.15, (hit - start + 2) / FPS):.2f} s so the whole fast part is still drawn at contact')
    if peak < hit - 6:
        print('  NOTE: the weapon hand peaks more than 6 frames before the mark; the blow may be dealt by another part (body, other hand) or the mark is late')

if __name__ == '__main__':
    main()
