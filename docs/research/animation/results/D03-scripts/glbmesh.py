"""D03 helper: reads glTF (.glb) meshes, skins and node transforms."""
import json,struct,numpy as np
def load_glb(path):
    g=open(path,'rb').read(); n=struct.unpack_from('<I',g,12)[0]; j=json.loads(g[20:20+n])
    off=20+n; bl=struct.unpack_from('<I',g,off)[0]; binb=g[off+8:off+8+bl]
    return j,binb
CT={5126:('f',4),5123:('H',2),5121:('B',1),5125:('I',4)}
NC={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
def acc(j,binb,i):
    a=j['accessors'][i]; bv=j['bufferViews'][a['bufferView']]; t,sz=CT[a['componentType']]; nc=NC[a['type']]
    o=bv.get('byteOffset',0)+a.get('byteOffset',0); st=bv.get('byteStride',sz*nc)
    out=np.zeros((a['count'],nc))
    for k in range(a['count']):
        out[k]=struct.unpack_from('<'+t*nc,binb,o+k*st)
    if a.get('normalized') and t!='f': out/= (255 if t=='B' else 65535)
    return out
def node_mats(j):
    nodes=j['nodes']; parent={}
    for i,nd in enumerate(nodes):
        for c in nd.get('children',[]): parent[c]=i
    def local(nd):
        if 'matrix' in nd: return np.array(nd['matrix']).reshape(4,4).T
        t=np.array(nd.get('translation',[0,0,0])); x,y,z,w=nd.get('rotation',[0,0,0,1]); s=np.array(nd.get('scale',[1,1,1]))
        R=np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]])
        M=np.eye(4); M[:3,:3]=R*s; M[:3,3]=t; return M
    G={}
    def glob(i):
        if i in G: return G[i]
        m=local(nodes[i]); 
        if i in parent: m=glob(parent[i])@m
        G[i]=m; return m
    return [glob(i) for i in range(len(nodes))]
def all_positions(path):
    j,b=load_glb(path); M=node_mats(j); pts=[]
    for i,nd in enumerate(j['nodes']):
        if 'mesh' not in nd: continue
        for p in j['meshes'][nd['mesh']]['primitives']:
            P=acc(j,b,p['attributes']['POSITION']); pts.append((M[i][:3,:3]@P.T).T+M[i][:3,3])
    return np.vstack(pts)
if __name__=='__main__':
    import sys
    P=all_positions(sys.argv[1]); print(P.shape, P.min(0), P.max(0))
