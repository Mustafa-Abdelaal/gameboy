import glob,sys,numpy as np
from l2d import *
R=sys.argv[1];rel=[];dur=[]
for f in sorted(glob.glob(R+'/*/motions/*.motion3.json')):
    c,n,m=load(f);nm=f.split('/')[-3]+'/'+f.split('/')[-1][:-13]
    for k in('ParamEyeBallForm','ParamEyeSize','ParamEyeEffect'):
        if k in c and np.ptp(c[k])>.05:
            for a,b,amp in moves(c[k][:,None],.004,.1):
                o=c.get('ParamEyeLOpen');print(nm,k,'f%d-%d (%d frames) %.2f -> %.2f'%(a,b,b-a,c[k][a],c[k][b]),'lid open %.2f -> %.2f'%(o[a],o[b]) if o is not None else '')
    o=c.get('ParamEyeLOpen')
    if o is None:continue
    if o.max()>1.05:
        print(nm,'wide lids up to %.2f'%o.max(),[(a,b,b-a,round(float(o[a]),2),round(float(o[b]),2)) for a,b,_ in moves(o[:,None],.01,.1) if o[b]>1.05])
    z=np.zeros(n);P=np.stack([c.get('ParamEyeBallX',z),c.get('ParamEyeBallY',z)],1);bl=blinks(o)
    for a,b,amp in moves(P,.004,.4):
        w=[(q,r) for s,q,r,e,_,_ in bl if s-9<=b and e>=a-9]
        if w:
            q,r=w[0];rel.append((q-a)/(b-a));dur.append((nm,a,b,round(float(amp),2),q,r))
print('blink first shut frame as share of the eye move (0=start,1=end)',np.percentile(rel,[10,25,50,75,90]).round(2),len(rel))
print(dur[:25])
