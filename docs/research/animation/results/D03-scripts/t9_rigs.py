"""D03 T9: does the builder's finger-curl axis (model forward, tools/anim/pose_lib.gd) suit each
rig's resting hand? It suits a hand whose knuckle line (little to index) points forward.
Prints the angle between the knuckle line and model forward, after the builder's arm correction.
Usage: REPO=<repo> python3 -I t9_rigs.py"""
import os, re, json, struct, glob, numpy as np, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from glbmesh import load_glb, node_mats
REPO=os.environ.get('REPO','.')
def q_from_to(a,b):
    a=a/np.linalg.norm(a); b=b/np.linalg.norm(b); v=np.cross(a,b); w=1+np.dot(a,b); q=np.array([*v,w]); return q/np.linalg.norm(q)
def qrot(q,v):
    x,y,z,w=q; u=np.array([x,y,z]); return v+2*np.cross(u,np.cross(u,v)+w*v)
for d in sorted(glob.glob(f'{REPO}/assets/characters/*/')):
    cid=os.path.basename(d.rstrip('/')); gl=glob.glob(d+'*.glb')
    if not gl: continue
    g=[x for x in gl if os.path.basename(x)==cid+'.glb'] or gl
    imp=g[0]+'.import'
    if not os.path.exists(imp): continue
    bmap={b:a for a,b in re.findall(r'"bone_map/(\w+)": &"([^"]+)"',open(imp).read())}
    try: j,b=load_glb(g[0])
    except Exception as e: print(cid,'cannot read',e); continue
    if not j.get('skins'): continue
    M=node_mats(j); pos={}
    for k in j['skins'][0]['joints']:
        nm=j['nodes'][k].get('name'); pos[bmap.get(nm,nm)]=M[k][:3,3]
    need=['RightUpperArm','RightLowerArm','RightIndexProximal','RightLittleProximal','RightHand']
    used='import bone map'
    if not all(n in pos for n in need):
        for bm in sorted(glob.glob(f'{REPO}/tools/anim/bonemaps/*.json')):
            mp=json.load(open(bm))['map']; inv={v:k for k,v in mp.items()}
            p2={inv[k]:v for k,v in pos.items() if k in inv}
            if all(n in p2 for n in need): pos=p2; used=os.path.basename(bm); break
    if not all(n in pos for n in need): print(f'{cid:14s} no finger bones under humanoid names'); continue
    d0=pos['RightLowerArm']-pos['RightUpperArm']; d0/=np.linalg.norm(d0)
    dr=np.radians(37.4); tgt=np.array([-np.cos(dr),-np.sin(dr),0])
    ang=np.degrees(np.arccos(np.clip(np.dot(d0,tgt),-1,1)))
    corr=q_from_to(d0,tgt) if ang>6 else np.array([0,0,0,1.])
    k=qrot(corr,pos['RightIndexProximal']-pos['RightLittleProximal']); k/=np.linalg.norm(k)
    a=qrot(corr,pos['RightIndexProximal']-pos['RightHand'])
    off=np.degrees(np.arccos(np.clip(np.dot(k,[0,0,1.]),-1,1)))
    print(f'{cid:14s} arm drop {np.degrees(np.arcsin(-d0[1])):5.1f}  knuckle line vs forward {off:5.1f} deg  ({used})')
