"""D03 T3b: the turn Star Rail gives each thumb bone in fists and grips, as an axis in the hand's
frame (a toward the fingers, r toward the index side, n palm side) and an angle."""
import sys, os, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from handlib import *
S='Right'
CASES=[('mydei','Ani_Skill02',42),('mydei','Ani_Skill03_Full',380),('saber','Ani_Skill01_Ready_Loop',0),('phainon','Ani_StandBy',0),('archer','Ani_StandBy',0),('saber','Ani_StandBy',0),('mydei','Ani_StandBy',0)]
for cid,clip,f in CASES:
    h=Hands(cid); c=h.c; n_,rot=h.sampler(clip)
    rp=c.restpos; a=rp[S+'MiddleProximal']-rp[S+'Hand']; a/=np.linalg.norm(a)
    r=rp[S+'IndexProximal']-rp[S+'LittleProximal']; r-=np.dot(r,a)*a; r/=np.linalg.norm(r)
    n=np.cross(np.array([0,0,1.]),a); n-=np.dot(n,a)*a+np.dot(n,r)*r; n/=np.linalg.norm(n)
    out=[]
    for g in TSEGS:
        b=S+'Thumb'+g; D=qmul(qinv(c.restrot[b]),rot(b,f))
        if D[3]<0: D=-D
        ang=np.degrees(2*np.arccos(min(1,D[3]))); ax=D[:3]/max(np.linalg.norm(D[:3]),1e-9)
        axg=qrot(c.rg[b],ax)   # into skeleton rest space
        out.append(f"{g[:4]} {ang:5.1f} deg about a{np.dot(axg,a):+.2f} r{np.dot(axg,r):+.2f} n{np.dot(axg,n):+.2f}")
    bz=np.array([0,0,1.]); print(f"{cid:8s} {clip:24s} f{f:<4d} "+' | '.join(out))
print('builder thumb axis (model z) in the same frame: a%+.2f r%+.2f n%+.2f'%(np.dot(bz,a),np.dot(bz,r),np.dot(bz,n)))
