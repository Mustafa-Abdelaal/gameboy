"""B03: how much skin the elbow loses at 90 and 140 degrees with plain linear-blend skinning
(no corrective shapes), on our glb models. Own code; reads the glb directly."""
import sys, json, struct, numpy as np
CT={5120:np.int8,5121:np.uint8,5122:np.int16,5123:np.uint16,5125:np.uint32,5126:np.float32}
NC={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
def load(p):
    d=open(p,'rb').read(); L=struct.unpack('<I',d[12:16])[0]
    j=json.loads(d[20:20+L].decode('utf-8','replace')); off=20+L
    bl=struct.unpack('<I',d[off:off+4])[0]; bin_=d[off+8:off+8+bl]
    def acc(i):
        a=j['accessors'][i]; bv=j['bufferViews'][a['bufferView']]
        dt=np.dtype(CT[a['componentType']]); n=NC[a['type']]
        start=bv.get('byteOffset',0)+a.get('byteOffset',0); stride=bv.get('byteStride',0) or dt.itemsize*n
        raw=np.frombuffer(bin_,dtype=np.uint8,count=stride*(a['count']-1)+dt.itemsize*n,offset=start)
        out=np.lib.stride_tricks.as_strided(raw,shape=(a['count'],dt.itemsize*n),strides=(stride,1)).copy().view(dt).reshape(a['count'],n)
        if a.get('normalized'): out=out.astype(np.float32)/np.iinfo(dt).max
        return out.astype(np.float64)
    return j,acc
def qmat(q):
    x,y,z,w=q
    return np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]])
def rot(axis,deg):
    a=axis/np.linalg.norm(axis); t=np.radians(deg); K=np.array([[0,-a[2],a[1]],[a[2],0,-a[0]],[-a[1],a[0],0]])
    return np.eye(3)+np.sin(t)*K+(1-np.cos(t))*K@K
def run(p, side='Left', limb='arm'):
    j,acc=load(p); nodes=j['nodes']; par={}
    for i,n in enumerate(nodes):
        for c in n.get('children',[]): par[c]=i
    def local(i):
        n=nodes[i]; M=np.eye(4)
        if 'matrix' in n: return np.array(n['matrix']).reshape(4,4).T
        M[:3,:3]=qmat(n.get('rotation',[0,0,0,1]))@np.diag(n.get('scale',[1,1,1])); M[:3,3]=n.get('translation',[0,0,0]); return M
    def world(i): return world(par[i])@local(i) if i in par else local(i)
    skin=j['skins'][0]; joints=skin['joints']; names=[nodes[i]['name'] for i in joints]
    ibm=acc(skin['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1)
    W=np.array([world(i) for i in joints]); S=W@ibm
    bindres=float(np.abs(S-np.eye(4)).max())
    def find(k): return [n for n in names if n.endswith(k)][0]
    if limb=='arm': ua,la,ha=find(side+'Arm'),find(side+'ForeArm'),find(side+'Hand')
    else: ua,la,ha=find(side+'UpLeg'),find(side+'Leg'),find(side+'Foot')
    idx={n:k for k,n in enumerate(names)}
    sub=set()
    for k,i in enumerate(joints):
        x=i
        while True:
            if x==joints[idx[la]]: sub.add(k); break
            if x not in par: break
            x=par[x]
    pS=W[idx[ua]][:3,3]; pE=W[idx[la]][:3,3]; pW=W[idx[ha]][:3,3]
    # bind-pose skinned positions of all skinned primitives
    allv=[]; allw=[]
    for m_i,n in enumerate(nodes):
        if 'mesh' not in n or 'skin' not in n: continue
        Mw=world(m_i)
        for pr in j['meshes'][n['mesh']]['primitives']:
            a=pr['attributes']
            if 'JOINTS_0' not in a: continue
            P=acc(a['POSITION']); J=acc(a['JOINTS_0']).astype(int); Wt=acc(a['WEIGHTS_0'])
            Wt=Wt/np.maximum(Wt.sum(1,keepdims=True),1e-9)
            # skinned rest position: sum w S_j v (S ~ I when bind = rest)
            Ph=np.c_[P,np.ones(len(P))]
            V=np.zeros((len(P),3))
            for c in range(4): V+=Wt[:,c:c+1]*np.einsum('nij,nj->ni',S[J[:,c]],Ph)[:,:3]
            ws=np.zeros(len(P))
            for c in range(4): ws+=Wt[:,c]*np.isin(J[:,c],list(sub))
            allv.append(V); allw.append(ws)
    V=np.vstack(allv); ws=np.concatenate(allw)
    ulen=np.linalg.norm(pE-pS); flen=np.linalg.norm(pW-pE)
    near=np.linalg.norm(V-pE,axis=1)<0.35*ulen
    zone=near&(ws>0.02)&(ws<0.98)
    def segdist(X,a,b):
        ab=b-a; t=np.clip(((X-a)@ab)/(ab@ab),0,1); return np.linalg.norm(X-(a+t[:,None]*ab),axis=1)
    def limbdist(X,s,e,w): return np.minimum(segdist(X,s,e),segdist(X,e,w))
    d0=limbdist(V[zone],pS,pE,pW)
    fwd=np.array([0,0,1.0]) if limb=='arm' else np.array([0,0,-1.0]); udir=(pE-pS)/ulen
    axis=np.cross(udir,fwd)
    res={'limb':limb,'model':p.split('/')[-1],'bind_residual':round(bindres,5),'upper_arm_m':round(ulen,3),'zone_vertices':int(zone.sum())}
    for deg in (45,90,120,140):
        R=rot(axis,deg)
        Vz=V[zone]; w=ws[zone][:,None]
        Vr=(Vz-pE)@R.T+pE
        Vp=w*Vr+(1-w)*Vz
        pWp=(pW-pE)@R.T+pE
        d=limbdist(Vp,pS,pE,pWp)
        keep=d/np.maximum(d0,1e-6)
        # also: thickness loss = share of zone vertices whose distance to the bone fell by >30 %
        res['%d'%deg]=dict(median_kept=round(float(np.median(keep)),3),worst10_kept=round(float(np.percentile(keep,10)),3),
                          share_lost_over30pct=round(float((keep<0.7).mean()),3))
    return res
if __name__=='__main__':
    for p in sys.argv[1:]:
        for limb in ('arm','leg'):
            for side in ('Left','Right'):
                r=run(p,side,limb); print(r['model'],limb,side,'zone',r['zone_vertices'],' '.join('%s: kept med %.2f, worst10 %.2f, lost>30%% %.0f%%'%(d,r[d]['median_kept'],r[d]['worst10_kept'],100*r[d]['share_lost_over30pct']) for d in ('45','90','120','140')))
