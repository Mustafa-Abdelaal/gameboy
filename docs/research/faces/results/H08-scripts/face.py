"""Draws Alice's face from her glb with chosen shape weights (no Godot, no GPU). Straight-on camera."""
import ctypes, numpy as np, os
from PIL import Image
from glb import G
H=os.path.dirname(os.path.abspath(__file__)); A=os.path.expanduser('~/w/repo/assets/characters/alice/')
L=ctypes.CDLL(H+'/rast.so'); p=lambda a,t:a.ctypes.data_as(ctypes.POINTER(t))
g=G(A+'alice.glb'); T='alice_Avatar_Lady_Undefined_Alice_Tex_%s_Diffuse.png'
TEX={'Face':T%'Face','Brow':T%'Face','EyeStar':T%'Face','Face_Eye':'alice_eyes_Diffuse.png','Pupil':T%'Body','Hair':T%'Hair','Body':T%'Body','Dress':T%'Dress'}
tex={k:np.ascontiguousarray(np.array(Image.open(A+v).convert('RGBA'))) for k,v in TEX.items()}
M=[]; 
for n in g.j['nodes']:
    nm=n.get('name','')
    if 'mesh' not in n or 'UV' in nm: continue
    m=g.j['meshes'][n['mesh']]; tn=(m.get('extras')or{}).get('targetNames',[])
    for i,q in enumerate(m['primitives']):
        t=nm if nm in TEX and nm!='Body' else {'Bang':['Hair'],'Body':['Hair','Body','Dress'],'Hat':['Hair','Body']}[nm][i]
        M.append(dict(mesh=nm,tex=t,P=g.acc(q['attributes']['POSITION']).astype(np.float32),N=g.acc(q['attributes']['NORMAL'])[:,2].astype(np.float32).copy(),UV=g.acc(q['attributes']['TEXCOORD_0']).astype(np.float32),T=g.acc(q['indices']).astype(np.int32).reshape(-1),D={a:g.acc(b['POSITION']).astype(np.float32) for a,b in zip(tn,q.get('targets',[]))}))
SH={m['mesh']:list(m['D']) for m in M if m['D']}
def posed(m,w):
    P=m['P'].copy()
    for s,v in (w.get(m['mesh'])or{}).items():
        if s in m['D']: P+=v*m['D'][s]
    return P
def draw(w={},size=384,center=(0,1.578),height=.19,yaw=0,hat=True,gaze=(0,0),ss=2,ids=False,only=None):
    S=size*ss; Z=np.full(S*S,1e9,np.float32); C=np.full((S*S,3),60,np.uint8); I=np.zeros(S*S,np.uint8)
    e=w.get('Face_Eye')or{}; cy,sy=np.cos(np.radians(yaw)),np.sin(np.radians(yaw))
    for k,m in enumerate(M):
        if (m['mesh']=='Hat' and not hat) or (only and m['mesh'] not in only): continue
        P=posed(m,w)
        if m['mesh']=='Pupil': P[:,0]+=gaze[0]; P[:,1]+=gaze[1]
        x=P[:,0]; z=P[:,2]-.05; X=x*cy+z*sy; Zz=-x*sy+z*cy
        d=1.6; f=d/(d-Zz)  # mild perspective from 1.6 m
        Q=np.stack([(X*f-center[0])/height*S+S/2,-((P[:,1]-center[1])*f)/height*S+S/2,-Zz],1).astype(np.float32).copy()
        t=tex[m['tex']]
        L.draw(p(Q,ctypes.c_float),p(m['UV'],ctypes.c_float),p(m['N'],ctypes.c_float),p(m['T'],ctypes.c_int32),len(m['T'])//3,p(t,ctypes.c_uint8),t.shape[1],t.shape[0],int(m['tex']=='Face_Eye'),ctypes.c_float(e.get('eye_shut_l',0)),ctypes.c_float(e.get('eye_shut_r',0)),S,S,p(Z,ctypes.c_float),p(C,ctypes.c_uint8),p(I,ctypes.c_uint8),k+1)
    im=Image.fromarray(C.reshape(S,S,3)); im=im.resize((size,size),Image.BOX) if ss>1 else im
    return (im,I.reshape(S,S)) if ids else im
