"""D03 T3c: builder thumb against builder curl: thumb tip position (hand lengths) and its gap to the
nearest finger, curl 0 to 1, Saber and Mydei rigs. Usage: REPO=<repo> python3 -I t3c_thumbcurl.py"""
import sys, os, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from handlib import *
from t2_grip import joints
from t3_thumb import seglines, dseg
S='Right'
for cid in ('saber','mydei'):
    h=Hands(cid); c=h.c; rp=c.restpos
    a=rp[S+'MiddleProximal']-rp[S+'Hand']; a/=np.linalg.norm(a)
    r=rp[S+'IndexProximal']-rp[S+'LittleProximal']; r-=np.dot(r,a)*a; r/=np.linalg.norm(r)
    n=np.cross(np.array([0,0,1.]),a); n-=np.dot(n,a)*a+np.dot(n,r)*r; n/=np.linalg.norm(n)
    hl=np.linalg.norm(rp[S+'MiddleDistal']-rp[S+'Hand'])
    for cv in (0.0,0.25,0.5,0.7,0.9,1.0):
        loc=lambda b,cv=cv:qmul(c.restrot[b],axis_angle(h.axis[b],np.radians(CURL[[k for k in CURL if b.endswith(k)][0]]*(THUMB_FACTOR if 'Thumb' in b else 1)*cv)))
        P,G=joints(h,rp[S+'Hand'],c.rg[S+'Hand'],loc)
        tip=P[S+'ThumbDistal']+qrot(G[S+'ThumbDistal'],c.off[S+'ThumbDistal']*0.85)
        rel=tip-rp[S+'Hand']; co=[np.dot(rel,v)/hl for v in (a,r,n)]
        dmin=min(dseg(tip,x,y) for _,x,y in seglines(P,h))
        print(f"{cid:6s} curl {cv:.2f}: thumb tip along {co[0]:+.2f} index-side {co[1]:+.2f} palm-side {co[2]:+.2f} | gap to nearest finger centre line {dmin:.3f} m")
