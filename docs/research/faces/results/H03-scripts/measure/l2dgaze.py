import glob,sys,numpy as np
from l2d import *
R=sys.argv[1];g={}
for f in sorted(glob.glob(R+'/*/motions/*.motion3.json')):
    c,n,m=load(f);z=np.zeros(n);G=lambda k,d=0:c.get(k,z+d)
    ex,ey,ax,ay=G('ParamEyeBallX'),G('ParamEyeBallY'),G('ParamAngleX'),G('ParamAngleY');o=G('ParamEyeLOpen',1);ch=np.maximum(G('ParamCheek'),G('ParamTere'));sh=np.maximum(G('ParamEyeBallForm')*-1,G('ParamEyeSize')*-1);form=G('ParamEyeLForm')+G('ParamEyeForm')
    openm=o>.2
    for name,mask in(('blush',(ch>.5)&openm),('shrunk pupil',(sh>.3)&openm),('wide lids',(o>1.3)),('all open',openm)):
        if mask.sum()>5:g.setdefault(name,[]).append((f.split('/')[-3][:3]+f.split('/')[-1][-15:-13],mask.sum(),ex[mask].mean(),ey[mask].mean(),ax[mask].mean(),ay[mask].mean(),o[mask].mean()))
    # opposite: eyes stay on camera while head turns
for k,v in g.items():
    a=np.array([x[2:] for x in v]);w=np.array([x[1] for x in v]);print(k,len(v),'clips; |X| %.2f Y %.2f | head yaw %.1f pitch %.1f | lids %.2f'%((np.abs(a[:,0])*w).sum()/w.sum(),*[(a[:,i]*w).sum()/w.sum() for i in(1,2,3,4)]),'; eyes down in',(a[:,1]<-.1).sum(),'up in',(a[:,1]>.1).sum())
    if k!='all open':
        for x in v:print('   ',x[0],x[1],*[round(float(q),2) for q in x[2:]])
# eye vs head correlation while head is turned > 8 deg
A=[];Bv=[]
for f in glob.glob(R+'/*/motions/*.motion3.json'):
    c,n,m=load(f);z=np.zeros(n);ax=c.get('ParamAngleX',z);ex=c.get('ParamEyeBallX',z);ay=c.get('ParamAngleY',z);ey=c.get('ParamEyeBallY',z)
    A+=list(zip(ax[::15],ex[::15]));Bv+=list(zip(ay[::15],ey[::15]))
for nm,Q in(('yaw',A),('pitch',Bv)):
    Q=np.array(Q);k=np.abs(Q[:,0])>8;s=np.sign(Q[k,0])*Q[k,1];print(nm,'head turned >8deg samples',k.sum(),'eyes same way %.0f%% centred %.0f%% opposite %.0f%%'%(100*(s>.1).mean(),100*(abs(s)<=.1).mean(),100*(s<-.1).mean()))
