import sys,cv2,numpy as np,collections
sys.path.insert(0,sys.argv[1]); from shots import SEQ
rows=[]; allshots=[]
for k,(clip,s,e,hit,starts,sizes,ph) in SEQ.items():
    sizes=sizes.split(); ph=ph.split(); assert len(sizes)==len(starts)==len(ph),(k,len(sizes),len(starts),len(ph))
    cap=cv2.VideoCapture(f'clips/{clip}.mp4'); fps=cap.get(5)
    cap.set(1,int((s-0.4)*fps) if s>0.4 else 0); i0=int(cap.get(1)); G=[];T=[]
    while i0+len(G) < int((e+0.4)*fps):
        ok,f=cap.read()
        if not ok: break
        G.append(cv2.cvtColor(cv2.resize(f,(320,180)),cv2.COLOR_BGR2GRAY)); T.append(cv2.resize(f,(64,36),interpolation=cv2.INTER_AREA).astype(np.float32))
    n=len(G); d=[0]+[float(np.abs(T[i]-T[i-1]).mean()) for i in range(1,n)]
    # snap each cut to the biggest picture change within 3 frames
    cuts=[s]
    for t in starts[1:]:
        c=int(round(t*fps))-i0; lo,hi=max(1,c-2),min(n-1,c+3)
        j=max(range(lo,hi),key=lambda x:d[x]); cuts.append((j+i0)/fps)
    cuts.append(min(e,(i0+n)/fps))
    print(f'## {k} {clip} {s}-{e} hit@{hit}')
    for q in range(len(starts)):
        a,b=int(cuts[q]*fps)-i0+2,int(cuts[q+1]*fps)-i0-1
        sh=[];sc=[];held=[]
        for i in range(max(1,a),min(n,b)):
            held.append(d[i]<1.0)
            p=cv2.goodFeaturesToTrack(G[i-1],200,0.01,5)
            if p is None or len(p)<12: continue
            qq,st,_=cv2.calcOpticalFlowPyrLK(G[i-1],G[i],p,None,winSize=(21,21),maxLevel=3)
            ok=st.ravel()==1
            if ok.sum()<10: continue
            m,inl=cv2.estimateAffinePartial2D(p[ok],qq[ok],ransacReprojThreshold=1.0)
            if m is None or inl.sum()<0.3*len(inl): continue
            c=np.array([160,90,1.0]); sh.append(np.linalg.norm(m@c-c[:2])/320*100); sc.append((np.hypot(m[0,0],m[1,0])-1)*100)
        L=cuts[q+1]-cuts[q]
        ms=float(np.median(sh)) if sh else float('nan'); mz=float(np.median(sc)) if sc else float('nan')
        cam='?' if not sh else ('still' if ms<0.12 and abs(mz)<0.12 else ('zoom/push in' if mz>=0.12 and ms<0.6 else ('zoom/pull out' if mz<=-0.12 and ms<0.6 else 'travel')))
        hs=float(np.mean(held)) if held else 0
        print(f'{q+1:2d} {cuts[q]-s:5.2f}-{cuts[q+1]-s:5.2f} len {L:4.2f} {sizes[q]:4s} {ph[q]} cam {cam:13s} shift {ms:4.2f}% zoom {mz:5.2f}% held {hs:.2f}')
        allshots.append(dict(k=k,L=L,size=sizes[q],ph=ph[q],cam=cam,held=hs,a=cuts[q],b=cuts[q+1],hit=hit,s=s,e=cuts[-1],q=q,n=len(starts)))
# pooled numbers
L=[x['L'] for x in allshots]; print('\nSHOTS',len(L),'median',np.median(L),'mean',np.mean(L),'min',min(L),'max',max(L),'p25',np.percentile(L,25),'p75',np.percentile(L,75))
for p in 'SACR': v=[x['L'] for x in allshots if x['ph']==p]; print(p,'shots',len(v),'median len',round(float(np.median(v)),2))
print('cam share by shots',collections.Counter(x['cam'] for x in allshots))
tot=sum(L); print('cam share by time',{c:round(sum(x['L'] for x in allshots if x['cam']==c)/tot,2) for c in set(x['cam'] for x in allshots)})
print('sizes',collections.Counter(x['size'] for x in allshots))
print('\nper sequence: dur, shots, median len, share before/at/after contact-time, share by phase S A C R, hit time share')
B=[];A=[]
for k,(clip,s,e,hit,starts,*_) in SEQ.items():
    xs=[x for x in allshots if x['k']==k]; D=xs[-1]['e']-s
    ph={p:sum(x['L'] for x in xs if x['ph']==p)/D for p in 'SACR'}
    before=(hit-s)/D
    hs=[x for x in xs if x['a']<=hit<x['b']][0]
    print(f"{k:5s} {D:5.1f}s {len(xs):2d} med {np.median([x['L'] for x in xs]):.2f} min {min(x['L'] for x in xs):.2f} before {before:.2f} after {1-before:.2f} | S {ph['S']:.2f} A {ph['A']:.2f} C {ph['C']:.2f} R {ph['R']:.2f} | cut->hit {hit-hs['a']:.2f}s hit->cut {hs['b']-hit:.2f}s")
    B.append(before)
print('median hit position',np.median(B))
# size change at cuts
order={'ECU':0,'CU':1,'MCU':2,'MS':3,'FS':4,'WS':5,'EWS':6}
st=[]
for k in SEQ:
    xs=[x for x in allshots if x['k']==k]
    for a,b in zip(xs,xs[1:]): st.append(abs(order[a['size']]-order[b['size']]))
print('size steps at cuts',collections.Counter(st),'first shot sizes',collections.Counter([x['size'] for x in allshots if x['q']==0]),'last shot sizes',collections.Counter([x['size'] for x in allshots if x['q']==x['n']-1]))
ls=[x for x in allshots if x['q']==x['n']-1]; print('last shot len median',np.median([x['L'] for x in ls]),'cam',collections.Counter(x['cam'] for x in ls))
for p in 'SACR': print(p,'still share',round(np.mean([x['cam']=='still' for x in allshots if x['ph']==p]),2))

X=[x for x in allshots if x['L']>0.04]
L=[x['L'] for x in X]; print('CLEAN shots',len(L),'median',round(float(np.median(L)),2),'mean',round(float(np.mean(L)),2),'p10',round(float(np.percentile(L,10)),2),'p25',round(float(np.percentile(L,25)),2),'p75',round(float(np.percentile(L,75)),2),'p90',round(float(np.percentile(L,90)),2),'max',round(max(L),2))
print('shots under 0.5s',sum(l<0.5 for l in L),'under 1s',sum(l<1 for l in L),'over 2s',sum(l>2 for l in L))
for th in (0.12,0.3,0.6):
    import math
