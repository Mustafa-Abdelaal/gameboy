"""D03 T4: how thin does the forearm skin get when the wrist rolls? Uses the real skin weights of a
Star Rail model. With plain skinning, a point weighted to bones turned by different angles round the
forearm moves toward the axis by |sum w_i e^(i angle_i)| (1 = keeps its thickness).
Schemes: hand_only = all roll in the hand bone (a recipe's R_Hand angle channel);
builder = half the roll in the forearm bone, all of it in the hand (tools/anim/arm_path.gd);
star_rail = ElbowPart1 takes 0.5 of the hand's roll (measured in T1), forearm bone none.
Usage: REPO=<repo> python3 -I t4_twist_skin.py <char>"""
import sys, os, re, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from glbmesh import load_glb, acc, node_mats
REPO=os.environ.get('REPO','.'); cid=sys.argv[1]; S='R'
base=f'{REPO}/assets/characters/{cid}/'
imp=open(base+f'{cid}.glb.import').read(); bmap={b:a for a,b in re.findall(r'"bone_map/(\w+)": &"([^"]+)"',imp)}
j,b=load_glb(base+f'{cid}.glb'); M=node_mats(j)
skin=j['skins'][0]; jn=[bmap.get(j['nodes'][k]['name'],j['nodes'][k]['name']) for k in skin['joints']]
jpos={jn[i]:M[k][:3,3] for i,k in enumerate(skin['joints'])}
IBM=acc(j,b,skin['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1)
SK=np.array([M[k]@IBM[i] for i,k in enumerate(skin['joints'])])
side='Right'; e=jpos[side+'LowerArm']; w_=jpos[side+'Hand']; ax=(w_-e)/np.linalg.norm(w_-e); L=np.linalg.norm(w_-e)
def group(name):
    if name in (side+'Hand',) or (name.startswith(side) and any(f in name for f in ('Index','Middle','Ring','Little','Thumb'))): return 'hand'
    if name==side+'LowerArm': return 'fore'
    if name=='ElbowPart1_'+S or name.startswith('WristAss'+S): return 'helper'
    return 'other'
rows=[]; OTHER={}
for ni,nd in enumerate(j['nodes']):
    if 'mesh' not in nd or 'skin' not in nd: continue
    for p in j['meshes'][nd['mesh']]['primitives']:
        at=p['attributes']
        if 'JOINTS_0' not in at: continue
        P0=acc(j,b,at['POSITION'])
        J=acc(j,b,at['JOINTS_0']).astype(int); W=acc(j,b,at['WEIGHTS_0'])
        if 'JOINTS_1' in at: J=np.hstack([J,acc(j,b,at['JOINTS_1']).astype(int)]); W=np.hstack([W,acc(j,b,at['WEIGHTS_1'])])
        P=np.zeros_like(P0); Ph=np.hstack([P0,np.ones((len(P0),1))])
        for k in range(J.shape[1]):
            Mk=SK[J[:,k]]   # (n,4,4)
            P+=W[:,k:k+1]*np.einsum('nij,nj->ni',Mk,Ph)[:,:3]
        for v in range(len(P)):
            g={'hand':0,'fore':0,'helper':0,'other':0}
            for k in range(J.shape[1]):
                if W[v,k]>0: g[group(jn[J[v,k]])]+=W[v,k]
            if g['hand']+g['fore']+g['helper']<0.05: continue
            t=np.dot(P[v]-e,ax)/L; rad=np.linalg.norm((P[v]-e)-np.dot(P[v]-e,ax)*ax)
            if -0.3<t<1.15 and rad<0.08:
                rows.append((t,g))
                if t>0.6 and g['hand']>0.2 and g['other']>0.2:
                    for k in range(J.shape[1]):
                        if W[v,k]>0 and group(jn[J[v,k]])=='other': OTHER[jn[J[v,k]]]=OTHER.get(jn[J[v,k]],0)+1
print('  other bones sharing wrist points with the hand:',sorted(OTHER.items(),key=lambda x:-x[1])[:6]); print(f"{cid}: {len(rows)} skin points on the {side.lower()} forearm and wrist (t = 0 at the elbow joint, 1 at the wrist joint)")
helper_used=any(r[1]['helper']>0.01 for r in rows)
print('  points with any weight on ElbowPart1/WristAss:',sum(1 for r in rows if r[1]['helper']>0.01))
def keep(g,ang):
    z=g['other']*1+g['fore']*np.exp(1j*ang['fore'])+g['helper']*np.exp(1j*ang['helper'])+g['hand']*np.exp(1j*ang['hand'])
    return abs(z)/max(sum(g.values()),1e-9)
for th in (45,90,135):
    T=np.radians(th)
    sch={'hand_only':{'fore':0,'helper':0,'hand':T},'builder':{'fore':T/2,'helper':T/2,'hand':T},'star_rail':{'fore':0,'helper':T/2,'hand':T}}
    out=[]
    for name,ang in sch.items():
        k=[keep(g,ang) for t,g in rows]; tt=np.array([t for t,g in rows]); k=np.array(k)
        wr=k[(tt>0.6)]; el=k[(tt<0.4)]
        out.append(f"{name}: wrist min {wr.min():.2f} (5th pct {np.percentile(wr,5):.2f}), elbow min {el.min():.2f}")
    print(f'  roll {th:3d} deg -> '+' | '.join(out))
