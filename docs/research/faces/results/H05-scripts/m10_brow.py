"""How much of each brow shape's change can be seen past hair, hat or mask, on three faces. Also Eye_Ha sizes."""
import sys; sys.path[:0]=['/root/h05/scripts']
from facelab import *
kw=dict(W=360,H=360,dist=0.72,side=0.12,height=0.05,look=0.06,fov=22)
def chg(a,b): return int((np.abs(a.astype(int)-b.astype(int)).max(2)>24).sum())
for ch in ('alice','raiden_shogun','lasignora'):
    f=Face('/root/w/repo2/gb',ch); nm=sorted({p['name'] for p in f.prims}); keep={'Face','Face_Eye','Brow'}
    hide=tuple(n for n in nm if n.split('.')[0] not in keep); print(ch,nm)
    a=f.draw({},**kw); b=f.draw({},hide=hide,**kw)
    for s in ('Up','Angry','Smily','Trouble'):
        print('  Brow_%s'%s,*['%s: seen %d of %d (%d%%)'%(q,(v:=chg(a,f.draw({f'Brow_{s}_{q}':1},**kw))),(t:=chg(b,f.draw({f'Brow_{s}_{q}':1},hide=hide,**kw))),100*v/max(1,t)) for q in 'LR'])
f=Face('/root/w/repo2/gb','raiden_shogun'); k2={**kw,'W':200,'H':200}
sheet([(f'Raiden Ha {k}',f.draw({'Eye_Ha':k,'Eye_Tired':-t,'Brow_Up_L':k,'Brow_Up_R':k,'Mouth_A01':.9},**k2)) for k,t in ((.4,0),(.6,0),(.8,0),(1,0),(1,1),(1.3,1))],6,'/root/h05/out/t5_raiden_ha.png')
