"""Timing of hand-made face moves in Star Rail body clips (face bones, 60 keys a second).
python3 -I starrail_faces.py <D02-scripts folder> file_imported.res ...
A move = a stretch where a part's bones turn; it is trimmed to 5-95 % of its travel.  Only turning is exported, not sliding, so timing is real, size is not."""
import sys,math,re,statistics as st; sys.path.insert(0,sys.argv[1]); import godot_res as g
PARTS={'gaze':r'^eye_[LR]$','lids':r'^(eyeup|eyedn|eyeconner)_','brows':r'^(brow|eyebrow)_','mouth':r'^(lip|mouth)','jaw':r'^(DownTeeth|JawdnEnd_M)','head':r'^(Head|Neck)$'}
MIN={'gaze':3,'lids':4,'brows':3,'mouth':4,'jaw':2,'head':4}
def rv(a,b): # rotation vector from a to b, degrees
    ax,ay,az,aw=a; bx,by,bz,bw=b; ax,ay,az=-ax,-ay,-az
    w=aw*bw-ax*bx-ay*by-az*bz; x=aw*bx+ax*bw+ay*bz-az*by; y=aw*by-ax*bz+ay*bw+az*bx; z=aw*bz+ax*by-ay*bx+az*bw
    if w<0:w,x,y,z=-w,-x,-y,-z
    s=math.sqrt(x*x+y*y+z*z); 
    if s<1e-9: return (0,0,0)
    k=math.degrees(2*math.atan2(s,w))/s; return (x*k,y*k,z*k)
CUR={'linear':lambda x:x,'in_out (smoothstep)':lambda x:x*x*(3-2*x),'in_out strong (smootherstep)':lambda x:x**3*(x*(6*x-15)+10),'out (cubic)':lambda x:1-(1-x)**3,'out (quad)':lambda x:1-(1-x)**2,'in (quad)':lambda x:x*x,'in (cubic)':lambda x:x**3}
def inv(f,y):
    a,b=0,1
    for _ in range(40):
        m=(a+b)/2
        if f(m)<y:a=m
        else:b=m
    return a
INV={k:[inv(f,x/20) for x in range(1,20)] for k,f in CUR.items()}
def fit(ts):  # which standard curve passes nearest; times stretched to share the 5 and 95 % points
    if ts[-1]-ts[0]<5: return None
    u=[(t-ts[0])/(ts[-1]-ts[0]) for t in ts]
    e={k:sum((a-(b-v[0])/(v[-1]-v[0]))**2 for a,b in zip(u,v)) for k,v in INV.items()}
    return min(e,key=e.get)
