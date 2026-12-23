"""C01 gun basic: two pistol shots. Poses from tools/anim/recipes/Shoot.json (aim and kick) and HeavyHeadshot.json (draw);
home = the relaxed stance numbers the other templates use. Left-handed like Shoot.json; "mirror": true makes it right-handed."""
import json, sys
REPO, OUT = sys.argv[1], sys.argv[2]
S = json.load(open(f"{REPO}/tools/anim/recipes/Shoot.json"))['keys']
H = json.load(open(f"{REPO}/tools/anim/recipes/HeavyHeadshot.json"))['keys']
def at(keys, ch, t):
    for k in keys.get(ch, []):
        if abs(k[0] - t) < 1e-6: return list(k[1:])
    return None
HOME = {"Hips_pos": [0, -0.012, 0], "Hips": [0, 0, 0], "Spine": [2, 0, 0], "Chest": [1, 0, 0], "UpperChest": [0, 0, 0],
        "Neck": [-2, 0, 0], "Head": [-1, 0, 0], "L_Shoulder": [0, 0, -5], "L_UpperArm": [-4, 0, -54], "L_LowerArm": [-16, 0, 0],
        "L_Hand": [0, 0, 0], "L_curl": [0.25], "L_FootPos": [0, 0, 0], "L_Foot": [0, 0, 0], "R_UpperArm": [-4, 0, 54],
        "R_LowerArm": [-16, 0, 0], "R_curl": [0.25], "R_FootPos": [0, 0, 0], "R_Foot": [0, 0, 0]}
def mix(a, b, u): return [round(x + (y - x) * u, 4) for x, y in zip(a, b)]
keys = {}
for ch in HOME:
    home = HOME[ch]
    aim = at(S, ch, 0.0) or HOME[ch]
    kick = at(S, ch, 0.05) or aim
    draw = at(H, ch, 0.14) or aim            # HeavyHeadshot's raised-arm moment
    if 'Foot' in ch: draw = mix(home, aim, 0.5)   # the feet take the whole raise to settle
    if ch == 'L_Hand': kick = [max(-60.0, kick[0])] + kick[1:]   # keep the wrist within 60
    kick2 = mix(aim, kick, 0.8)              # second shot: 80 % of the first kick
    recover = mix(aim, kick, 0.1)            # 10 % of the kick left at the end of the recovery
    head_nod = ch == 'Head'
    # wind-up: the hand goes back to the hip (holster) and grips, the body starts to turn
    PULL = {"L_UpperArm": [14, -12, -62], "L_LowerArm": [-55, 0, 0], "L_Hand": [-10, 0, 0], "L_curl": [0.9]}
    pull = PULL.get(ch, mix(home, aim, 0.3))
    seq = [(8, pull, 'out'),
           (12, pull, 'inout'),                 # grip held for 4 frames
           (20, draw, 'out'),                # raise the gun: fast start, slow arrival
           (26, aim, 'inout'),               # aim settles (a short, almost still wait)
           (29, aim, 'inout'),               # still aiming: shot 1 fires on frame 30
           (31 + (4 if head_nod else 0), kick, 'snap'),   # kick in 1-2 frames; the head nods 4 frames later
           (45, mix(aim, kick, 0.3), 'out'),  # shot 2 comes before the arm is fully back (C07 R9: half back by +15)
           (47 + (4 if head_nod else 0), kick2, 'snap'),  # shot 2 fires on frame 46, 80 % of the first kick
           (64, recover, 'out'),             # back to the aim over 17 frames
           (86, mix(aim, home, 0.03), 'inout'),           # hold the aim, drifting a little (C07 R13: 28-44 frames still after the release)
           (110, home, 'inout')]             # lower the gun
    # body first on the big moves (raise and lower): hips 3 frames, back 2, head 2 before the gun arm (C07 R15, A06)
    lead = 3 if ch in ('Hips', 'Hips_pos') or 'Foot' in ch else 2 if ch in ('Spine', 'Chest', 'UpperChest', 'Head', 'Neck') else 0
    seq = [(f - lead if f in (8, 20, 110) else f, v, e) for f, v, e in seq]
    keys[ch] = [[round(f / 60, 4)] + v + [e] for f, v, e in seq]
r = {"name": "C01BasicGun", "length": 2.0, "loop": False, "hold_end": False, "interp": "eased", "side": "left",
     "base": "stance_relaxed", "keys": keys,
     "_note": "C01 gun basic: shots fire on frames 30 and 46; poses from Shoot.json and HeavyHeadshot.json; mirror for right hand"}
json.dump(r, open(f"{OUT}/C01BasicGun.json", 'w'), indent=1)
print('wrote C01BasicGun')
