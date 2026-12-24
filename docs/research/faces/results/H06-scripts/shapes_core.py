"""Build new face shapes from old ones. Plain numpy, no Blender. Used by patch_glb.py and add_shapes_bpy.py.
Units are metres in the mesh's own rest space. The y axis is up and +z is out of the face (glTF).
+x is the CHARACTER'S LEFT side, which is on the right side of the picture when the face looks at you."""
import numpy as np
def smooth(t): t=np.clip(t,0,1); return t*t*(3-2*t)
def normals(P,F,group):
    """area-weighted normals, averaged over vertices that share `group` (same place)"""
    c=np.cross(P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]]); n=np.zeros((group.max()+1,3))
    for k in range(3): np.add.at(n,group[F[:,k]],c)
    n=n[group]; return n/np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-20)
def weld(P,step=1e-5): return np.unique(np.round(P/step).astype(np.int64),axis=0,return_inverse=True)[1].ravel()
def parts(F,g):
    """loose part number of every vertex"""
    p=np.arange(g.max()+1)
    while True:
        q=p.copy(); f=q[g[F]]; m=f.min(1)
        for k in range(3): np.minimum.at(q,g[F[:,k]],m)
        q=q[q]
        if (q==p).all(): return p[g]
        p=q
def point(P,a):
    """a place: [x,y,z], or {"mesh_point": "max_x"...}"""
    return np.array(a,float)
def build(s,P,N,F,T):
    """s: one recipe. T: name -> (dPos,dNormal). Returns (dPos,dNormal)."""
    m=s['method']; Z=np.zeros_like(P); g=weld(P)
    def mix(r):
        d,n=Z.copy(),Z.copy()
        for k,v in r.items():
            if k not in T: raise SystemExit(f'{s["name"]}: no shape {k}. This mesh has: {sorted(T)}')
            d+=v*T[k][0]; n+=v*T[k][1]
        return d,n
    if m=='mix': return mix(s['from'])
    if m=='side':                         # keep one half of a two-sided shape, fade over the centre line
        d,n=mix(s['from']); w=smooth(.5+(1 if s['keep']=='left' else -1)*P[:,0]/(2*s['fade'])) if s['fade']>0 else ((P[:,0]>0)==(s['keep']=='left')).astype(float)
        return d*w[:,None],n*w[:,None]
    if m=='mirror':                       # swap left and right: read each vertex's move from its twin across x=0
        d,n=mix(s['from']); f=np.array([-1,1,1]); q=P*f; i=np.empty(len(P),int); far=0
        for a in range(len(P)):
            e=((P-q[a])**2).sum(1); c=np.flatnonzero(e<=e.min()+1e-12); far=max(far,e.min()**.5)
            i[a]=c[np.argmax((N[c]*f)@N[a])]   # several vertices share a place at a seam: take the one facing the same way
        if far>s.get('max_twin_gap',1e-3): raise SystemExit(f'{s["name"]}: a vertex has no twin within {far*1000:.2f} mm. The mesh is not symmetric; use move_region.')
        return d[i]*f,n[i]*f
    # methods that move vertices directly, so normals are worked out again from the triangles
    if m in('move_region','scale_region'):
        c=np.array(s['around'],float); r=np.broadcast_to(np.array(s['radius'],float),3); w=smooth(1-np.linalg.norm((P-c)/r,axis=1))
        if 'part' in s: w=w*np.isin(parts(F,g),[parts(F,g)[((P-np.array(s['part']))**2).sum(1).argmin()]])
        if s.get('only_front'): w=w*(N[:,2]>0.2)
        d=w[:,None]*(np.array(s['offset'],float) if m=='move_region' else (P-c)*(np.array(s['scale'],float)-1))
        if s.get('both_sides'):
            s2={k:v for k,v in s.items() if k!='both_sides'}; s2['around']=[-c[0],c[1],c[2]]
            if m=='move_region': s2['offset']=[-s['offset'][0],*s['offset'][1:]]
            d=d+build(s2,P,N,F,T)[0]
    elif m=='scale_eyes':                 # grow or shrink everything on each side (pupil and its highlights) about the middle of the biggest part there
        p=parts(F,g); d=Z.copy()
        for side in (P[:,0]>0,P[:,0]<=0):
            v=p==np.bincount(p[side]).argmax(); c=(P[v].min(0)+P[v].max(0))/2; d[side]=(P[side]-c)*(np.array(s['scale'],float)-1)
        if s.get('keep_normals',True): return d,Z
    elif m=='given': d=np.asarray(s['move'],float)      # ready-made moves, from transfer_shapes.py
    else: raise SystemExit(f'{s["name"]}: unknown method {m}')
    # Normal change = how much the SMOOTH normal turned; the model's own (maybe hand-made) normal is kept as the base
    a,b=normals(P,F,g),normals(P+d,F,g); moved=np.linalg.norm(b-a,axis=1)>1e-4; n=N+(b-a); n/=np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-9)
    return d,np.where(moved[:,None],n-N,0)
