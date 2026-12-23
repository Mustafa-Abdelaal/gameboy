"""Build C02LightFlurry: a light attack (many small hits) from the poses of A03's heavy and C02SkillLunge.
Three small strikes 14 frames apart, then a bigger last one 23 frames later, low held finish.
Usage: python3 -I make_c02light.py <out.json>"""
import json, sys
f = lambda fr: round(fr / 60, 4)
# poses (degrees) reused from A03's heavy slash: W = wind-up, C = contact (forehand), B = back-hand contact (half way back)
WIND = dict(ua=[-20, 0, -35], la=[-45, 0, 0], h=[-15, 0, 0])      # small wind-up: half of A03's
SMALL = dict(ua=[-20, 45, 0], la=[-10, 0, 0], h=[0, 0, 30])       # small forehand contact
OVER = dict(ua=[-20, 70, 0], la=[-12, 0, 0], h=[0, 0, 40])        # forehand carried a little further (sets up the back-hand)
BACK = dict(ua=[-18, 0, -50], la=[-35, 0, 0], h=[-10, 0, 0])       # back-hand contact
FORE = dict(ua=[-22, 74, 0], la=[-6, 0, 0], h=[0, 0, 45])         # A03's full contact, for the last hit
BIGW = dict(ua=[-33, 0, -86], la=[-65, 0, 0], h=[-20, 0, 0])
FOLL = dict(ua=[40, 112, 0], la=[-14, 0, 0], h=[0, 0, 60])
# (frame, arm pose, hips yaw, hips pos, back yaw, ease)  -- hips lead the arm by 2 frames, the back by 1 (A03)
beats = [
    (16, WIND, -18, [-0.02, -0.05, -0.06], -8, 'out'),
    (22, WIND, -20, [-0.02, -0.06, -0.07], -9, 'inout'),
    (26, SMALL, 8, [0.0, -0.08, 0.06], 4, 'in'),      # hit 1
    (34, OVER, 12, [0.0, -0.07, 0.07], 5, 'out'),
    (40, BACK, -14, [0.0, -0.08, 0.02], -7, 'in'),     # hit 2 (back-hand)
    (48, BACK, -16, [0.0, -0.07, 0.0], -8, 'out'),
    (54, SMALL, 10, [0.0, -0.09, 0.08], 5, 'in'),      # hit 3
    (66, BIGW, -34, [-0.02, -0.10, -0.12], -11, 'out'),  # gather for the last hit
    (72, BIGW, -37, [-0.02, -0.11, -0.13], -12, 'inout'),
    (77, FORE, 8, [0.0, -0.17, 0.20], 4, 'in'),       # last, biggest hit
    (86, FOLL, 28, [0.02, -0.22, 0.28], 10.5, 'out'),
    (108, FOLL, 28, [0.02, -0.21, 0.27], 10.5, 'inout'),
]
END = 140; HOME = 134
keys = {c: [] for c in ['Hips_pos', 'Hips', 'Spine', 'Chest', 'UpperChest', 'Neck', 'Head', 'R_Shoulder', 'R_UpperArm', 'R_LowerArm', 'R_Hand', 'R_curl',
                        'L_UpperArm', 'L_LowerArm', 'L_curl', 'R_FootPos', 'L_FootPos']}
for fr, arm, yaw, hp, back, ease in beats:
    keys['Hips_pos'].append([f(fr - 2), *hp, ease]); keys['Hips'].append([f(fr - 2), 0, yaw, 0, ease])
    for c in ('Spine', 'Chest'): keys[c].append([f(fr - 1), 3 if yaw > 0 else -2, back, 0.0, ease])
    keys['UpperChest'].append([f(fr - 1), 0, round(back * 0.8, 1), 0.0, ease])
    keys['Neck'].append([f(fr), 0, -round(yaw * 0.6), 0, ease]); keys['Head'].append([f(fr), 0, -round(yaw * 0.6), 0, ease])
    keys['R_UpperArm'].append([f(fr), *arm['ua'], ease]); keys['R_LowerArm'].append([f(fr), *arm['la'], ease]); keys['R_Hand'].append([f(fr), *arm['h'], ease])
    keys['R_Shoulder'].append([f(fr), 0, 14 if arm in (FORE, FOLL, SMALL, OVER) else 0, -10 if arm in (WIND, BIGW) else 0, ease])
    keys['R_curl'].append([f(fr), 1.0, ease])
    keys['L_UpperArm'].append([f(fr), -42 if arm in (WIND, BIGW) else 5, 0, -48 if arm in (WIND, BIGW) else -44, ease])
    keys['L_LowerArm'].append([f(fr), -38 if arm in (WIND, BIGW) else -32, 0, 0, ease]); keys['L_curl'].append([f(fr), 0.3, ease])
    lunge = fr >= 77
    keys['R_FootPos'].append([f(fr - 2), -0.04, 0, -0.20 if fr >= 66 else -0.14, ease])
    keys['L_FootPos'].append([f(fr - 2), 0.08, 0, 0.30 if lunge else 0.10, ease])
for c in keys:
    last = keys[c][-1]
    if c == 'Hips_pos': keys[c].append([f(HOME), 0, -0.012, 0, 'inout'])
    elif c.endswith('curl'): keys[c].append([f(HOME), 0.25, 'inout'])
    elif c.endswith('FootPos'): keys[c].append([f(HOME), 0, 0, 0, 'inout'])
    elif c == 'L_UpperArm': keys[c].append([f(HOME + 2), -4, 0, -54, 'inout'])
    elif c == 'R_UpperArm': keys[c].append([f(HOME + 2), -4, 0, 54, 'inout'])
    elif c in ('L_LowerArm', 'R_LowerArm'): keys[c].append([f(HOME + 3), -16, 0, 0, 'inout'])
    else: keys[c].append([f(HOME + (2 if c in ('Neck', 'Head', 'R_Hand') else 0)), 0, 0, 0, 'inout'])
r = dict(name='C02LightFlurry', length=f(END), loop=False, hold_end=False, interp='eased', side='right', base='stance_relaxed', keys=keys)
json.dump(r, open(sys.argv[1], 'w'), indent=1)
print('wrote', sys.argv[1], 'hit marks (s):', [f(x) for x in (26, 40, 54, 77)])
