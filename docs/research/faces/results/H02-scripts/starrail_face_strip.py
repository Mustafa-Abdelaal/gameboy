"""Draws a Star Rail hero's face, head held still, at chosen frames of a body clip.
python3 -I starrail_face_strip.py <D02-scripts folder> hero.glb hero_imported.res CLIP OUT.png frame frame ...
Face bones get the clip's turning; their sliding was not exported, so sizes are a lower limit
(a shut lid may look not quite shut).  Flat textures, no game light.  Needs numpy, numba, pillow."""
import sys,json,struct,io,math
import numpy as np
from numba import njit
from PIL import Image,ImageDraw
sys.path.insert(0,sys.argv[1]); import godot_res as gr
glb,res,clip,out=sys.argv[2:6]; frames=[int(x) for x in sys.argv[6:]]
b=open(glb,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); blob=b[28+n:]
CT={5121:np.uint8,5123:np.uint16,5125:np.uint32,5126:np.float32}; CN={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
def acc(i):
    a=j['accessors'][i]; v=j['bufferViews'][a['bufferView']]; o=v.get('byteOffset',0)+a.get('byteOffset',0); c=CN[a['type']]
    return np.frombuffer(blob,CT[a['componentType']],a['count']*c,o).reshape(-1,c)
N=j['nodes']; parent={c:i for i,x in enumerate(N) for c in x.get('children',[])}
def mat(x,q=None):
    q=q or x.get('rotation',[0,0,0,1]); X,Y,Z,W=q; m=np.eye(4)
    m[:3,:3]=np.array([[1-2*(Y*Y+Z*Z),2*(X*Y-Z*W),2*(X*Z+Y*W)],[2*(X*Y+Z*W),1-2*(X*X+Z*Z),2*(Y*Z-X*W)],[2*(X*Z-Y*W),2*(Y*Z+X*W),1-2*(X*X+Y*Y)]])*np.array(x.get('scale',[1,1,1]))
    m[:3,3]=x.get('translation',[0,0,0]); return m
FACE=('eye','brow','chhek','lip','mouth','Jaw','jaw','DownTeeth','UpTeeth','tongue','nose','orbit','socket')
tr={p.split(':')[-1]:list(k) for t,p,k in gr.tracks(gr.animations(res)[clip]) if t=='rotation_3d'}
def world(f):
    M={}
    def go(i):
        if i in M: return M[i]
        x=N[i]; q=None; nm=x['name']
        if nm.startswith(FACE) and nm in tr:
            k=tr[nm]; f2=min(f,len(k)//6-1); q=k[f2*6+2:f2*6+6]
        m=mat(x,q); M[i]=go(parent[i])@m if i in parent else m; return M[i]
    for i in range(len(N)): go(i)
    return M
sk=j['skins'][0]; J=sk['joints']; IB=acc(sk['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1)
parts=[]; tex={}
for x in N:
    if 'mesh' in x and x['name'] in('Face','Hair'):
        for p in j['meshes'][x['mesh']]['primitives']:
            t=j['textures'][j['materials'][p['material']]['pbrMetallicRoughness']['baseColorTexture']['index']]['source']; v=j['bufferViews'][j['images'][t]['bufferView']]
            im=np.asarray(Image.open(io.BytesIO(blob[v['byteOffset']:v['byteOffset']+v['byteLength']])).convert('RGB')); a=p['attributes']
            w=acc(a['WEIGHTS_0']).astype(float)
            parts.append((x['name'],acc(a['POSITION']).astype(float),acc(a['TEXCOORD_0']),acc(a['JOINTS_0']),w/w.sum(1,keepdims=True),acc(p['indices']).reshape(-1,3).astype(np.int64),im))
@njit
def ras(P,uv,T,im,Z,O):
    H,W=Z.shape; h,w=im.shape[:2]
    for t in T:
        a,b,c=P[t[0]],P[t[1]],P[t[2]]; A=(b[0]-a[0])*(c[1]-a[1])-(c[0]-a[0])*(b[1]-a[1])
        if abs(A)<1e-9: continue
        for y in range(max(0,int(min(a[1],b[1],c[1]))),min(H-1,int(max(a[1],b[1],c[1]))+1)+1):
            for x in range(max(0,int(min(a[0],b[0],c[0]))),min(W-1,int(max(a[0],b[0],c[0]))+1)+1):
                l1=((x-a[0])*(c[1]-a[1])-(c[0]-a[0])*(y-a[1]))/A; l2=((b[0]-a[0])*(y-a[1])-(x-a[0])*(b[1]-a[1]))/A; l0=1-l1-l2
                if l0<-1e-6 or l1<-1e-6 or l2<-1e-6: continue
                z=l0*a[2]+l1*b[2]+l2*c[2]
                if z<=Z[y,x]: continue
                Z[y,x]=z; q=l0*uv[t[0]]+l1*uv[t[1]]+l2*uv[t[2]]
                O[y,x]=im[int(q[1]*h)%h,int(q[0]*w)%w]
def pose(f,only=None):
    M=world(f); S=np.stack([M[k]@IB[i] for i,k in enumerate(J)]); r=[]
    for nm,v,uv,jo,w,t,im in parts:
        h=np.c_[v,np.ones(len(v))]; q=np.einsum('vk,vkab,vb->va',w,S[jo],h)[:,:3]; r.append((nm,q,uv,t,im))
    return r
R=pose(frames[0]); fv=next(q for nm,q,*_ in R if nm=='Face'); lo,hi=fv.min(0),fv.max(0); cx=(lo[0]+hi[0])/2; cy=(lo[1]+hi[1])/2-0.0*(hi[1]-lo[1]); s=(hi[1]-lo[1])*.62
W=230; tiles=[]
for f in frames:
    Z=np.full((W,W),-1e9); O=np.full((W,W,3),40,np.uint8)
    for nm,q,uv,t,im in pose(f):
        if nm=='Hair': continue
        k=W/2/s; P=np.c_[W/2+(q[:,0]-cx)*k,W/2-(q[:,1]-cy)*k,q[:,2]]; ras(P,uv.astype(float),t,im,Z,O)
    I=Image.fromarray(O); ImageDraw.Draw(I).text((6,6),str(f),fill=(255,255,0)); tiles.append(I)
c=min(6,len(tiles)); r=math.ceil(len(tiles)/c); S=Image.new('RGB',(c*W,r*W))
for i,t in enumerate(tiles): S.paste(t,(i%c*W,i//c*W))
S.save(out)
