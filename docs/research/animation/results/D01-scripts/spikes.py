import json, math, sys
o=json.load(open("/root/scratchD01/out/welt_dump.json"))
S=o["series"]; segs=o["segments"]
def ang(a,b):
    d=max(-1,min(1,a[0]*b[0]+a[1]*b[1]+a[2]*b[2])); return math.degrees(math.acos(d))
clip=sys.argv[1]; thr=float(sys.argv[2])
c=[c for c in S["clips"] if c["name"]==clip][0]; a,n=c["start"],c["frames"]
names=["REF"]+["frozen"]+["%g/%g/%g"%(r["params"]["coat"]["s"],r["params"]["coat"]["d"],r["params"]["coat"]["g"]) for r in o["runs"][1:]]
for name,ser in zip(names,[S["ref"]]+S["sims"]):
    ev=[]
    for i,s in enumerate(segs):
        for f in range(1,n):
            v=ang(ser[a+f-1][i],ser[a+f][i])
            if v>thr: ev.append((f,s["chain"],s["k"],round(v)))
    print(name, len(ev), ev[:8])
