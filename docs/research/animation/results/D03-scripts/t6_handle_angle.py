"""D03 T6: angle between the hand's long axis (wrist to middle knuckle) and the weapon's blade, as the
skins attach it, and which side of the fist the blade leaves. Real power grips: about 65 degrees
(Young et al. 2013). Usage: REPO=<repo> python3 -I t6_handle_angle.py"""
import sys, os, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from handlib import *
from t2_grip import eul, qm
W={'saber':((-0.053,0.015,0.051),(0,-20,110),-1),'phainon':((-0.0006,0.0235,0.09),(2.3625,2.4652,92.4387),1),'welt':((0.102,0.04,0.013),(0,40,-90),-1)}
S='Right'
for cid,(off,rot,tipsign) in W.items():
    h=Hands(cid); c=h.c; rp=c.restpos
    G=qm(c.rg[S+'Hand'])   # rest global; weapon attached in the hand bone's frame
    blade=G@eul(rot)@np.array([0,tipsign,0.])
    a=rp[S+'MiddleProximal']-rp[S+'Hand']; a/=np.linalg.norm(a)
    r=rp[S+'IndexProximal']-rp[S+'LittleProximal']; r-=np.dot(r,a)*a; r/=np.linalg.norm(r)
    n=np.cross(np.array([0,0,1.]),a); n-=np.dot(n,a)*a+np.dot(n,r)*r; n/=np.linalg.norm(n)
    ang=np.degrees(np.arccos(np.dot(blade,a)))
    print(f"{cid:8s} blade vs hand axis {ang:5.1f} deg; blade components: toward fingers {np.dot(blade,a):+.2f}, thumb/index side {np.dot(blade,r):+.2f}, palm side {np.dot(blade,n):+.2f}")
