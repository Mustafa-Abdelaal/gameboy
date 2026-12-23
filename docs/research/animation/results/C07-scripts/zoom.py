"""Frame-by-frame view of one hand and the torso between two frames. Own code for C07."""
import os, sys, numpy as np
sys.path.insert(0, os.path.dirname(__file__))
import c07_lib as L, events as E
os.environ.setdefault('GAMEBOY_REPO', '.')
src, side, a, e = sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4])
b, n, h = L.load(src); s = L.signals(b, n); pitch, hy = E.hand_dir(b, side)
rel = s[side+'_rel']; o = rel[a]
print(f'# {src} {side} f{a}-{e}  (hand position relative to hips, change since f{a}, hip metres; fwd=+z)')
print(' fr   spd  dFwd   dUp  dSide  ext   yaw  elev hPitch fing wrist  lean shYaw hipYaw maxT chestT')
for i in range(a, min(e+1, n)):
    d = rel[i]-o
    print(f'{i:3d} {s[side+"_speed"][i]:5.2f} {d[2]:+.3f} {d[1]:+.3f} {d[0]:+.3f} {s[side+"_ext"][i]:.2f} {s[side+"_aim_yaw"][i]:5.0f} {s[side+"_aim_elev"][i]:5.0f} {pitch[i]:5.0f} {s.get(side+"_finger_curl",np.zeros(n))[i]:4.0f} {s.get(side+"_wrist",np.zeros(n))[i]:4.0f}  {s["lean_fwd"][i]:4.0f} {s["shoulder_yaw"][i]:5.0f} {s["hip_yaw"][i]:5.0f} {s["max_turn"][i]:5.1f} {s["chest_turn"][i]:5.1f}')
