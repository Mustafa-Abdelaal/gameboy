"""Measure face timing in Live2D's official sample motions (hand-keyed anime faces).
usage: python3 -I l2d_faces.py <Samples/Resources folder> > out.txt     (frames are at 60 a second)"""
import json,glob,os,sys,statistics as st
F=60
def load(path):
    d=json.load(open(path)); out={}
    for c in d['Curves']:
        if c['Target']!='Parameter': continue
        s=c['Segments']; pts=[(s[0],s[1])]; segs=[]; i=2
        while i<len(s):
            t=int(s[i])
            if t==1: p=[(s[i+1],s[i+2]),(s[i+3],s[i+4]),(s[i+5],s[i+6])]; i+=7
            else: p=[(s[i+1],s[i+2])]; i+=3
            segs.append((t,pts[-1],p)); pts.append(p[-1])
        out[c['Id']]=(pts,segs)
    return d['Meta'],out
def val(segs,pts,t):
    if t<=pts[0][0] or not segs: return pts[0][1]
    for ty,a,p in segs:
        b=p[-1]
        if t<=b[0]:
            if b[0]==a[0]: return b[1]
            if ty==0: u=(t-a[0])/(b[0]-a[0]); return a[1]+u*(b[1]-a[1])
            if ty==2: return a[1] if t<b[0] else b[1]
            if ty==3: return b[1]
            lo,hi=0,1
            for _ in range(30):
                u=(lo+hi)/2; x=(1-u)**3*a[0]+3*(1-u)**2*u*p[0][0]+3*(1-u)*u*u*p[1][0]+u**3*b[0]
                if x<t: lo=u
                else: hi=u
            return (1-u)**3*a[1]+3*(1-u)**2*u*p[0][1]+3*(1-u)*u*u*p[1][1]+u**3*b[1]
    return pts[-1][1]
PART=[('lids',('EyeLOpen','EyeROpen','EyeLSmile','EyeRSmile','EyeForm','EyeLForm','EyeRForm','EyeBlink')),
      ('brows',('BrowLY','BrowRY','BrowLX','BrowRX','BrowLAngle','BrowRAngle','BrowLForm','BrowRForm')),
      ('mouth',('MouthForm','MouthUp','MouthDown','MouthAngry')),
      ('jaw',('MouthOpenY','A')),('gaze',('EyeBallX','EyeBallY')),('head',('AngleX','AngleY','AngleZ'))]
MIN={'lids':.3,'brows':.3,'mouth':.4,'jaw':.25,'gaze':.25,'head':5}
def part(pid):
    k=pid.replace('Param','')
    for p,ids in PART:
        if k in ids: return p
def moves(v,minamp):
    """runs of one direction; returns start,end (5 % and 95 % of the way), t10,t50,t90, from, to, peak speed place"""
    out=[]; i=0; n=len(v); eps=minamp*.004
    while i<n-1:
        if abs(v[i+1]-v[i])<=eps: i+=1; continue
        s=1 if v[i+1]>v[i] else -1; j=i+1
        while j<n-1 and (v[j+1]-v[j])*s>eps: j+=1
        amp=v[j]-v[i]
        if abs(amp)>=minamp:
            def at(q):
                for k in range(i,j+1):
                    if (v[k]-v[i])/amp>=q:
                        a=(v[k-1]-v[i])/amp if k>i else 0; b=(v[k]-v[i])/amp
                        return k-1+(q-a)/(b-a) if k>i and b>a else k
            sp=[abs(v[k+1]-v[k]) for k in range(i,j)]
            out.append(dict(s=i,e=j,t5=at(.05),t10=at(.1),t50=at(.5),t90=at(.9),t95=at(.95),a=v[i],b=v[j],pk=(sp.index(max(sp))+.5)/len(sp)))
        i=j
    return out
def pct(x,q):
    x=sorted(x); 
    if not x: return float('nan')
    k=(len(x)-1)*q; f=int(k); return x[f]+(x[min(f+1,len(x)-1)]-x[f])*(k-f)
