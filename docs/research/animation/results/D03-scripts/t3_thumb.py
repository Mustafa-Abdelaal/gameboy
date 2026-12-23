"""D03 T3: where the thumb goes. Star Rail fist and grip frames against the builder's curl 1.0,
in the hand's own frame (a = toward the fingers, r = toward the index side, n = palm side).
Usage: REPO=<repo> python3 -I t3_thumb.py"""
import sys, os, numpy as np, json
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from handlib import *
from t2_grip import joints, seg_points, FR
S='Right'
def seglines(P,h):
    L=[]
    for f in FINGERS:
        b=[S+f+g for g in SEGS]; L+= [(f,P[b[0]],P[b[1]]),(f,P[b[1]],P[b[2]])]
    return L
def dseg(p,a,b):
    t=np.clip(np.dot(p-a,b-a)/np.dot(b-a,b-a),0,1); return np.linalg.norm(p-(a+t*(b-a)))
def main():
  CASES=[('mydei','Ani_Skill02',42,'punch at the hit'),('mydei','Ani_Skill03_Full',380,'held fist'),('saber','Ani_Skill01_Ready_Loop',0,'sword grip'),('phainon','Ani_StandBy',0,'greatsword grip'),('archer','Ani_StandBy',0,'short sword grip')]
  for cid,clip,f,what in CASES:
      h=Hands(cid); c=h.c
      fr=c.sample(clip); P0,G0,L0=fr[min(f,len(fr)-1)]
      Ph,Gh=P0[S+'Hand'],G0[S+'Hand']
      # hand frame from rest axes carried by the hand
      rp=c.restpos; a=rp[S+'MiddleProximal']-rp[S+'Hand']; a/=np.linalg.norm(a)
      r=rp[S+'IndexProximal']-rp[S+'LittleProximal']; r-=np.dot(r,a)*a; r/=np.linalg.norm(r)
      n=np.cross(np.array([0,0,1.]),a); n-=np.dot(n,a)*a+np.dot(n,r)*r; n/=np.linalg.norm(n)
      A=[qrot(qmul(Gh,qinv(c.rg[S+'Hand'])),v) for v in (a,r,n)]
      hl=np.linalg.norm(rp[S+'MiddleDistal']-rp[S+'Hand'])
      for tag,loc in (('Star Rail',lambda b:L0[b]),('builder 1.0',lambda b:qmul(c.restrot[b],axis_angle(h.axis[b],np.radians(CURL[[k for k in CURL if b.endswith(k)][0]]*(THUMB_FACTOR if 'Thumb' in b else 1)))))):
          P,G=joints(h,Ph,Gh,loc); sp=seg_points(h,P,G)
          tip=sp['Thumb'][2]*2-sp['Thumb'][1]  # approx tip beyond distal midpoint
          tip=P[S+'ThumbDistal']+qrot(G[S+'ThumbDistal'],c.off[S+'ThumbDistal']*0.85)
          rel=tip-Ph; coords=[np.dot(rel,v)/hl for v in A]
          dmin=min(dseg(tip,x,y) for _,x,y in seglines(P,h)); fing=min(seglines(P,h),key=lambda s:dseg(tip,s[1],s[2]))[0]
          # thumb pad over the fingers? distance from thumb tip to middle intermediate joint
          print(f"{cid:8s} {what:18s} {tag:12s} thumb tip in hand lengths: along {coords[0]:+.2f} index-side {coords[1]:+.2f} palm-side {coords[2]:+.2f} | nearest finger {fing}, centre gap {dmin:.3f} m ({'inside' if dmin<2*FR else 'clear'})")

if __name__=='__main__': main()