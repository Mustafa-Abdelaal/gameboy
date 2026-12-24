"""Picture checks: how much does each face change the picture, and which two faces look most alike?"""
import json,numpy as np,itertools
from PIL import Image,ImageDraw
import facetrack as F, face, strip
L=F.lib(); B=[b for b in L['beats']] if 'beats' in L else list(L)
MARK={"start":-120,"end":150,"fast":[],"no_blink":[[-120,150]]}
def pic(b,s,size=256):
    d={"move":"t","beats":[{"at":-110,"beat":b,"strength":s,"look":"camera"}]}
    T=F.build(d,MARK,L,1); w,i=strip.at(T,-20); return face.draw(w,size=size)
P={}
for b in B:
    for s in (1.0,.6): P[b,s]=pic(b,s)
neu=np.asarray(P['neutral',1.0]).astype(float)
def diff(a,b,t=24):
    d=np.abs(np.asarray(a).astype(float)-np.asarray(b).astype(float)).max(2); return 100*(d>t).mean()
print('changed % of picture vs neutral (strength 1 / .6)')
for b in B: print(f"{b:16s}{diff(P[b,1.0],neu):6.2f}{diff(P[b,.6],neu):6.2f}")
q=sorted((diff(P[a,1.0],P[b,1.0]),a,b) for a,b in itertools.combinations(B,2)); print('closest pairs',[(round(d,2),a,b) for d,a,b in q[:8]])
for k in (128,64):
    r=[(diff(P[a,1.0].resize((k,k),Image.BOX),P[b,1.0].resize((k,k),Image.BOX)),a,b) for a,b in itertools.combinations(B,2)]; print(k,[(round(d,2),a,b) for d,a,b in sorted(r)[:3]])
im=Image.new('RGB',(256*len(B)//2+128,1024)); n=(len(B)+1)//2
im=Image.new('RGB',(256*n,1024))
for j,b in enumerate(B):
    for r,s in enumerate((1.0,.6)): im.paste(P[b,s],(j%n*256,(j//n*2+r)*256))
    ImageDraw.Draw(im).text((j%n*256+6,j//n*512+4),b,fill=(255,255,0))
im.save('out/beats_sheet.png')
