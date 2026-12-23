"""C01: phase breakdown of attack clips sampled by c01_sample.gd. Own code, reads JSON only.
Speeds are scaled to a 1.70 m tall character (head-to-foot at frame 0 scaled to 1.55 m eye-ish height is avoided:
we use head bone height minus the lower foot bone height, scaled so that equals 1.50 m, roughly a 1.70 m person)."""
import json, sys, math, os
FPS=60
MAIN=['hips','spine','chest','upperchest','neck','head','l_shoulder','l_upperarm','l_lowerarm','l_hand',
      'r_shoulder','r_upperarm','r_lowerarm','r_hand','l_upperleg','l_lowerleg','l_foot','r_upperleg','r_lowerleg','r_foot']
def qang(a,b):
    d=abs(sum(x*y for x,y in zip(a,b)))
    d=min(1.0,d/ (math.sqrt(sum(x*x for x in a))*math.sqrt(sum(x*x for x in b))))
    return math.degrees(2*math.acos(d))
def sub(a,b): return [a[0]-b[0],a[1]-b[1],a[2]-b[2]]
def norm(v): return math.sqrt(v[0]**2+v[1]**2+v[2]**2)
def runs(mask):
    out=[];s=None
    for i,m in enumerate(mask+[False]):
        if m and s is None: s=i
        if not m and s is not None: out.append((s,i-1)); s=None
    return out
def analyse(c, still_deg=1.0, rel_thr=0.40):
    P=c['pos']; R=c['rot']; N=c['frames']+1
    if N<6: return None
    H=P['head'][0][1]-min(P['l_foot'][0][1],P['r_foot'][0][1])
    if H<=0: H=1.5
    k=1.50/H
    # limb speeds relative to hips (m/s for a ~1.7 m person)
    sp={}
    for limb in ('r_hand','l_hand','r_foot','l_foot'):
        s=[0.0]
        for f in range(1,N):
            a=sub(P[limb][f],P['hips'][f]); b=sub(P[limb][f-1],P['hips'][f-1])
            s.append(norm(sub(a,b))*k*FPS)
        sp[limb]=s
    pk={l:max(v) for l,v in sp.items()}
    hand='r_hand' if pk['r_hand']>=pk['l_hand'] else 'l_hand'
    foot='r_foot' if pk['r_foot']>=pk['l_foot'] else 'l_foot'
    limb=foot if pk[foot]>1.25*pk[hand] else hand
    v=sp[limb]
    # body: fastest main bone turn per frame
    bm=[0.0]+[max(qang(R[b][f-1],R[b][f]) for b in MAIN if b in R) for f in range(1,N)]
    moving=[x>=still_deg for x in bm]
    mv=[i for i,m in enumerate(moving) if m]
    act0=mv[0] if mv else 0; act1=mv[-1] if mv else N-1
    top=max(v)
    # strikes: local peaks >= rel_thr*top and >= 2 m/s, 10 frames apart
    cand=[i for i in range(1,N-1) if v[i]>=v[i-1] and v[i]>=v[i+1] and v[i]>=max(rel_thr*top,2.0)]
    cand.sort(key=lambda i:-v[i]); pks=[]
    for i in cand:
        if all(abs(i-j)>=10 for j in pks): pks.append(i)
    pks.sort()
    strikes=[]
    for p in pks:
        a=p
        while a>0 and v[a-1]>=0.25*v[p]: a-=1
        b=p
        while b<N-1 and v[b+1]>=0.25*v[p]: b+=1
        strikes.append({'peak':p,'on':a,'off':b,'rise':p-a,'fall':b-p,'speed':round(v[p],1)})
    first=strikes[0] if strikes else None; last=strikes[-1] if strikes else None
    # slow wait right before first strike: frames before onset with limb speed < 1 m/s
    wait=0
    if first:
        i=first['on']-1
        while i>=0 and v[i]<1.0: wait+=1; i-=1
    # hold after the last strike: longest run of body-still frames (<1 deg/frame all main bones) starting within 12 frames after last strike end
    hold=0; hold_at=None
    if last:
        for (s,e) in runs([x<still_deg for x in bm]):
            if last['off']<=s<=last['off']+12 or (s<last['off']<=e):
                L=e-max(s,last['off'])+1
                if L>hold: hold=L; hold_at=max(s,last['off'])
    # hips travel (horizontal)
    h0=P['hips'][0]
    trav=[math.hypot(P['hips'][f][0]-h0[0],P['hips'][f][2]-h0[2])*k for f in range(N)]
    drop=[(h0[1]-P['hips'][f][1])*k for f in range(N)]
    return {'frames':N-1,'limb':limb,'top':round(top,1),'act0':act0,'act1':act1,'strikes':strikes,
            'n':len(strikes),'first_peak':first['peak'] if first else None,'wait':wait,
            'hold':hold,'hold_at':hold_at,'travel_max':round(max(trav),2),'travel_end':round(trav[-1],2),
            'travel_at_first':round(trav[first['peak']],2) if first else None,
            'hips_drop_max':round(max(drop),2),'tail_still':N-1-act1}
if __name__=='__main__':
    import glob
    sel=json.load(open(sys.argv[1]))   # {"file::clip": "class"}
    rows=[]
    cache={}
    for key,cls in sel.items():
        fn,clip=key.split('::')
        if fn not in cache: cache[fn]=json.load(open(fn))['clips']
        c=cache[fn].get(clip)
        if c is None: print('missing',key); continue
        r=analyse(c); r['clip']=os.path.basename(fn).replace('.json','')+'/'+clip; r['class']=cls
        rows.append(r)
    json.dump(rows,open(sys.argv[2],'w'),indent=1)
    for r in rows:
        st=' '.join(f"{s['peak']}({s['rise']}/{s['fall']},{s['speed']})" for s in r['strikes'])
        print(f"{r['class']:6} {r['clip']:45} len {r['frames']:3} act {r['act0']:3}-{r['act1']:3} n{r['n']} first {r['first_peak']} wait {r['wait']:2} hold {r['hold']:2} trav {r['travel_max']}/{r['travel_end']} drop {r['hips_drop_max']} {r['limb']} | {st}")
