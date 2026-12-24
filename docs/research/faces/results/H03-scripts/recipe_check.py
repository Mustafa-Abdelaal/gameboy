"""Check the eye recipe's arithmetic on the real model, without the game engine.
  python recipe_check.py <alice.glb> [<alice_with_star.glb>]
Rebuilds what eye_gaze.gd does (local bone turn, iris scale, star shape) and measures where the iris really goes."""
import sys; from glb import *
A=Glb(sys.argv[1]); PIV={s:A.name.index(f'+EyeBone {s} A01') for s in 'LR'}; IR={s:A.name.index(f'+EyeBone {s} A02') for s in 'LR'}; HEAD=A.name.index('Bip001 Head')
pu=A.mesh(A.name.index('Pupil'))[0]
def limits(k): inn=min(12.,6+18*(1-k)); return inn,(12. if k<=1 else 10.)
def clampeye(s,yaw,k):
    inn,out=limits(k); return max(-inn,min(out,yaw)) if s=='L' else max(-out,min(inn,yaw))
def pose(yaw,pitch,k,head=0):
    loc=[m.copy() for m in A.loc]
    if head: # head bone turned like HeadLook: a turn about the up axis in model space
        p=A.g[A.parent[HEAD]][:3,:3]; p=p/np.linalg.norm(p,axis=0); loc[HEAD][:3,:3]=p.T@rot(head,0)@p@A.loc[HEAD][:3,:3]
    for s in 'LR':
        up=A.g[A.parent[PIV[s]]][:3,:3]; up=up/np.linalg.norm(up,axis=0)          # sk.get_bone_global_rest(parent).basis, orthonormal
        loc[PIV[s]][:3,:3]=up.T@rot(clampeye(s,yaw,k),pitch)@up@A.loc[PIV[s]][:3,:3]  # the line in eye_gaze.gd
        loc[IR[s]][:3,:3]=A.loc[IR[s]][:3,:3]*k
    g={}
    def f(i):
        if i not in g: g[i]=(f(A.parent[i]) if i in A.parent else np.eye(4))@loc[i]
        return g[i]
    for i in range(len(loc)): f(i)
    return g
def centre(g,side):
    P=A.skin(pu,g=g)*1000; q=A.skin(pu)[:,0]; q=P[q>0] if side=='L' else P[q<=0]; return (q.min(0)+q.max(0))/2,q.max(0)-q.min(0)
r={s:centre(A.g,s) for s in 'LR'}
for y,p,k in ((0,0,1),(5,0,1),(12,0,1),(-12,0,1),(0,-5,1),(0,5,1),(5,-5,1),(0,0,.75),(20,0,.75),(0,0,1.1)):
    g=pose(y,p,k); print(f'gaze {y:+} {p:+} iris x{k}:',*(f"{s} eye moved x {centre(g,s)[0][0]-r[s][0][0]:+.1f} y {centre(g,s)[0][1]-r[s][0][1]:+.1f} mm, size {centre(g,s)[1][0]:.1f}x{centre(g,s)[1][1]:.1f};" for s in 'LR'))
g0,g1=pose(0,0,1,20),pose(-5,0,1,20) # head 20 left, eyes 5 back: iris must move sideways in the HEAD's own frame
H=rot(20,0); d=H.T@(centre(g1,'R')[0]-centre(g0,'R')[0]); print('head turned 20, eyes 5 back: iris moves',np.round(d,1),'mm in the head frame (x sideways)')
if len(sys.argv)>2:
    B=Glb(sys.argv[2]); st=B.mesh(B.name.index('EyeStar'))[0]; P=st['pos']; D=st['morph']['Star_Small']; L=P[:,0]>0
    for w in (0,.4,-.25,1): q=(P+w*D)[L]*1000; print('star weight',w,'size mm',np.round(q.max(0)-q.min(0),1))
    a,b=A.mesh(A.name.index('Face_Eye'))[0],B.mesh(B.name.index('Face_Eye'))[0]; print('other meshes unchanged:',np.array_equal(a['pos'],b['pos']) and all(np.array_equal(a['morph'][n],b['morph'][n]) for n in a['morph']))
