"""D03 T1: how Star Rail's own clips pose fingers, thumbs, wrists and forearms.
Usage: REPO=<repo> python3 -I t1_fingers.py out.json <char> ..."""
import sys, os, json, re, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from handlib import *
REPO=os.environ.get('REPO','.')
out={}
for cid in sys.argv[2:]:
    h=Hands(cid); c=h.c
    _,_,res=c.lib; clips=sorted(res[-1][2]['_data'].keys())
    t=open(f'{REPO}/content/clip_marks/{cid}.tres').read() if os.path.exists(f'{REPO}/content/clip_marks/{cid}.tres') else ''
    marks={m.group(1):[float(x) for x in m.group(2).split(',') if x.strip()] for m in re.finditer(r'"imported/(\w+)": PackedFloat32Array\(([^)]*)\)',t)}
    rp=c.restpos
    # rest anatomical axes per side, in the Hand bone's rest-local frame
    ax={}
    for S in ('Left','Right'):
        a=rp[S+'MiddleProximal']-rp[S+'Hand']; a/=np.linalg.norm(a)
        r=rp[S+'IndexProximal']-rp[S+'LittleProximal']; r-=np.dot(r,a)*a; r/=np.linalg.norm(r)
        m=np.array([0,0,-1.]) if S=='Left' else np.array([0,0,1.])
        n=np.cross(m,a); n-=np.dot(n,a)*a; n-=np.dot(n,r)*r; n/=np.linalg.norm(n)   # palm side = where builder curl sends fingers
        G=c.rg[S+'Hand']
        ax[S]={k:qrot(qinv(G),v) for k,v in (('a',a),('r',r),('n',n))}
        # forearm axis in LowerArm local
        fa=rp[S+'Hand']-rp[S+'LowerArm']; fa/=np.linalg.norm(fa)
        ax[S]['fa_low']=qrot(qinv(c.rg[S+'LowerArm']),fa)
        ax[S]['fa_up']=qrot(qinv(c.rg[S+'UpperArm']),fa)
    rec={}
    for clip in clips:
        n,rot=h.sampler(clip)
        frames=[]
        for f in range(n):
            row={}
            for S in ('Left','Right'):
                fc=h.finger_curls(rot,f,S)
                # wrist: hand relative to forearm, delta from rest
                Rl=qmul(qinv(c.restrot[S+'Hand']),rot(S+'Hand',f))   # local delta in hand rest frame
                A=ax[S]
                tw_hand,_=twist_about(Rl,A['a'])
                a2=qrot(qmul(qinv(axis_angle(A['a'],np.radians(tw_hand))),Rl),A['a'])   # wrist swing after the roll is taken out
                flex=np.degrees(np.arctan2(np.dot(a2,A['n']),np.dot(a2,A['a'])))
                dev=np.degrees(np.arctan2(np.dot(a2,A['r']),np.dot(a2,A['a'])))
                # elbow (LowerArm) roll about forearm axis, relative to rest
                Dlo=qmul(qinv(c.restrot[S+'LowerArm']),rot(S+'LowerArm',f))
                tw_low,_=twist_about(Dlo,A['fa_low'])
                ep=S[0]; e='ElbowPart1_'+ep
                tw_ep=None
                if e in c.parent:
                    De=qmul(qinv(c.restrot[e]),rot(e,f)); tw_ep,_=twist_about(De,qrot(qinv(c.rg[e]),qrot(c.rg[S+'LowerArm'],A['fa_low'])))
                # spread: angle between index and little proximal directions, minus rest
                cache={}
                def gdir(b,child):
                    return qrot(h.globrot(rot,b,f,cache),qrot(qinv(c.rg[b]),rp[child]-rp[b]))
                di=gdir(S+'IndexProximal',S+'IndexIntermediate'); dl=gdir(S+'LittleProximal',S+'LittleIntermediate')
                spread=np.degrees(np.arccos(np.clip(np.dot(di,dl)/np.linalg.norm(di)/np.linalg.norm(dl),-1,1)))
                row[S]={'curl':{k:round(v['curl'],3) for k,v in fc.items()},
                        'seg':{k:[round(x,1) for x in v['on']] for k,v in fc.items()},
                        'offaxis':{k:round(max(v['off']),1) for k,v in fc.items()},
                        'flex':round(flex,1),'dev':round(dev,1),'tw_hand':round(tw_hand,1),'tw_low':round(tw_low,1),
                        'tw_ep':None if tw_ep is None else round(tw_ep,1),'spread':round(spread,1)}
            frames.append(row)
        rec[clip]={'n':n,'marks':[int(round(m*60)) for m in marks.get(clip,[])],'frames':frames}
        print(cid,clip,n,file=sys.stderr)
    # rest spread
    def rs(S):
        di=rp[S+'IndexIntermediate']-rp[S+'IndexProximal']; dl=rp[S+'LittleIntermediate']-rp[S+'LittleProximal']
        return float(np.degrees(np.arccos(np.dot(di,dl)/np.linalg.norm(di)/np.linalg.norm(dl))))
    out[cid]={'rest_spread':{S:round(rs(S),1) for S in ('Left','Right')},'clips':rec}
json.dump(out,open(sys.argv[1],'w'))