def show(x): return f"n={len(x):3d} median {pct(x,.5):5.1f}  middle half {pct(x,.25):5.1f}..{pct(x,.75):5.1f}  range {min(x):.1f}..{max(x):.1f}" if x else 'n=0'
if __name__=='__main__':
    root=sys.argv[1]; allm=[]; changes=[]; blinks=[]; asym=[]; asymw=[]; holds=[]; over=[]
    for ch in ('Haru','Hiyori','Mao','Ren','Mark','Natori'):
        for f in sorted(glob.glob(f'{root}/{ch}/motions/*.json')):
            meta,cur=load(f); name=os.path.basename(f).split('.')[0]; n=int(meta['Duration']*F)+1
            V={k:[val(s,p,i/F) for i in range(n)] for k,(p,s) in cur.items() if part(k)}
            M=[]; bl=[]
            for k,v in V.items():
                p=part(k); ms=moves(v,MIN[p])
                if k in('ParamEyeLOpen','ParamEyeROpen'):
                    keep=[]; i=0
                    while i<len(ms):
                        m=ms[i]
                        if m['b']<.15 and m['a']>.3:
                            r=[x for x in ms[i+1:] if x['b']>.3 and x['s']>=m['e']]
                            if r and r[0]['e']-m['s']<=40 and r[0]['s']-m['e']<=20:
                                if k=='ParamEyeLOpen': bl.append((m['s'],m['e'],r[0]['s'],r[0]['e'],m['a'],r[0]['b']))
                                i=ms.index(r[0])+1; continue
                        keep.append(m); i+=1
                    ms=keep
                for m in ms: m.update(p=p,k=k.replace('Param',''),clip=name); M.append(m)
            blinks+= [(name,)+b for b in bl]; allm+=M
            # left against right
            for k in V:
                if 'L' in k and k.replace('L','R',1) in V and part(k) in('lids','brows'):
                    r=k.replace('L','R',1); kk=k.replace('Param','')
                    for a in [m for m in M if m['k']==kk]:
                        c=[m for m in M if m['k']==r.replace('Param','') and abs(m['s']-a['s'])<=15 and (m['b']-m['a'])*(a['b']-a['a'])>0]
                        if c: c=min(c,key=lambda m:abs(m['s']-a['s'])); asym.append(c['s']-a['s']); asymw.append(abs(c['b']-a['b']))
            # expression changes: at least two of lids, brows, mouth, jaw start within 24 frames
            face=sorted([m for m in M if p and m['p'] in('lids','brows','mouth','jaw')],key=lambda m:m['t5'])
            i=0
            while i<len(face):
                g=[m for m in face[i:] if m['t5']-face[i]['t5']<=24]
                ps={m['p'] for m in g}
                if len(ps)>=2:
                    t0=g[0]['t5']; row=dict(clip=name,ch=ch,t0=t0)
                    for q in ('lids','brows','mouth','jaw'):
                        x=[m for m in g if m['p']==q]
                        if x: row[q]=(min(m['t5'] for m in x),max(m['t95'] for m in x),max(m['t95']-m['t5'] for m in x))
                    for q in('gaze','head'):
                        x=[m for m in M if m['p']==q and -30<=m['t5']-t0<=24]
                        if x: row[q]=(min(m['t5'] for m in x),max(m['t95'] for m in x),0)
                    end=max(m['t95'] for m in g); row['end']=end
                    row['blink']=[b for b in bl if t0-12<=b[0]<=end]
                    row['desc']=' '.join(f"{m['k']}:{m['a']:.1f}>{m['b']:.1f}@{m['t5']:.0f}-{m['t95']:.0f}" for m in g if 'R' not in m['k'][:5])
                    changes.append(row); i+=len(g)
                else: i+=1
            # holds: 60 frames or more in which no face part moves by its minimum amount
            face_m=sorted([(m['s'],m['e']) for m in M if m['p'] in('lids','brows','mouth','jaw')]); t=0
            for a,b in face_m+[(n-1,n-1)]:
                if a-t>=60:
                    r=dict(clip=name,a=t,b=a)
                    for q,ids in PART:
                        rg=[max(V[k][t:a+1])-min(V[k][t:a+1]) for k in V if part(k)==q and not(q=='lids' and 'Open' in k)]
                        r[q]=max(rg) if rg else 0
                    r['blinks']=sum(1 for x in bl if t<=x[0]<=a); holds.append(r)
                t=max(t,b)
    print('== single moves: frames from 5 % to 95 % of the way, key to key, and where the fastest frame sits (0 start, 1 end)')
    for q,_ in PART:
        x=[m for m in allm if m['p']==q]
        print(f"{q:6s} 5-95: {show([m['t95']-m['t5'] for m in x])}\n       key to key: {show([m['e']-m['s'] for m in x])}\n       half-way place in time: {show([100*(m['t50']-m['s'])/(m['e']-m['s']) for m in x])} (50 = even, under 50 = fast start)")
    print('== opening against closing, brows and mouth: away from 0 (onset) against back toward 0 (fade), key to key')
    for q in('lids','brows','mouth','jaw'):
        on=[m['e']-m['s'] for m in allm if m['p']==q and 'Open' not in m['k'] or m['p']==q=='jaw' and 1]
        x=[m for m in allm if m['p']==q and not(q=='lids' and 'Open' in m['k'])]
        print(q,'onset',show([m['e']-m['s'] for m in x if abs(m['b'])>abs(m['a'])])); print(q,'fade ',show([m['e']-m['s'] for m in x if abs(m['b'])<abs(m['a'])]))
    print('== expression changes',len(changes))
    import itertools
    for a,b in itertools.combinations(('gaze','head','lids','brows','mouth','jaw'),2):
        d=[c[b][0]-c[a][0] for c in changes if a in c and b in c]
        if len(d)>4: print(f"{b} start after {a}: {show(d)}; same frame (within 1) {sum(abs(x)<=1 for x in d)}, {b} later {sum(x>1 for x in d)}, {a} later {sum(x<-1 for x in d)}")
    print('spread between the first and last part start:',show([max(c[q][0] for q in('lids','brows','mouth','jaw') if q in c)-c['t0'] for c in changes]))
    print('first start to last arrival:',show([c['end']-c['t0'] for c in changes]))
    wb=[c for c in changes if c['blink']]; print('changes with a blink starting between 12 before and the arrival:',len(wb),'of',len(changes)); print('blink start minus change start:',show([c['blink'][0][0]-c['t0'] for c in wb]))
    print('== blinks',len(blinks)); 
    for nm,ix in(('close',(1,2)),('shut',(2,3)),('open',(3,4)),('whole',(1,4))): print(nm,show([b[ix[1]]-b[ix[0]] for b in blinks]))
    print('== left against right: start difference (frames)',show([abs(x) for x in asym]),'; same frame',sum(x==0 for x in asym)); print('end value difference',show(asymw),'; over 0.05:',sum(x>.05 for x in asymw))
    print('== holds of 60 frames or more',len(holds),'length',show([h['b']-h['a'] for h in holds]))
    for q in('gaze','head','lids','brows','mouth','jaw'): print(q,'movement in the hold',show([h[q] for h in holds]),'; still (under 0.02, head under 0.5):',sum(h[q]<(.5 if q=='head' else .02) for h in holds))
    print('holds with at least one blink:',sum(h['blinks']>0 for h in holds))
    print('== list of changes');
    for c in changes: print(c['clip'],f"t0={c['t0']:.0f}",{q:round(c[q][0]-c['t0'],1) for q in('gaze','head','lids','brows','mouth','jaw') if q in c},'end',round(c['end']-c['t0']),'blink',[b[0]-round(c['t0']) for b in c['blink']],'|',c['desc'])
