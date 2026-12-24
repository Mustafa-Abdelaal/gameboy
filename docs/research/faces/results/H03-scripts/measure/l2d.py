"""Read Live2D Inc.'s own sample motions (motion3.json) and measure how their animators move the eyes.
usage: l2d.py <Samples/Resources folder>"""
import json,glob,sys,os,statistics as st
import numpy as np
FPS=60
def curve(c,n):
    s=c['Segments'];t0,v0=s[0],s[1];i=2;segs=[]
    while i<len(s):
        k=s[i]
        if k==1:
            p=[(t0,v0)]+[(s[i+1+2*j],s[i+2+2*j]) for j in range(3)];segs.append((1,p));i+=7;t0,v0=p[-1]
        else:
            p=[(t0,v0),(s[i+1],s[i+2])];segs.append((k,p));i+=3;t0,v0=p[-1]
    T=np.arange(n)/FPS;V=np.full(n,v0,float);V[T<s[0]]=s[1]
    for k,p in segs:
        m=(T>=p[0][0]-1e-9)&(T<p[-1][0]);
        if not m.any():continue
        x=T[m];d=p[-1][0]-p[0][0]
        if k==1:
            u=np.linspace(0,1,200);B=lambda a,b,c,e:(1-u)**3*a+3*(1-u)**2*u*b+3*(1-u)*u*u*c+u**3*e
            X=B(*[q[0] for q in p]);Y=B(*[q[1] for q in p]);V[m]=np.interp(x,X,Y)
        elif k==0:V[m]=p[0][1]+(x-p[0][0])/d*(p[1][1]-p[0][1])
        elif k==2:V[m]=p[0][1]
        else:V[m]=p[1][1]
    return V
def load(f):
    d=json.load(open(f));n=int(d['Meta']['Duration']*FPS)+1
    return {c['Id']:curve(c,n) for c in d['Curves'] if c['Target']=='Parameter'},n,d['Meta']
def moves(pos,eps,minamp):
    """pos n x k; a move = run of frames whose speed > eps; returns (start,end,amp)"""
    sp=np.linalg.norm(np.diff(pos,axis=0),axis=1);on=sp>eps;out=[];i=0
    while i<len(on):
        if on[i]:
            j=i
            while j<len(on) and on[j]:j+=1
            a=np.linalg.norm(pos[j]-pos[i])
            if a>=minamp:out.append((i,j,a))
            i=j
        else:i+=1
    return out
def blinks(o):
    """returns (start of closing, first shut, last shut, end of opening, before, after)"""
    out=[];i=0;n=len(o)
    while i<n:
        if o[i]<0.15:
            j=i
            while j+1<n and o[j+1]<0.15:j+=1
            a=i
            while a>0 and o[a-1]>o[a]+1e-3:a-=1
            b=j
            while b+1<n and o[b+1]>o[b]+1e-3:b+=1
            out.append((a,i,j,b,o[a],o[b]));i=b+1
        else:i+=1
    return out
if __name__=='__main__':
    R=sys.argv[1];A=[];H=[];B=[];lead=[];tot=0;blinkjump=[0,0];chance=[];Yl=[];lens=0
    byc={}
    for f in sorted(glob.glob(R+'/*/motions/*.motion3.json')):
        ch=f.split('/')[-3];c,n,m=load(f)
        z=np.zeros(n);ex=c.get('ParamEyeBallX',z);ey=c.get('ParamEyeBallY',z)
        P=np.stack([ex,ey],1);mv=moves(P,0.004,0.15)
        o=c.get('ParamEyeLOpen',z+1);bl=blinks(o);ax=c.get('ParamAngleX',z);ay=c.get('ParamAngleY',z)
        hm=moves(np.stack([ax,ay],1),0.12,8)
        lens+=n
        for a,b,amp in mv:
            A.append((ch,os.path.basename(f)[:-13],a,b-a,round(float(amp),2)))
            near=any(s-9<=b and e>=a-9 for s,_,_,e,_,_ in bl);blinkjump[0]+=near;blinkjump[1]+=1
            hs=[h[0]-a for h in hm if abs(h[0]-a)<=30]
            if hs:lead.append(min(hs,key=abs))
        cov=np.zeros(n+60)
        for s,_,_,e,_,_ in bl:cov[max(0,s-9):e+9]=1
        chance.append((cov[:n].sum(),n))
        ends=[0]+[b for _,b,_ in mv];st_=[a for a,_,_ in mv]
        H+= [st_[i]-mv[i-1][1] for i in range(1,len(mv))]
        for s,q,r,e,bv,av in bl:B.append((ch,q-s,r-q+1,e-r,round(float(bv),2),round(float(av),2)))
        # lid opening versus eye height, only while not blinking and not smiling, both still
        sm=c.get('ParamEyeLSmile',z)
        ok=(o>0.3)&(sm<0.2)&(np.abs(np.gradient(o))<.003)&(np.abs(np.gradient(ey))<.003)
        for y,v in zip(ey[ok][::15],o[ok][::15]):Yl.append((ch,float(y),float(v)))
        d=byc.setdefault(ch,[0,0,0,[],[]]);d[0]+=n;d[1]+=len(mv);d[2]+=len(bl);d[3]+=[ex.min(),ex.max()];d[4]+=[ey.min(),ey.max()]
    for k,d in byc.items():print(k,'sec',round(d[0]/60),'eye moves',d[1],'blinks',d[2],'X %.2f..%.2f Y %.2f..%.2f'%(min(d[3]),max(d[3]),min(d[4]),max(d[4])))
    q=lambda x:[round(float(v),1) for v in np.percentile(x,[10,25,50,75,90])] if len(x) else None
    for lo,hi in((.15,.4),(.4,.8),(.8,3)):
        x=[a[3] for a in A if lo<=a[4]<hi];print('move size %.2f-%.2f of full range'%(lo,hi),len(x),'frames p10..p90',q(x))
    print('holds frames',q(H),len(H));print('head start minus eye start',q(lead),len(lead),'eyes first %d same(±1) %d head first %d'%(sum(x>1 for x in lead),sum(abs(x)<=1 for x in lead),sum(x<-1 for x in lead)))
    print('eye moves with a blink within 9 frames',blinkjump,'by chance',round(sum(a for a,b in chance)/sum(b for a,b in chance),2))
    print('blinks close/shut/open',[q([b[i] for b in B]) for i in(1,2,3)],len(B))
    Y=np.array([(y,v) for _,y,v in Yl]);
    for lo,hi in((-1.1,-.6),(-.6,-.2),(-.2,.2),(.2,.6),(.6,1.1)):
        k=(Y[:,0]>=lo)&(Y[:,0]<hi);print('eye height %.1f..%.1f'%(lo,hi),k.sum(),'lid open median',q(Y[k,1]) if k.any() else '-')
    json.dump({'moves':A,'blinks':B},open('/tmp/l2d.json','w'))
