"""Second pass on the Live2D samples: curve type, overshoot, wind-up, closed eyes under a change, how long an expression stays, by emotion.
python3 -I l2d_more.py <folder with l2d_faces.py> <Samples/Resources>"""
import sys,glob,os; from collections import Counter,defaultdict; sys.path.insert(0,sys.argv[1]); from l2d_faces import *
CUR={'linear':lambda x:x,'in_out (smoothstep)':lambda x:x*x*(3-2*x),'in_out strong':lambda x:x**3*(x*(6*x-15)+10),'out (cubic)':lambda x:1-(1-x)**3,'out (quad)':lambda x:1-(1-x)**2,'in (quad)':lambda x:x*x,'in (cubic)':lambda x:x**3}
def inv(f,y):
    a,b=0,1
    for _ in range(40):
        m=(a+b)/2
        if f(m)<y:a=m
        else:b=m
    return a
INV={k:[inv(f,x/20) for x in range(1,20)] for k,f in CUR.items()}
def fit(v,i,j):
    A=v[j]-v[i]; ts=[]; k=i
    for x in range(1,20):
        while (v[k]-v[i])/A<x/20: k+=1
        a=(v[k-1]-v[i])/A; b=(v[k]-v[i])/A; ts.append(k-1+(x/20-a)/(b-a))
    if ts[-1]-ts[0]<5: return None
    u=[(t-ts[0])/(ts[-1]-ts[0]) for t in ts]; e={k:sum((a-(b-w[0])/(w[-1]-w[0]))**2 for a,b in zip(u,w)) for k,w in INV.items()}; return min(e,key=e.get)
fits=defaultdict(Counter); ov=defaultdict(list); wu=defaultdict(list); N=Counter(); closed=[0,0]; stay=[]; emo=defaultdict(lambda:defaultdict(list))
for ch in ('Haru','Hiyori','Mao','Ren','Mark','Natori'):
    for f in sorted(glob.glob(f'{sys.argv[2]}/{ch}/motions/*.json')):
        meta,cur=load(f); n=int(meta['Duration']*F)+1; V={k:[val(s,p,i/F) for i in range(n)] for k,(p,s) in cur.items() if part(k)}; allm=[]
        for k,v in V.items():
            p=part(k); small=moves(v,MIN[p]*.03); big=[m for m in small if abs(m['b']-m['a'])>=MIN[p]]
            for m in big:
                if 'Open' in k and p=='lids': continue
                m.update(p=p,k=k); allm.append(m); N[p]+=1; c=fit(v,m['s'],m['e']); 
                if c: fits[p][c]+=1
                A=m['b']-m['a']
                nx=[x for x in small if 0<=x['s']-m['e']<=3 and (x['b']-x['a'])*A<0]
                if nx:
                    r=abs(nx[0]['b']-nx[0]['a'])/abs(A)
                    if .03<=r<=.4: ov[p].append((r,nx[0]['e']-nx[0]['s']))
                pv=[x for x in small if 0<=m['s']-x['e']<=3 and (x['b']-x['a'])*A<0]
                if pv:
                    r=abs(pv[-1]['b']-pv[-1]['a'])/abs(A)
                    if .03<=r<=.4: wu[p].append((r,pv[-1]['e']-pv[-1]['s']))
        # changes: groups of lids/brows/mouth moves; does an eye-open value fall under 0.3 between 10 before and arrival, having been over 0.5 before?
        fm=sorted([m for m in allm if m['p'] in('lids','brows','mouth')],key=lambda m:m['t5']); i=0; ends=[]
        while i<len(fm):
            g=[m for m in fm[i:] if m['t5']-fm[i]['t5']<=24]; i+=len(g)
            if len({m['p'] for m in g})<2: continue
            a,b=int(g[0]['t5']),int(max(m['t95'] for m in g)); o=V.get('ParamEyeLOpen')
            closed[0]+=1
            if o and max(o[max(0,a-15):a+1])>.5 and min(o[max(0,a-12):b+1])<.3: closed[1]+=1
            if ends: stay.append(a-ends[-1])
            ends.append(b); d=dict((m['k'].replace('Param',''),m['b']-m['a']) for m in g)
            w=sum(v for k,v in d.items() if k.startswith('Brow') and k.endswith('Y')); mf=d.get('MouthForm',0)
            lab='smile (mouth corners up)' if mf>.4 else 'frown (mouth corners down)' if mf<-.4 else 'brows up' if w>.3 else 'brows down' if w<-.3 else 'other'
            for q in('lids','brows','mouth'):
                x=[m['e']-m['s'] for m in g if m['p']==q]
                if x: emo[lab][q].append(max(x))
print('curve nearest to each move'); [print(' ',p,sum(c.values()),c.most_common()) for p,c in fits.items()]
print('overshoot: a move back of 3 to 40 % of its size straight after'); [print(' ',p,len(ov[p]),'of',N[p],'size %',show([100*a for a,b in ov[p]]),'frames',show([b for a,b in ov[p]])) for p in N]
print('wind-up: a move the other way of 3 to 40 % straight before'); [print(' ',p,len(wu[p]),'of',N[p],show([100*a for a,b in wu[p]]),show([b for a,b in wu[p]])) for p in N]
print('changes that pass through shut eyes (12 frames before to the arrival):',closed[1],'of',closed[0]); print('from one change arriving to the next starting:',show(stay))
for l,d in emo.items(): print(l); [print('   ',q,show(x)) for q,x in d.items()]
