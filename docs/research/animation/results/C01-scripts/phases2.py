import json,sys,os
import os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from phases import analyse
rows=[]; cache={}
sel=json.load(open(sys.argv[1]))
for key,cls in sel.items():
    fn,clip=key.split('::')
    if fn not in cache: cache[fn]=json.load(open(fn))['clips']
    c=cache[fn][clip]
    from phases import qang, MAIN, sub, norm
    r=analyse(c)
    P=c['pos'];R=c['rot'];N=c['frames']+1
    bm=[0.0]+[max(qang(R[b][f-1],R[b][f]) for b in MAIN) for f in range(1,N)]
    if not r['strikes']: 
        rows.append(dict(clip=os.path.basename(fn)[:-5]+'/'+clip,cls=cls,frames=N-1)); continue
    m=max(r['strikes'],key=lambda s:s['speed'])
    # quiet: first frame after peak with body<3, then run length of body<3 (allow 2-frame blips)
    q0=None
    for f in range(m['peak'],N):
        if bm[f]<3: q0=f; break
    ql=0
    if q0 is not None:
        f=q0; blip=0
        while f<N and (bm[f]<3 or blip<2):
            blip = blip+1 if bm[f]>=3 else 0
            f+=1
        ql=f-q0-blip
    # pre-strike slow valley: within 30 frames before onset, frames with limb speed below 20% of peak
    limb=r['limb']
    v=[0.0]
    for f in range(1,N):
        a=sub(P[limb][f],P['hips'][f]); b=sub(P[limb][f-1],P['hips'][f-1]); v.append(norm(sub(a,b)))
    pkv=v[m['peak']]
    valley=sum(1 for f in range(max(0,m['on']-30),m['on']) if v[f]<0.2*pkv)
    out=dict(clip=os.path.basename(fn)[:-5]+'/'+clip,cls=cls,frames=N-1,first=r['first_peak'],main=m['peak'],rise=m['rise'],fall=m['fall'],
             speed=m['speed'],n=r['n'],valley30=valley,settle=(q0-m['peak']) if q0 else None,quiet=ql,
             ret=(r['act1']-(q0+ql)) if q0 else None,tail=r['tail_still'],limb=limb,travel=r['travel_max'],drop=r['hips_drop_max'],
             peak_body=round(bm[m['peak']],1))
    rows.append(out)
json.dump(rows,open(sys.argv[2],'w'),indent=1)
print(f"{'class':6} {'clip':44} len first main r/f  speed n valley settle quiet ret tail travel drop")
for o in rows:
    if 'main' not in o: print(f"{o['cls']:6} {o['clip']:44} {o['frames']:3} (no strike over 2 m/s)"); continue
    print(f"{o['cls']:6} {o['clip']:44} {o['frames']:3} {o['first']:4} {o['main']:4} {o['rise']}/{o['fall']:<2} {o['speed']:5} {o['n']} {o['valley30']:5} {str(o['settle']):>5} {o['quiet']:4} {str(o['ret']):>4} {o['tail']:3} {o['travel']:5} {o['drop']}")
