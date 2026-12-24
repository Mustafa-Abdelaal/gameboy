"""Small glTF .glb reader: meshes with skin weights, morphs, node transforms (numpy)."""
import json,struct,numpy as np
DT={5120:'i1',5121:'u1',5122:'<i2',5123:'<u2',5125:'<u4',5126:'<f4'}
NC={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
class Glb:
    def __init__(s,p):
        s.d=open(p,'rb').read(); n=struct.unpack_from('<I',s.d,12)[0]; s.j=json.loads(s.d[20:20+n]); s.off=28+n
        s.parent={c:i for i,x in enumerate(s.j['nodes']) for c in x.get('children',[])}
        s.name=[x.get('name','') for x in s.j['nodes']]
        s.loc=[s._loc(x) for x in s.j['nodes']]; s.g={}
        for i in range(len(s.name)): s.glob(i)
    def _loc(s,x):
        if 'matrix' in x: return np.array(x['matrix'],float).reshape(4,4).T
        M=np.eye(4); t=x.get('translation',[0,0,0]); q=x.get('rotation',[0,0,0,1]); sc=x.get('scale',[1,1,1])
        M[:3,:3]=qmat(q)*np.array(sc); M[:3,3]=t; return M
    def glob(s,i):
        if i not in s.g: s.g[i]=(s.glob(s.parent[i]) if i in s.parent else np.eye(4))@s.loc[i]
        return s.g[i]
    def bv(s,i,o,dt,n,cnt):
        b=s.j['bufferViews'][i]; st=b.get('byteStride') or np.dtype(dt).itemsize*n; base=s.off+b.get('byteOffset',0)+o
        if st==np.dtype(dt).itemsize*n: return np.frombuffer(s.d,dt,cnt*n,base).reshape(cnt,n)
        return np.stack([np.frombuffer(s.d,dt,n,base+k*st) for k in range(cnt)])
    def acc(s,i):
        a=s.j['accessors'][i]; n=NC[a['type']]; dt=DT[a['componentType']]
        o=s.bv(a['bufferView'],a.get('byteOffset',0),dt,n,a['count']).copy() if 'bufferView' in a else np.zeros((a['count'],n),dt)
        if 'sparse' in a:
            sp=a['sparse']; ix=s.bv(sp['indices']['bufferView'],sp['indices'].get('byteOffset',0),DT[sp['indices']['componentType']],1,sp['count'])[:,0]
            o[ix]=s.bv(sp['values']['bufferView'],sp['values'].get('byteOffset',0),dt,n,sp['count'])
        return o
    def mesh(s,node):
        """list of prims: dict(pos,uv,idx,joints(names),J,W,morph{name:delta}) in model space at rest (skinned)"""
        nd=s.j['nodes'][node]; m=s.j['meshes'][nd['mesh']]; out=[]
        names=(m.get('extras')or{}).get('targetNames',[])
        sk=s.j['skins'][nd['skin']] if 'skin' in nd else None
        for pr in m['primitives']:
            at=pr['attributes']; r=dict(pos=s.acc(at['POSITION']).astype(float),idx=s.acc(pr['indices'])[:,0].reshape(-1,3).astype(int))
            r['uv']=s.acc(at['TEXCOORD_0']).astype(float) if 'TEXCOORD_0' in at else None
            r['uv2']=s.acc(at['TEXCOORD_1']).astype(float) if 'TEXCOORD_1' in at else None
            r['mat']=pr.get('material'); r['morph']={n:s.acc(t['POSITION']).astype(float) for n,t in zip(names,pr.get('targets',[]))}
            if sk:
                r['joints']=sk['joints']; r['J']=s.acc(at['JOINTS_0']).astype(int); r['W']=s.acc(at['WEIGHTS_0']).astype(float)
                r['ibm']=s.acc(sk['inverseBindMatrices']).astype(float).reshape(-1,4,4).transpose(0,2,1)
            out.append(r)
        return out
    def skin(s,r,pos=None,g=None):
        pos=r['pos'] if pos is None else pos; g=g or s.g
        if 'J' not in r: return pos
        M=np.stack([g[j]@b for j,b in zip(r['joints'],r['ibm'])]); h=np.c_[pos,np.ones(len(pos))]
        return np.einsum('vk,vkij,vj->vi',r['W'],M[r['J']],h)[:,:3]
    def pose(s,rot):
        """global matrices with extra model-space rotation {node: 3x3 R} applied about the node's own origin"""
        g={}
        def f(i):
            if i not in g:
                M=(f(s.parent[i]) if i in s.parent else np.eye(4))@s.loc[i]
                if i in rot:
                    R=rot[i]; M=M.copy()
                    if R.shape==(3,3): M[:3,:3]=R@M[:3,:3]
                g[i]=M
            return g[i]
        for i in range(len(s.name)): f(i)
        return g
def qmat(q):
    x,y,z,w=q; return np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]])
def rot(yaw,pitch):
    """model looks along +z, up y. yaw + = own left (+x), pitch + = up. degrees"""
    a,b=np.radians([yaw,-pitch]); Y=np.array([[np.cos(a),0,np.sin(a)],[0,1,0],[-np.sin(a),0,np.cos(a)]]); X=np.array([[1,0,0],[0,np.cos(b),-np.sin(b)],[0,np.sin(b),np.cos(b)]]); return Y@X
