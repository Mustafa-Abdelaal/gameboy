"""Every number C07 cites from the clips, in one run. Own code for C07 research (2026-12-23).
Run from anywhere:  GAMEBOY_REPO=<repo> python3 -I c07_tables.py <folder with the Mixamo glbs or ''>
Mixamo FBX files were converted to glb first with:  assimp export "<name>.fbx" <name>.glb -f glb2  (assimp 5.3.1).
Units: 'hm' = hip metres (the character scaled so its hips stand 1.0 above its ankles at frame 0).
Frames are 60 per second; 'f12' = frame 12."""
import os, sys, json, numpy as np
sys.path.insert(0, os.path.dirname(__file__))
import c07_lib as L, events as E
REPO = os.environ.setdefault('GAMEBOY_REPO', '.')
U1 = f'{REPO}/assets/animations/ual1/UAL1_Standard.glb'
U2 = f'{REPO}/assets/animations/ual2/UAL2_Standard.glb'
MIX = sys.argv[1] if len(sys.argv) > 1 else ''

# (label, source, side, windows: name -> (first frame, last frame))
BEATS = [
    ('Welt basic (cane, gravity orb)', 'hsr:welt:Ani_Skill01', 'Right', {'raise to aim': (2, 46), 'charge drift': (47, 59), 'release slam': (60, 64), 'hold': (65, 96)}),
    ('Welt heavy (cane sweep)', 'hsr:welt:Ani_MazeSkill01', 'Right', {'release sweep': (15, 20)}),
    ('Archer skill (bow, full draw at start)', 'hsr:archer:Ani_Skill02', 'Right', {'full-draw hold': (0, 53), 'string release': (53, 60), 'after release': (60, 70)}),
    ('Archer skill, bow hand', 'hsr:archer:Ani_Skill02', 'Left', {'bow kick': (73, 77), 'after kick': (77, 87)}),
    ('Gilgamesh basic (open-palm sweep)', 'hsr:gilgamesh:Ani_Skill01', 'Right', {'sweep': (18, 28), 'hold': (32, 68)}),
    ('Gilgamesh skill, both arms spread', 'hsr:gilgamesh:Ani_Skill02', 'Right', {'ready hold': (0, 79), 'spread': (98, 117), 'hold': (136, 179)}),
    ('UAL pistol shot', f'glb:{U1}:Pistol_Shoot', 'Right', {'kick': (0, 2), 'return': (3, 28)}),
    ('UAL spell shot (arm already out)', f'glb:{U1}:Spell_Simple_Shoot', 'Left', {'push': (0, 8), 'return': (8, 29)}),
    ('UAL spell enter (raise to aim)', f'glb:{U1}:Spell_Simple_Enter', 'Left', {'raise': (1, 26)}),
    ('UAL overhand throw', f'glb:{U2}:OverhandThrow', 'Right', {'wind-up': (0, 16), 'release whip': (16, 24), 'settle': (24, 40)}),
]
HOLDS = ['hsr:welt:Ani_Skill01_Ready_Loop', 'hsr:welt:Ani_Skill02_Ready_Loop', 'hsr:archer:Ani_Skill01_Ready_Loop',
         'hsr:gilgamesh:Ani_Skill02_Ready_Loop', 'hsr:welt:Ani_StandBy', f'glb:{U1}:Spell_Simple_Idle_Loop', f'glb:{U1}:Pistol_Idle_Loop']
MARKS = {'hsr:welt:Ani_Skill01': [1.067], 'hsr:welt:Ani_MazeSkill01': [0.35], 'hsr:archer:Ani_Skill02': [1.0, 1.283, 1.667],
         'hsr:gilgamesh:Ani_Skill01': [0.433], 'hsr:gilgamesh:Ani_Skill02': [1.367, 1.75, 3.033], 'hsr:welt:Ani_Skill02': [0.417, 0.967, 1.1]}

cache = {}
def get(src):
    if src not in cache:
        b, n, h = L.load(src); s = L.signals(b, n); p, _ = E.hand_dir(b, 'Left'); s['Left_hpitch'] = p
        p, _ = E.hand_dir(b, 'Right'); s['Right_hpitch'] = p
        cache[src] = (b, n, s)
    return cache[src]

short = lambda s: s.replace(U1, 'UAL1').replace(U2, 'UAL2')
print('# T1 beats: what the casting / shooting hand and the torso do in each window')
print('clip | side | beat | frames | hand moves fwd/up/side (hm) | top hand speed (hm/s) | arm length used start->end | aim yaw, elev at end (deg) | finger bend start->end (deg) | hand pitch start->end (deg) | shoulder-line turn (deg) | lean change (deg) | top body turn (deg/frame)')
for label, src, side, win in BEATS:
    b, n, s = get(src)
    for name, (a, e) in win.items():
        r = s[side + '_rel']; d = r[e] - r[a]
        fb = s.get(side + '_finger_curl', np.zeros(n))
        print(f"{label} | {side} | {name} | f{a}-{e} ({e-a+1}f) | {d[2]:+.2f}/{d[1]:+.2f}/{d[0]:+.2f} | {s[side+'_speed'][a:e+1].max():.1f} | "
              f"{s[side+'_ext'][a]:.2f}->{s[side+'_ext'][e]:.2f} | {s[side+'_aim_yaw'][e]:.0f}, {s[side+'_aim_elev'][e]:.0f} | {fb[a]:.0f}->{fb[e]:.0f} | "
              f"{s[side+'_hpitch'][a]:.0f}->{s[side+'_hpitch'][e]:.0f} | {s['shoulder_yaw'][e]-s['shoulder_yaw'][a]:+.0f} | {s['lean_fwd'][e]-s['lean_fwd'][a]:+.0f} | {s['max_turn'][a:e+1].max():.1f}")