def moves(V,mn):
    n=len(V); m=max(1,len(V[0])//3)
    d=lambda a,b: math.sqrt(sum((x-y)**2 for x,y in zip(a,b))/m)
    sp=[0]+[d(V[i],V[i-1]) for i in range(1,n)]; out=[]; i=1
    while i<n:
        if sp[i]<=.12: i+=1; continue
        j=i; q=0
        while j+1<n and q<3:
            j+=1; q=q+1 if sp[j]<=.12 else 0
        j-=q; a,b=V[i-1],V[j]; net=d(a,b); path=sum(sp[i:j+1]); peak=max(d(a,V[k]) for k in range(i-1,j+1))
        if peak>=mn:
            if net>=.6*peak and net>=mn:   # one-way move
                u=[x-y for x,y in zip(b,a)]; L=sum(x*x for x in u)
                pr=[sum((x-y)*z for x,y,z in zip(V[k],a,u))/L for k in range(i-1,j+1)]
                c=lambda f: next(k+(0 if k==0 or pr[k]==pr[k-1] else (f-pr[k-1])/(pr[k]-pr[k-1])-1) for k in range(len(pr)) if pr[k]>=f)
                t5,t50,t95=c(.05),c(.5),c(.95); pk=pr.index(max(pr))
                out.append(dict(kind='move',s=i-1,t5=i-1+t5,t95=i-1+t95,e=j,dur=j-i+1,d90=t95-t5,half=(t50-t5)/max(t95-t5,1e-6),over=max(pr)-1,under=-min(pr),settle=j-(i-1)-pk if max(pr)>1.03 else 0,size=net,path=path/net,fit=fit([c(x/20) for x in range(1,20)])))
            else: 
                pk=max(range(i-1,j+1),key=lambda k:d(a,V[k])); out.append(dict(kind='outback',s=i-1,e=j,dur=j-i+1,to=pk-i+1,back=j-pk,size=peak))
        i=j+3
    return out
R={p:[] for p in PARTS}; OB={p:[] for p in PARTS}; seq=[]; lr=[]; clips=0; holds=[]
for f in sys.argv[2:]:
    name=f.split('/')[-1].split('_imp')[0]; lib=g.animations(f)
    for cn,c in lib.items():
        tr={}
        for t,p,k in g.tracks(c):
            if t=='rotation_3d': k=list(k); tr[p.split(':')[-1]]=[k[i+2:i+6] for i in range(0,len(k),6)]
        n=round((c.get('length') or 0)*60)+1; M={}
        def sig(rx,side=None):
            bs=[b for b in sorted(tr) if re.search(rx,b) and len(tr[b])>=n-1 and (side is None or b.endswith(side))]
            if not bs: return None
            if side is None: # keep only bones that move
                bs=[b for b in bs if max(math.dist(rv(tr[b][0],q),(0,0,0)) for q in tr[b][::2])>1] or None
                if not bs: return None
            N=min(len(tr[b]) for b in bs); return [sum((rv(tr[b][0],tr[b][k]) for b in bs),()) for k in range(N)]
        for p,rx in PARTS.items():
            V=sig(rx)
            if V: M[p]=moves(V,MIN[p])
        if not any(M.get(p) for p in ('lids','brows','mouth','jaw')): continue
        clips+=1; ev=[]
        for p,ms in M.items():
            for m in ms:
                (R if m['kind']=='move' else OB)[p].append(m); ev.append((m['s'],p,m))
        ev.sort(key=lambda x:x[0]); print(f'== {name} {cn} {n-1}f'); print('   '+'; '.join(f"{p} {m['s']}-{m['e']}"+(f" ob{m['to']}/{m['back']}" if m['kind']!='move' else (f" ov{m['over']:.2f}/{m['settle']}" if m['over']>.03 else '')) for _,p,m in ev if p!='head'))
        for p in ('lids','brows'):
            A,B=sig(PARTS[p],'_L'),sig(PARTS[p],'_R')
            if A and B and len(A[0])==len(B[0]):
                a,b=moves(A,MIN[p]),moves(B,MIN[p])
                for x in a:
                    y=min(b,key=lambda z:abs(z['s']-x['s']),default=None); lr.append((p,name,cn,x['s'],None if y is None else y['s']-x['s'],round(x['size'],1),None if y is None else round(y['size'],1)))
        # groups: lids/brows/mouth/jaw moves whose starts are within 15 frames
        F=[(s,p,m) for s,p,m in ev if p in('lids','brows','mouth','jaw') and m['kind']=='move']; used=set()
        for i,(s,p,m) in enumerate(F):
            if i in used: continue
            grp={p:m}; used.add(i)
            for j in range(i+1,len(F)):
                if F[j][0]-s<=15 and F[j][1] not in grp: grp[F[j][1]]=F[j][2]; used.add(j)
            if len(grp)>=2: seq.append((name,cn,{k:(v['t5'],v['t95']) for k,v in grp.items()},[(m2['s'],m2['e']) for _,q,m2 in ev if q=='gaze' and -20<=m2['s']-s<=20],[(m2['s'],m2['e'],m2['to']) for _,q,m2 in ev if q=='lids' and m2['kind']=='outback' and -20<=m2['s']-s<=20]))
q=lambda v:'n=%d median %.1f (middle half %.1f to %.1f)'%(len(v),st.median(v),*(st.quantiles(v,n=4)[::2] if len(v)>1 else (v[0],v[0])))
print('\nCLIPS',clips)
for p in PARTS:
    r=[m for m in R[p] if m['s']>0 or 1]
    if not r: continue
    print(p,'whole',q([m['dur'] for m in r]),'| 5-95%',q([m['d90'] for m in r]),'| halfway',q([m['half'] for m in r]))
    ov=[m for m in r if m['over']>.03]; print('   overshoot >3 %%: %d of %d'%(len(ov),len(r)),(q([m['over'] for m in ov]),'settle',q([m['settle'] for m in ov])) if ov else '','| wind-up >3 %%: %d'%sum(m['under']>.03 for m in r),'| 1-frame pops:',sum(m['d90']<=1 for m in r),'| out-and-back',len(OB[p]),(q([m['to'] for m in OB[p]]),q([m['back'] for m in OB[p]])) if OB[p] else '')
from collections import Counter
for p in PARTS: print('curve',p,Counter(m['fit'] for m in R[p] if m.get('fit')).most_common())
print('\nCHANGES with 2+ parts',len(seq))
for a in('lids','mouth','jaw'):
    d=[g_[a][0]-g_['brows'][0] for *_,g_,_,_ in seq if a in g_ and 'brows' in g_]
    if d: print(a,'start minus brows',q(d),'same(+-1)',sum(abs(x)<=1 for x in d),'later',sum(x>1 for x in d),'earlier',sum(x<-1 for x in d))
d=[g_['mouth'][0]-g_['lids'][0] for *_,g_,_,_ in seq if 'mouth' in g_ and 'lids' in g_]; print('mouth minus lids',q(d))
print('spread of starts',q([max(v[0] for v in s[2].values())-min(v[0] for v in s[2].values()) for s in seq]),'| all parts',q([max(v[1] for v in s[2].values())-min(v[0] for v in s[2].values()) for s in seq]))
gz=[min(s[3],key=lambda e:abs(e[0]-min(v[0] for v in s[2].values())))[0]-min(v[0] for v in s[2].values()) for s in seq if s[3]]; print('gaze start minus face start',q(gz)) if gz else 0
print('changes with an eye open-close beside them',sum(bool(s[4]) for s in seq))
ok=[x for x in lr if x[4] is not None]; print('LEFT/RIGHT',len(lr),'other side has no move',sum(x[4] is None for x in lr),'same frame',sum(x[4]==0 for x in ok),'within 2',sum(abs(x[4])<=2 for x in ok),'size differs >20 %',sum(abs(x[5]-x[6])>.2*max(x[5],x[6]) for x in ok))
for x in ok:
    if x[4]!=0 or abs(x[5]-x[6])>.2*max(x[5],x[6]): print('   ',x)
