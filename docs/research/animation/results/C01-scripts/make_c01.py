"""C01: build the basic-attack templates (fist, magic, gun) from the repo's tested poses with the C01 timing table.
Own code. Poses come from .claude/skills/animate-moves/templates/{punch,cast}.json and tools/anim/recipes/{Shoot,HeavyHeadshot}.json.
Timing: C01 phase frames (60 fps) plus per-body-part lead/lag offsets from A06 (hips lead, arms settle last)."""
import json, sys, copy
REPO = sys.argv[1]; OUT = sys.argv[2]
def load(p): return json.load(open(f"{REPO}/{p}"))
def group(ch, side):
    s = 'R_' if side == 'right' else 'L_'
    if ch in ('Hips', 'Hips_pos') or ch.endswith('FootPos') or ch.endswith('_Foot'): return 'hips'
    if ch in ('Spine', 'Chest'): return 'torso'
    if ch in ('UpperChest', 'Neck') or ch == s + 'Shoulder': return 'upper'
    if ch == s + 'UpperArm': return 'arm'
    if ch == s + 'LowerArm': return 'fore'
    if ch in (s + 'Hand', s + 'curl'): return 'hand'
    if ch == 'Head': return 'head'
    return 'free'
# frames each group is EARLIER (-) or LATER (+) than the phase's frame (A06 section 5.1 pattern)
OFF = {
 'windup':  dict(hips=-3, torso=-2, upper=-1, arm=0, fore=0, hand=0, head=-2, free=-1),
 'loaded':  dict(hips=-8, torso=-3, upper=-3, arm=0, fore=0, hand=-1, head=-2, free=-1),
 'contact': dict(hips=-2, torso=-1, upper=0, arm=0, fore=0, hand=0, head=1, free=1),
 'far':     dict(hips=0, torso=-1, upper=1, arm=0, fore=2, hand=-1, head=1, free=2),
 'settled': dict(hips=0, torso=-4, upper=0, arm=4, fore=5, hand=-1, head=3, free=1),
 'holdend': dict(hips=-4, torso=-4, upper=-3, arm=0, fore=1, hand=1, head=2, free=0),
 'home':    dict(hips=-4, torso=-3, upper=-2, arm=0, fore=1, hand=1, head=-6, free=0),
}
EASE = dict(windup='out', loaded='inout', contact='in', far='out', settled='inout', holdend='inout', home='inout')
def val(keys, t):
    for k in keys:
        if abs(k[0] - t) < 1e-6: return [x for x in k[1:] if not isinstance(x, str)]
    raise KeyError(t)
def lerp(a, b, u): return [x + (y - x) * u for x, y in zip(a, b)]
def rnd(v): return [round(x, 4) if abs(x) < 1 else round(x, 2) for x in v]
def build(src, name, side, length_f, frames, poses_t, extra_far=0.12, drift=0.04, note=''):
    """poses_t: source times for windup, loaded, contact, follow, home. frames: C01 frame per phase."""
    keys = {}
    for ch, ks in src['keys'].items():
        W, L, C, F, H = (val(ks, poses_t[p]) for p in ('windup', 'loaded', 'contact', 'follow', 'home'))
        X = lerp(C, F, 1 + extra_far)            # a little past the follow pose, then settle back to it
        E = lerp(F, H, drift)                    # end of hold: drifts a few percent toward home
        g = group(ch, side)
        seq = [('windup', W), ('loaded', L), ('contact', C), ('far', X), ('settled', F), ('holdend', E), ('home', H)]
        out = []; last = -1
        for ph, v in seq:
            f = frames[ph] + OFF[ph][g]
            f = max(f, last + 2)                 # keep keys in order, at least 2 frames apart
            last = f
            out.append([round(f / 60, 4)] + rnd(v) + [EASE[ph]])
        keys[ch] = out
    r = {"name": name, "length": round(length_f / 60, 4), "loop": False, "hold_end": False, "interp": "eased",
         "side": side, "base": src.get('base', 'stance_relaxed'), "keys": keys}
    if note: r["_note"] = note
    return r
punch = load('.claude/skills/animate-moves/templates/punch.json')
cast = load('.claude/skills/animate-moves/templates/cast.json')
fist = build(punch, 'C01BasicFist', 'right', 96,
             dict(windup=14, loaded=22, contact=26, far=30, settled=38, holdend=56, home=84),
             dict(windup=0.25, loaded=0.36, contact=0.41, follow=0.47, home=1.3),
             extra_far=0.12, note='C01 fist basic: poses from templates/punch.json, C01 timing, A06 offsets')
magic = build(cast, 'C01BasicMagic', 'right', 120,
              dict(windup=24, loaded=34, contact=39, far=44, settled=52, holdend=80, home=110),
              dict(windup=0.5, loaded=0.85, contact=0.98, follow=1.55, home=2.1), extra_far=0.08,
              note='C01 magic basic: poses from templates/cast.json, C01 timing, A06 offsets')
for r in (fist, magic):
    json.dump(r, open(f"{OUT}/{r['name']}.json", 'w'), indent=1)
    print('wrote', r['name'], r['length'], 's')
