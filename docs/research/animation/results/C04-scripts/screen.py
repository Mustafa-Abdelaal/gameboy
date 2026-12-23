"""C04 M4: what the dash looks like from the default battle camera (no camera move): where the attacker stops
on screen against the target, and how many pixels the body jumps per frame. 1920x1080, Godot's vertical field of view."""
import re, math, numpy as np
cfg = open('content/presentation/battle_presentation.tres').read()
def v(n): return np.array([float(x) for x in re.search(rf'^{n} = Vector3\((.*)\)', cfg, re.M).group(1).split(',')])
cam, look = v('camera_position'), v('camera_look_at'); fov = float(re.search(r'^camera_fov = (.*)', cfg, re.M).group(1))
pc, ec, ps, es = v('party_center'), v('enemy_center'), v('party_slot_spacing'), v('enemy_slot_spacing')
W, H = 1920, 1080
f = (H/2)/math.tan(math.radians(fov)/2)
fw = (look-cam); fw /= np.linalg.norm(fw); rt = np.cross(fw, [0,1,0]); rt /= np.linalg.norm(rt); up = np.cross(rt, fw)
def proj(p):
    d = p-cam; z = d@fw; return np.array([W/2 + f*(d@rt)/z, H/2 - f*(d@up)/z]), z
def slots(c, s, n): return [c + s*(k-(n-1)/2) for k in range(n)]
heroes, enemies = slots(pc, ps, 4), slots(ec, es, 3)
chest = np.array([0, 1.1, 0])
print('hero slot -> enemy slot: world gap after a 0.6 dash | screen gap between chests (px) | metres per px at the target | dash px per frame over 12 frames (mean, peak with ease-out)')
for i, h in enumerate(heroes):
    for j, e in enumerate(enemies):
        stop = h + (e-h)*0.6
        a, za = proj(stop+chest); b, zb = proj(e+chest)
        mpp = zb/f
        s0, _ = proj(h+chest)
        travel_px = np.linalg.norm(a-s0)
        # quad ease-out: peak speed = 2x mean at the start
        print(f'  H{i} -> E{j}: {np.linalg.norm((e-stop)[[0,2]]):4.2f} m | {np.linalg.norm(a-b):5.0f} px ({np.linalg.norm(a-b)*mpp:4.2f} m across the screen) | {mpp*1000:4.1f} mm | {travel_px/12:5.0f} mean, {2*travel_px/12:5.0f} peak')
dirv = (ec-pc); dirv[1] = 0; dirv /= np.linalg.norm(dirv); fwf = fw.copy(); fwf[1] = 0; fwf /= np.linalg.norm(fwf)
print(f'angle between the dash direction and the camera direction on the floor: {math.degrees(math.acos(dirv@fwf)):.0f} deg')
