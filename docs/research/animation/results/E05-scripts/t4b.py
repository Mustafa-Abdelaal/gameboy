import sys; sys.path.insert(0,"/home/user/e05")
from common import *
import json
exec(open('/home/user/e05/t4_splice.py').read().split('res=[]')[0])
rs=json.load(open('t4.json'))
worst={}; up=[]; lo=[]
for r in rs:
    ch=char(r['char']); XA,_,_=body(ch,r['A']); XB,_,_=body(ch,r['B'])
    d=np.linalg.norm(XA[r['cutA']]-XB[r['enterB']],axis=1)
    worst[PTS[int(np.argmax(d))]]=worst.get(PTS[int(np.argmax(d))],0)+1
    up.append(d[:5].max()); lo.append(d[5:].max())
print('worst point at best cut:',worst)
up=np.array(up); lo=np.array(lo)
print('arms+head only: median %.2f, under .2: %d, over .5: %d'%(np.median(up),(up<.2).sum(),(up>.5).sum()))
print('feet only: median %.2f, under .2: %d, over .5: %d'%(np.median(lo),(lo<.2).sum(),(lo>.5).sum()))
