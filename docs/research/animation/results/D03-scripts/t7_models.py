"""D03 T7: how close can a recipe get to Star Rail's real hand shapes?
A: one curl per hand (today's builder). B: one curl per finger. C: B plus a thumb that wraps
(turns about axes measured in T3b). Error = fingertip distance to Star Rail's own fingertip, as a
share of hand length (wrist to middle fingertip). Every 4th frame of every clip, both hands, 6 heroes.
Usage: REPO=<repo> python3 -I t7_models.py"""
import sys, os, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from handlib import *
HEROES=['saber','phainon','welt','archer','mydei','gilgamesh']
CV=np.round(np.arange(-0.2,1.21,0.05),2)
def norm(v): return v/np.linalg.norm(v)
res={'A':[],'B':[],'C':[],'A_th':[],'C_th':[]}
for cid in HEROES:
    h=Hands(cid); c=h.c; rp=c.restpos
    for S in ('Left','Right'):
        a=norm(rp[S+'MiddleProximal']-rp[S+'Hand']); r=rp[S+'IndexProximal']-rp[S+'LittleProximal']; r=norm(r-np.dot(r,a)*a)
        m=np.array([0,0,-1.]) if S=='Left' else np.array([0,0,1.])
        n=np.cross(m,a); n=norm(n-np.dot(n,a)*a-np.dot(n,r)*r)
        hl=np.linalg.norm(rp[S+'MiddleDistal']-rp[S+'Hand'])*1.2
        # thumb axes in skeleton rest space (from T3b, right hand; mirrored by the side's own a, r, n)
        ax_meta=norm(-0.7*a+0.1*r-0.7*n); ax_pd=norm(-0.5*a+0.85*n)
        def tip(local,f):
            G={S+'Hand':np.array([0,0,0,1.])}; P={S+'Hand':np.zeros(3)}
            out={}
            for fing in FINGERS+['Thumb']:
                segs=[S+fing+g for g in (TSEGS if fing=='Thumb' else SEGS)]
                pb=S+'Hand'
                for b in segs:
                    if b not in P:
                        P[b]=P[pb]+qrot(G[pb],c.off[b]); G[b]=qmul(G[pb],local(b,f))
                    pb=b
                out[fing]=P[pb]+qrot(G[pb],c.off[pb]*0.85)
            return out
        # precompute builder-curl fingertips for each curl value (per finger they are independent)
        def builder_local(cv,thumb_cv):
            def L(b,f):
                k=[k for k in CURL if b.endswith(k)][0]; isT='Thumb' in b
                v=thumb_cv if isT else cv
                return qmul(c.restrot[b],axis_angle(h.axis[b],np.radians(CURL[k]*(THUMB_FACTOR if isT else 1)*v)))
            return L
        BT={cv:tip(builder_local(cv,cv),0) for cv in CV}
        # wrapping thumb grid
        THG={}
        for tm in np.linspace(0,1,6):
            for tp in np.linspace(0,1,6):
                def L(b,f,tm=tm,tp=tp):
                    if 'Thumb' not in b: return c.restrot[b]
                    axg,ang=(ax_meta,45*tm) if b.endswith('Metacarpal') else (ax_pd,(30 if b.endswith('Proximal') else 60)*tp)
                    return qmul(c.restrot[b],axis_angle(qrot(qinv(c.rg[b]),axg),np.radians(ang)))
                THG[(tm,tp)]=tip(L,0)['Thumb']
        _,_,lib=c.lib; clips=sorted(lib[-1][2]['_data'].keys())
        for clip in clips:
            N,rot=h.sampler(clip)
            for f in range(0,N,4):
                T=tip(rot,f)
                fingers=FINGERS
                # A: one value for all five digits
                eA=min((np.mean([np.linalg.norm(T[k]-BT[cv][k]) for k in fingers+['Thumb']]),cv) for cv in CV)
                res['A'].append(eA[0]/hl); res['A_th'].append(np.linalg.norm(T['Thumb']-BT[eA[1]]['Thumb'])/hl)
                # B: per finger best, thumb by builder curl best
                eB=[min(np.linalg.norm(T[k]-BT[cv][k]) for cv in CV) for k in fingers+['Thumb']]
                res['B'].append(np.mean(eB)/hl)
                # C: per finger + wrapping thumb
                eT=min(np.linalg.norm(T['Thumb']-v) for v in THG.values())
                res['C'].append(np.mean(eB[:4]+[eT])/hl); res['C_th'].append(eT/hl)
    print(cid,'done',len(res['A']),file=sys.stderr)
for k,v in res.items():
    v=np.array(v); print(f"{k:5s} n={len(v)} fingertip error / hand length: median {np.median(v):.3f}  p90 {np.percentile(v,90):.3f}")
