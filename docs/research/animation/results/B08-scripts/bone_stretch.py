"""Godot bones: local = translate * rotate * scale(Vector3); children inherit the parent's scale.
Q: if we lengthen the forearm by 20 % along its bone axis (Y), what happens to the hand?"""
import numpy as np, math
def rot_z(d):
    a=math.radians(d); c,s=math.cos(a),math.sin(a); return np.array([[c,-s,0],[s,c,0],[0,0,1]])
def shear_and_scale(B):
    U,S,Vt=np.linalg.svd(B)
    cols=B/np.linalg.norm(B,axis=0)
    ang=[math.degrees(math.acos(abs(np.clip(cols[:,i]@cols[:,j],-1,1)))) for i,j in ((0,1),(0,2),(1,2))]
    return S, min(ang)
S_fore=np.diag([1,1.2,1])
for bend in (0,20,45,70):
    R=rot_z(bend)
    for name,C in (('no counter-scale',np.eye(3)),('hand scale (1,1/1.2,1)',np.diag([1,1/1.2,1]))):
        sv,minang=shear_and_scale(S_fore@R@C)
        print(f"wrist bent {bend:2d} deg, {name:23s}: hand stretched by {sv.max():.3f}/{sv.min():.3f}, smallest angle between hand axes {minang:.1f} deg (90 = no shear)")
