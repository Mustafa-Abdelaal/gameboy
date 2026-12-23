#!/usr/bin/env python3
"""pose_words.py: say in plain words what each key pose of a recipe does, and check it against what you meant.

  python3 pose_words.py <recipe.json>                          print the pose words at every key time
  python3 pose_words.py <recipe.json> --write-expect <out.json> save those words as an expect file
  python3 pose_words.py <recipe.json> --expect <expect.json>    FAIL where the pose is clearly not what the file says

An expect file lists, per key time in seconds, the words you meant, for example:
  {"0.62": {"R_hand": ["in front", "shoulder height"], "chest": "ahead"}}
Parts: R_hand, L_hand (height, forward, side words), R_elbow, L_elbow, hands, chest, lean.
Words: above shoulder / shoulder height / below shoulder; in front / beside chest / behind chest;
its right side / middle / its left side; straight / bent / bent tight; hands close / hands apart /
hands wide; turned right / ahead / turned left; leaning forward / upright / leaning back.

Upper body only: legs, finger curl and hand targets (R_HandPos and the like) are not read.
Needs numpy and the E02 rebuild of the recipe maths (recipe.py, fk.py, anims.py, glbskel.py, gdres.py
in ../). Rig: Saber unless --rig names another character folder. Exit 0 = no FAIL, 1 = FAIL.
"""
import argparse, json, os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
os.environ.setdefault('GAMEBOY_REPO', os.path.abspath(os.path.join(HERE, *['..'] * 6)))
sys.path.insert(0, os.path.join(HERE, '..'))
import recipe, posewords as pw

# Margins: a word only counts as wrong when the value is this far past the edge of the word
# meant (X1b: 1.5 x base caught 46 of 61 planted mistakes, every one that moved a hand 30 cm or more,
# and flagged 3 of 160 recipes with +-5 degree noise on every angle).
MARGIN = {'hand_height': 0.075, 'hand_forward': 0.075, 'hand_side': 0.075, 'elbow': 15,
          'hands_apart': 0.075, 'chest_turn': 7.5, 'lean': 4.5}
PART = {'R_hand': ('R_hand_height', 'R_hand_forward', 'R_hand_side'),
        'L_hand': ('L_hand_height', 'L_hand_forward', 'L_hand_side'),
        'R_elbow': ('R_elbow',), 'L_elbow': ('L_elbow',), 'hands': ('hands_apart',),
        'chest': ('chest_turn',), 'lean': ('lean',)}
SHORT = {'chest turned right': 'turned right', 'chest ahead': 'ahead', 'chest turned left': 'turned left'}


def margin(name):
    return MARGIN[[k for k in MARGIN if name.endswith(k)][0]]


def word_list(name):
    lo, hi, w, _ = pw.spec(name)
    return [SHORT.get(x, x) for x in w]


def check(name, value, want):
    """'' if fine, else a reason. want is one word from word_list(name)."""
    lo, hi, _, _ = pw.spec(name)
    i = word_list(name).index(want)
    m = margin(name)
    if i == 0 and value > lo + m: bad = True
    elif i == 2 and value < hi - m: bad = True
    elif i == 1 and not (lo - m <= value <= hi + m): bad = True
    else: bad = False
    if not bad: return ''
    lo_, hi_, w, _ = pw.spec(name)
    got = SHORT.get(pw._bin(value, lo_, hi_, w), pw._bin(value, lo_, hi_, w))
    return f'is "{got}" ({value:.2f}), meant "{want}"'


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('recipe'); ap.add_argument('--rig', default='saber')
    ap.add_argument('--expect'); ap.add_argument('--write-expect')
    a = ap.parse_args()
    r = json.load(open(a.recipe)); rig = recipe.Rig(a.rig)
    rb = pw.readback(r, rig)
    if a.write_expect:
        out = {}
        for t, v in rb:
            w = {k: SHORT.get(x, x) for k, x in pw.words(v).items()}
            out[f'{t:.2f}'] = {p: [w[n] for n in names] if len(names) > 1 else w[names[0]] for p, names in PART.items()}
        json.dump(out, open(a.write_expect, 'w'), indent=1); print('wrote', a.write_expect); return 0
    if not a.expect:
        print(pw.text(r, rig)); return 0
    exp = json.load(open(a.expect)); fails = 0
    times = {f'{t:.2f}': v for t, v in rb}
    for t, parts in exp.items():
        if t not in times:
            print(f'FAIL {t}s: no key at this time. Key times: {", ".join(times)}'); fails += 1; continue
        v = times[t]
        for part, wants in parts.items():
            wants = wants if isinstance(wants, list) else [wants]
            for want in wants:
                names = [n for n in PART[part] if want in word_list(n)]
                if not names:
                    print(f'FAIL {t}s {part}: unknown word "{want}"'); fails += 1; continue
                why = check(names[0], v[names[0]], want)
                if why: print(f'FAIL {t}s (frame {round(float(t)*60)}) {part}: {why}'); fails += 1
    print('PASS' if not fails else f'{fails} FAIL')
    return 1 if fails else 0


if __name__ == '__main__':
    sys.exit(main())
