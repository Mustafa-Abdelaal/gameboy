"""Where does the shut-eye moment sit against a whole-face change, and how often would that happen by chance?
python3 -I l2d_blinkgate.py <folder with l2d_faces.py> <Samples/Resources>"""
import sys,glob,random; sys.path.insert(0,sys.argv[1]); from l2d_faces import *
random.seed(1); hit=n=0; pos=[]; rel=[]; ch0=[]; rows=[]
for ch in ('Haru','Hiyori','Mao','Ren','Mark','Natori'):
    for f in sorted(glob.glob(f'{sys.argv[2]}/{ch}/motions/*.json')):
        meta,cur=load(f); N=int(meta['Duration']*F)+1; V={k:[val(s,p,i/F) for i in range(N)] for k,(p,s) in cur.items() if part(k)}; o=V.get('ParamEyeLOpen'); fm=[]
        for k,v in V.items():
            p=part(k)
            if p not in('lids','brows','mouth') or 'Open' in k and p=='lids': continue
            for m in moves(v,MIN[p]*.03):
                if abs(m['b']-m['a'])>=MIN[p]: m.update(p=p,k=k); fm.append(m)
        fm.sort(key=lambda m:m['t5']); i=0
        while i<len(fm):
            g=[m for m in fm[i:] if m['t5']-fm[i]['t5']<=24]; i+=len(g)
            if len({m['p'] for m in g})<2 or not o: continue
            a,b=int(g[0]['t5']),int(max(m['t95'] for m in g)); w=b-a; test=lambda a:max(o[max(0,a-15):a+1])>.5 and min(o[max(0,a-12):a+w+1])<.3
            n+=1; ok=test(a); hit+=ok
            c=[test(random.randrange(0,max(1,N-w))) for _ in range(400)]; ch0.append(sum(c)/400)
            if ok:
                q=[x for x in range(max(0,a-12),b+1) if o[x]<.3]; first=q[0]; run=[x for x in q if x-first==q.index(x)]
                mid=(run[0]+run[-1])/2; pos.append(mid-a); rel.append((mid-a)/w if w else 0)
                rows.append((ch,f.split('/')[-1],a,b,run[0],run[-1]))
print('changes',n,'with a shut eye',hit,'expected by chance',round(sum(ch0),1)); print('shut middle minus change start, frames',show(pos)); print('as a share of the change',show(rel))
for r in rows: print(*r)
