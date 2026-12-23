"""D03 T1 summary: finger curl around every hit mark, length of curl changes, fastest finger turns. Usage: python3 -I a_hits.py t1_all.json"""
import json,sys,numpy as np
d=json.load(open(sys.argv[1]))
F=['Index','Middle','Ring','Little']
deltas=[];speeds=[];trans=[]
for cid,v in d.items():
    for clip,r in v['clips'].items():
        fr=r['frames']; n=len(fr)
        for S in ('Left','Right'):
            c=np.array([np.mean([f[S]['curl'][k] for k in F]) for f in fr])
            seg=np.array([f[S]['seg']['Middle'][0]+f[S]['seg']['Middle'][1] for f in fr])
            sp=np.abs(np.diff(seg))
            if len(sp): speeds.append((sp.max(),cid,clip,S))
            # transitions: runs where curl moves monotonically by >0.2
            dc=np.diff(c); i=0
            while i<len(dc):
                if abs(dc[i])<0.004: i+=1; continue
                sgn=np.sign(dc[i]); j=i
                while j<len(dc) and np.sign(dc[j])==sgn and abs(dc[j])>=0.002: j+=1
                if abs(c[j]-c[i])>=0.2: trans.append((j-i,round(c[j]-c[i],2),cid,clip,S,i))
                i=j
            for m in r['marks']:
                if m<12 or m+12>=n: continue
                w=c[m-12:m+13]
                deltas.append((cid,clip,S,m,np.round(w[[0,6,12,18,24]],2), int(np.argmax(w))-12, round(w[12]-w.min(),2)))
print('hit marks: mean curl (index..little) at -12,-6,0,+6,+12 frames; frame of tightest curl rel. to mark; curl at mark minus window min')
for x in deltas: print(' ',x[0],x[1],x[2][0],x[3],x[4],x[5],x[6])
mm=np.array([x[6] for x in deltas]); print('tighten at mark vs window min: median',np.median(mm),'share >=0.05',np.mean(mm>=0.05))
L=np.array([t[0] for t in trans]); A=np.array([abs(t[1]) for t in trans])
print('curl changes of 0.2 or more: n',len(L),'frames median',np.median(L),'p10',np.percentile(L,10),'p90',np.percentile(L,90))
for lo,hi in ((0.2,0.4),(0.4,0.7),(0.7,2)):
    s=(A>=lo)&(A<hi); print(f'  size {lo}-{hi}: n {s.sum()} frames median {np.median(L[s]) if s.any() else None} p10 {np.percentile(L[s],10) if s.any() else None}')
sp=sorted(speeds,reverse=True); print('fastest middle-finger (MCP+PIP) change per frame, top 8:',[(round(a,1),b,c,d) for a,b,c,d in sp[:8]])
print('median of per-clip max', np.median([s[0] for s in speeds]))