print()
print('# T2 peak of each beat in more detail: largest backward kick and when the hand pitch peaks')
for label, src, side, a, e in [('Archer string release', 'hsr:archer:Ani_Skill02', 'Right', 53, 70), ('UAL pistol', f'glb:{U1}:Pistol_Shoot', 'Right', 0, 30),
                               ('UAL spell shot', f'glb:{U1}:Spell_Simple_Shoot', 'Left', 0, 30)]:
    b, n, s = get(src); r = s[side + '_rel'][a:e+1, 2] - s[side + '_rel'][a, 2]
    k = int(np.argmin(r)); hp = s[side + '_hpitch'][a:e+1]; kp = int(np.argmax(hp - hp[0]))
    back = r[k]; half = next((i for i in range(k, len(r)) if r[i] > back / 2), None)
    print(f"{label}: hand back {abs(back):.3f} hm, reached at f{a+k} ({k} frames); half of it recovered by f{a+half if half is not None else 'never in window'}; "
          f"hand pitch up {hp[kp]-hp[0]:+.0f} deg at f{a+kp}; shoulder-line turn in first 3 frames {s['shoulder_yaw'][a+3]-s['shoulder_yaw'][a]:+.1f}")
print()
print('# T3 the project marks (where hits land, found by tools/anim/detect_hits.gd from the motion) against the release beats')
for src, m in MARKS.items():
    print(src, ', '.join(f'{t:.3f} s = f{int(round(t*60))}' for t in m))
print()
print('# T4 held aim / charge poses and ready loops: how much they still move')
print('clip | frames | left hand range cm (x,y,z) | right hand range cm | body turn mean / max (deg/frame)')
for src in HOLDS + ['hsr:archer:Ani_Skill02@0-53', 'hsr:gilgamesh:Ani_Skill02@0-79', 'hsr:welt:Ani_Skill01@69-96', 'hsr:gilgamesh:Ani_Skill01@32-68']:
    rng = None
    if '@' in src: src, rng = src.split('@')
    b, n, s = get(src)
    a, e = (0, n - 1) if rng is None else map(int, rng.split('-'))
    sp = [np.ptp(s[x + '_rel'][a:e+1], 0) * 100 for x in ['Left', 'Right']]
    print(f"{short(src)} | f{a}-{e} ({e-a+1}) | {sp[0][0]:.1f}, {sp[0][1]:.1f}, {sp[0][2]:.1f} | {sp[1][0]:.1f}, {sp[1][1]:.1f}, {sp[1][2]:.1f} | {s['max_turn'][a:e+1].mean():.2f} / {s['max_turn'][a:e+1].max():.2f}")
print()
print('# T5 arm straightness at the aim or release pose (1.00 = straight)')
for label, src, side, f in [('Archer bow arm, full draw', 'hsr:archer:Ani_Skill02', 'Left', 30), ('Archer string arm, full draw', 'hsr:archer:Ani_Skill02', 'Right', 30),
                            ('Welt, aim before slam', 'hsr:welt:Ani_Skill01', 'Right', 50), ('Welt, after slam', 'hsr:welt:Ani_Skill01', 'Right', 70),
                            ('Gilgamesh, end of sweep', 'hsr:gilgamesh:Ani_Skill01', 'Right', 30), ('Gilgamesh, arms spread', 'hsr:gilgamesh:Ani_Skill02', 'Right', 120),
                            ('UAL pistol arm', f'glb:{U1}:Pistol_Shoot', 'Right', 30), ('UAL spell arm', f'glb:{U1}:Spell_Simple_Shoot', 'Left', 30)]:
    b, n, s = get(src)
    print(f"{label}: {s[side+'_ext'][f]:.2f}  aim yaw {s[side+'_aim_yaw'][f]:.0f}, elev {s[side+'_aim_elev'][f]:.0f}, hand over shoulder {s[side+'_hand_h'][f]:+.2f} hm; shoulder line {s['shoulder_yaw'][f]:.0f} deg, hips {s['hip_yaw'][f]:.0f} deg")
print()
print('# T7 the free hand during a one-arm release (range in cm and top speed in hm/s)')
for label, src, side, a, e in [('UAL pistol, left hand', f'glb:{U1}:Pistol_Shoot', 'Left', 0, 8), ('UAL spell shot, right hand', f'glb:{U1}:Spell_Simple_Shoot', 'Right', 0, 8),
                               ('Archer string release, bow hand', 'hsr:archer:Ani_Skill02', 'Left', 53, 60), ('Welt slam, left hand', 'hsr:welt:Ani_Skill01', 'Left', 60, 64),
                               ('Gilgamesh sweep, left hand', 'hsr:gilgamesh:Ani_Skill01', 'Left', 18, 28)]:
    b, n, s = get(src); r = np.ptp(s[side + '_rel'][a:e+1], 0) * 100
    print(f"{label}: {r[0]:.1f}, {r[1]:.1f}, {r[2]:.1f} cm; top speed {s[side+'_speed'][a:e+1].max():.2f}")
b, n, s = get(f'glb:{U1}:Pistol_Shoot')
gap = np.linalg.norm(b['LeftHand'][0] - b['RightHand'][0], axis=1)
print(f'UAL pistol: distance between the hands {gap.min():.3f} to {gap.max():.3f} hm (a two-hand grip)')
if MIX:
    print()
    print('# T6 Mixamo clips (converted with assimp): body-turn peaks only, fingers did not convert')
    for nm in ['Shooting_Arrow', 'Magic_Spell_Casting', 'Sword_And_Shield_Casting']:
        res, b, s, n = E.describe(f'glb:{MIX}/{nm}.glb:mixamo.com')
        print(nm, n, 'frames; holds', res['holds'])
