import sys; sys.path.insert(0,"/home/user/e05")
from common import *
import json
PTS=['LeftHand','RightHand','LeftLowerArm','RightLowerArm','Head','LeftFoot','RightFoot']
def body(ch,clip):
    rot,pos,n=ch.sample(clip); G,P=ch.fk(rot,pos,n,bones=PTS+['Hips'])
    X=np.stack([P[b]-P['Hips']*np.array([1,0,1]) for b in PTS],axis=1)  # keep hips height, drop floor travel
    sp=np.maximum(speed(P,'LeftHand'),speed(P,'RightHand'))
    return X,sp,n
res=[]
for c in HEROES:
    ch=char(c)
    clips=[k for k in ['Ani_Skill01','Ani_Skill02','Ani_Skill03'] if k in ch.clips]
    B={k:body(ch,k) for k in clips}
    for a in clips:
        for b in clips:
            if a==b: continue
            XA,spA,nA=B[a]; XB,spB,nB=B[b]
            pa=int(np.argmax(spA)); pb=int(np.argmax(spB))
            # naive: A until contact+12 frames, B from its first frame
            ia=min(pa+12,nA-1); naive=np.linalg.norm(XA[ia]-XB[0],axis=1).max()
            # best: cut A anywhere after contact+6, enter B anywhere before its strike-8
            best=(9,0,0)
            for i in range(min(pa+6,nA-1),nA):
                for j in range(0,max(1,pb-8)):
                    g=np.linalg.norm(XA[i]-XB[j],axis=1).max()
                    if g<best[0]: best=(g,i,j)
            r=dict(char=c,A=a,B=b,naive=round(float(naive),3),best=round(float(best[0]),3),cutA=best[1],enterB=best[2],A_contact=pa,B_contact=pb)
            res.append(r); print(r)
json.dump(res,open('t4.json','w'),indent=1)
nv=np.array([r['naive'] for r in res]); bs=np.array([r['best'] for r in res])
print('pairs',len(res),'naive median',np.median(nv),'under .2:',(nv<.2).sum(),'over .5:',(nv>.5).sum())
print('best  median',np.median(bs),'under .2:',(bs<.2).sum(),'over .5:',(bs>.5).sum())
