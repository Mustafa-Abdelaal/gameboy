import json, math, statistics as st, sys
o=json.load(open("/root/scratchD01/out/welt_dump.json"))
S=o["series"]; segs=o["segments"]; sp=o["seg_parent"]
runs=o["runs"]
names=["frozen"]+["%g/%g/%g"%(r["params"]["coat"]["s"],r["params"]["coat"]["d"],r["params"]["coat"]["g"]) for r in runs[1:]]
def ang(a,b):
    d=max(-1,min(1,a[0]*b[0]+a[1]*b[1]+a[2]*b[2])); return math.degrees(math.acos(d))
def qang(p,q):
    d=abs(sum(x*y for x,y in zip(p,q))); d=min(1,d); return math.degrees(2*math.acos(d))
groups=sorted(set(s["group"] for s in segs))
clips=S["clips"]
which=sys.argv[1:] or [c["name"] for c in clips]
for c in clips:
    if c["name"] not in which: continue
    a,n=c["start"],c["frames"]
    print("=== %s (%d frames)"%(c["name"],n))
    for g in groups:
        idx=[i for i,s in enumerate(segs) if s["group"]==g]
        pi=sp[idx[0]]
        body=[0]+[qang(S["pq"][a+f-1][pi],S["pq"][a+f][pi]) for f in range(1,n)]
        bpk=max(range(n),key=lambda f: body[f])
        rows=[]
        for name,ser in [("REF(keyed)",S["ref"])]+list(zip(names,S["sims"])):
            peaks=[];lags=[];calms=[];swings=[];vmax=[];hold=[]
            for i in idx:
                hang=[S["sims"][0][a+f][i] for f in range(n)]
                d=[ser[a+f][i] for f in range(n)]
                sw=[ang(d[f],hang[f]) for f in range(n)]
                v=[0]+[ang(d[f-1],d[f]) for f in range(1,n)]
                w=range(bpk,min(n,bpk+90))
                pk=max(w,key=lambda f:v[f]); lags.append(pk-bpk)
                swings.append(max(sw[f] for f in w))
                vmax.append(max(v))
                calm=bpk
                for f in w:
                    if v[f]>0.5: calm=f
                calms.append(calm-bpk)
            rows.append("   %-12s %-5s swing %5.1f  vel-lag %4.1f  calm %4.1f  max-speed %5.1f"%(name,g,st.median(swings),st.median(lags),st.median(calms),max(vmax)))
        print("  %s: body peak frame %d (%.1f deg/frame)"%(g,bpk,body[bpk]))
        print("\n".join(rows))
