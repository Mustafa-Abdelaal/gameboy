"""D03 T8: measure the worked example built by the real builder (Godot 4.8): finger curl per frame,
wrist bend, forearm roll split, and the gap between the two fists (C06 wants 0.10 m).
Usage: REPO=<repo> python3 -I t8_example.py <char> <built.res> <clip> [clip...]"""
import sys, os, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from handlib import *
from rsrc import load
cid,res=sys.argv[1],sys.argv[2]
GRIP=None
FULL=os.environ.get('FULL')=='1'
if sys.argv[3].startswith('--grip='):
    import json; GRIP=json.load(open(sys.argv[3][7:]))['weapons']; GRIP=list(GRIP.values())[0]['at']; del sys.argv[3]
h=Hands(cid); c=h.c; c.lib=load(res); rp=c.restpos
def axes(S):
    a=rp[S+'MiddleProximal']-rp[S+'Hand']; a/=np.linalg.norm(a)
    r=rp[S+'IndexProximal']-rp[S+'LittleProximal']; r-=np.dot(r,a)*a; r/=np.linalg.norm(r)
    m=np.array([0,0,-1.]) if S=='Left' else np.array([0,0,1.])
    n=np.cross(m,a); n-=np.dot(n,a)*a+np.dot(n,r)*r; n/=np.linalg.norm(n)
    G=c.rg[S+'Hand']; return {k:qrot(qinv(G),v) for k,v in (('a',a),('r',r),('n',n))}
AX={S:axes(S) for S in ('Left','Right')}
SC=1.0   # builder pos_scale: hips rest height / 1.1454 (set below)
SC=c.restpos['Hips'][1]/1.1454
for clip in sys.argv[3:]:
    fr=c.sample(clip); N,rot=h.sampler(clip)
    print('==',clip)
    worst={'dev':0,'flex':0,'gapmin':9,'gapmax':0}
    for f in range(0,N,1):
        P,G,L=fr[f]
        fist={}
        for S in ('Left','Right'):
            if GRIP: pv=np.array(GRIP[S.lower()+'_hand']['pos'])
            else:
                sc=rp['Hips'][1]/1.1454 if False else 1.0
                pv=(rp[S+'MiddleProximal']-rp[S+'Hand'])*0.85+np.array([0,-0.02*SC,0])
            fist[S]=P[S+'Hand']+qrot(G[S+'Hand'],qrot(qinv(c.rg[S+'Hand']),pv))
        gap=np.linalg.norm(fist['Left']-fist['Right'])
        row=[]
        for S in ('Right','Left'):
            A=AX[S]; Rl=qmul(qinv(c.restrot[S+'Hand']),rot(S+'Hand',f)); tw,_=twist_about(Rl,A['a'])
            a2=qrot(qmul(qinv(axis_angle(A['a'],np.radians(tw))),Rl),A['a'])
            fl=np.degrees(np.arctan2(np.dot(a2,A['n']),np.dot(a2,A['a']))); dv=np.degrees(np.arctan2(np.dot(a2,A['r']),np.dot(a2,A['a'])))
            cu=h.finger_curls(rot,f,S)['Middle']['curl']
            row.append(f"{S[0]} curl {cu:.2f} flex {fl:+5.0f} dev {dv:+5.0f} roll {tw:+5.0f}")
            worst['dev']=max(worst['dev'],abs(dv)); worst['flex']=max(worst['flex'],abs(fl))
        if 9<=f<=57: worst['gapmin']=min(worst['gapmin'],gap); worst['gapmax']=max(worst['gapmax'],gap)
        if f in (0,9,16,22,24,26,27,28,29,30,34,51,60,72) or (FULL and 9<=f<=57): print(f"  f{f:3d} fist gap {gap:.3f} | "+' | '.join(row))
    print('  frames 9-57: fist gap %.3f..%.3f m; largest |deviation| %.0f, |flexion| %.0f'%(worst['gapmin'],worst['gapmax'],worst['dev'],worst['flex']))
