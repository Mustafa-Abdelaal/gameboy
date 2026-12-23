"""D03 T5: build test recipes with the real builder (Godot 4.8 headless) and measure the output
with the same maths as T1. Usage: REPO=<repo> python3 -I t5_builder.py <char> <built.res>"""
import sys, os, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from handlib import *
from rsrc import load
cid,res=sys.argv[1],sys.argv[2]
h=Hands(cid); c=h.c; c.lib=load(res)
_,_,r=c.lib; print('clips',list(r[-1][2]['_data'].keys()))
rp=c.restpos; S='Right'
a=rp[S+'MiddleProximal']-rp[S+'Hand']; a/=np.linalg.norm(a)
rr=rp[S+'IndexProximal']-rp[S+'LittleProximal']; rr-=np.dot(rr,a)*a; rr/=np.linalg.norm(rr)
n=np.cross(np.array([0,0,1.]),a); n-=np.dot(n,a)*a+np.dot(n,rr)*rr; n/=np.linalg.norm(n)
G=c.rg[S+'Hand']; A={k:qrot(qinv(G),v) for k,v in (('a',a),('r',rr),('n',n))}
N,rot=h.sampler('D03Curl')
for f in (0,60,90,120):
    fc=h.finger_curls(rot,f,S)
    print(f'D03Curl frame {f}: curl I M R L T',[round(fc[k]["curl"],2) for k in FINGERS+["Thumb"]],'thumb off-axis',round(max(fc['Thumb']['off']),1),'middle seg',[round(x) for x in fc['Middle']['on']])
N,rot=h.sampler('D03Wrist')
for f in (40,90,130,170,215,240):
    Rl=qmul(qinv(c.restrot[S+'Hand']),rot(S+'Hand',f)); tw,_=twist_about(Rl,A['a'])
    a2=qrot(qmul(qinv(axis_angle(A['a'],np.radians(tw))),Rl),A['a'])
    flex=np.degrees(np.arctan2(np.dot(a2,A['n']),np.dot(a2,A['a']))); dev=np.degrees(np.arctan2(np.dot(a2,A['r']),np.dot(a2,A['a'])))
    Dlo=qmul(qinv(c.restrot[S+'LowerArm']),rot(S+'LowerArm',f))
    fa=rp[S+'Hand']-rp[S+'LowerArm']; fa/=np.linalg.norm(fa)
    twl,_=twist_about(Dlo,qrot(qinv(c.rg[S+'LowerArm']),fa))
    print(f'D03Wrist frame {f:3d}: flexion {flex:6.1f} deviation(+radial) {dev:6.1f} hand roll {tw:6.1f} forearm-bone roll {twl:6.1f}')
