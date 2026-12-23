"""Shared maths for D03: per-finger curl in the recipe builder's own terms, wrist and forearm
angles, on Star Rail clips. Reads the repo through fk.py (REPO env var)."""
import sys, os, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from fk import Char, qmul, qinv, qrot, qnorm, slerp

# tools/anim/pose_lib.gd constants (read 2026-12-23)
CURL = {'Proximal':80.0,'Intermediate':95.0,'Distal':55.0,'Metacarpal':15.0}
THUMB_FACTOR = 0.6
CANON_DROP = 37.4; ARM_TOL = 6.0
FINGERS = ['Index','Middle','Ring','Little']
SEGS = ['Proximal','Intermediate','Distal']
TSEGS = ['Metacarpal','Proximal','Distal']

def q_from_to(a,b):
    a=a/np.linalg.norm(a); b=b/np.linalg.norm(b); v=np.cross(a,b); w=1+np.dot(a,b)
    return qnorm(np.array([v[0],v[1],v[2],w]))
def axis_angle(ax,ang):
    ax=ax/np.linalg.norm(ax); s=np.sin(ang/2); return np.array([ax[0]*s,ax[1]*s,ax[2]*s,np.cos(ang/2)])
def twist_about(q,ax):
    """signed twist angle (deg) of rotation q about unit axis ax, and swing angle (deg)"""
    if q[3]<0: q=-q
    v=q[:3]; t=2*np.arctan2(np.dot(v,ax),q[3])
    t=(t+np.pi)%(2*np.pi)-np.pi
    tw=axis_angle(ax,t); sw=qmul(q,qinv(tw))
    return np.degrees(t), np.degrees(2*np.arccos(min(1,abs(sw[3]))))

class Hands:
    def __init__(s, cid):
        s.c=c=Char(cid); s.cid=cid
        # arm correction like pose_lib._compute_eff
        s.corr={}
        for S in ('Left','Right'):
            up,lo=c.restpos[S+'UpperArm'],c.restpos[S+'LowerArm']
            d=(lo-up)/np.linalg.norm(lo-up); dr=np.radians(CANON_DROP)
            tgt=np.array([np.cos(dr),-np.sin(dr),0]) if S=='Left' else np.array([-np.cos(dr),-np.sin(dr),0])
            ang=np.degrees(np.arccos(np.clip(np.dot(d,tgt),-1,1)))
            s.corr[S]=q_from_to(d,tgt) if ang>ARM_TOL else np.array([0,0,0,1.])
        s.axis={}   # finger bone -> builder curl axis in the bone's local frame
        for S in ('Left','Right'):
            m=np.array([0,0,-1.]) if S=='Left' else np.array([0,0,1.])
            for b in s.finger_bones(S):
                eff=qmul(s.corr[S],c.rg[b])
                s.axis[b]=qrot(qinv(eff),m)
    def finger_bones(s,S):
        out=[S+f+g for f in FINGERS for g in SEGS]+[S+'Thumb'+g for g in TSEGS]
        return [b for b in out if b in s.c.parent]
    def chain(s,b):
        out=[]
        while b: out.append(b); b=s.c.parent.get(b)
        return out[::-1]
    def sampler(s, clip, fps=60):
        L,tr=s.c.clip(clip); n=int(round(L*fps))+1
        def rot(b,t):
            key=(b,'rotation_3d')
            if key not in tr: return s.c.restrot.get(b,np.array([0,0,0,1.]))
            a=tr[key]; ts=a[:,0]; i=np.searchsorted(ts,t)
            if i<=0: return qnorm(a[0,2:])
            if i>=len(ts): return qnorm(a[-1,2:])
            u=(t-ts[i-1])/max(ts[i]-ts[i-1],1e-9); return qnorm(slerp(qnorm(a[i-1,2:]),qnorm(a[i,2:]),u))
        return n, (lambda b,f: rot(b,min(f/fps,L)))
    def globrot(s, rot, b, f, cache):
        if (b,f) in cache: return cache[(b,f)]
        pb=s.c.parent.get(b); q=rot(b,f)
        if pb: q=qmul(s.globrot(rot,pb,f,cache),q)
        cache[(b,f)]=q; return q
    def finger_curls(s, rot, f, S):
        """per finger: builder-equivalent curl (sum of on-axis bends / builder max), per-segment
        on-axis bends (deg), off-axis remainder (deg)"""
        res={}
        for fing in FINGERS+['Thumb']:
            segs=TSEGS if fing=='Thumb' else SEGS
            on=[];off=[];mx=0
            for g in segs:
                b=S+fing+g
                if b not in s.c.parent: continue
                D=qmul(qinv(s.c.restrot[b]),rot(b,f))
                t,sw=twist_about(D,s.axis[b]); on.append(t); off.append(sw)
                mx+=CURL[g]*(THUMB_FACTOR if fing=='Thumb' else 1)
            res[fing]={'curl':sum(on)/mx if mx else 0,'on':on,'off':off}
        return res
