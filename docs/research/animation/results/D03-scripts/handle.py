"""D03 helper: the radius of a weapon handle along its length, from the weapon mesh. Usage: python3 -I handle.py <weapon.glb> <y from> <y to>"""
import sys,numpy as np
sys.path.insert(0,'.')
from glbmesh import all_positions
P=all_positions(sys.argv[1]); lo,hi=float(sys.argv[2]),float(sys.argv[3])
for y0 in np.arange(lo,hi,0.02):
    m=(P[:,1]>=y0)&(P[:,1]<y0+0.02)
    if m.sum()<4: print(round(y0,2),'-'); continue
    q=P[m][:,[0,2]]; c=np.median(q,0); r=np.linalg.norm(q-c,axis=1)
    print(f"y {y0:+.2f}: n {m.sum():3d} centre x,z {np.round(c,3)} radius median {np.median(r):.4f} max {r.max():.4f} x-halfwidth {np.ptp(q[:,0])/2:.4f} z-halfwidth {np.ptp(q[:,1])/2:.4f}")
