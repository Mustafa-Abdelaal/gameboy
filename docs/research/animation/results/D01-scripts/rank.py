import json, glob, sys, collections
mode=sys.argv[1]
files=sorted(glob.glob("/root/scratchD01/out/welt_%s_*.json"%mode))
runs=[]; base=None; clips=None; segs=None
for f in files:
    o=json.load(open(f)); clips=o["clips"]; segs=o["segments"]; base=o["base"]
    runs+=o["runs"]
nseg=collections.Counter(s["group"] for s in segs)
scored={c["name"]:c["scored"] for c in clips}
def mean(err,group,cl=None):
    tot=0;n=0
    for c in scored:
        if cl and c not in cl: continue
        tot+=err.get(c+"|"+group,0); n+=scored[c]*nseg[group]
    return tot/n
for g in ["coat","belt","hair"]:
    print("==",g,"segments",nseg[g],"frozen-at-bind baseline %.1f deg"%mean(base,g))
    off=[r for r in runs if "off" in r["params"]]
    if off: print("   frozen-at-target baseline %.1f"%mean(off[0]["err"],g))
    rs=[r for r in runs if "off" not in r["params"]]
    rs.sort(key=lambda r: mean(r["err"],g))
    for r in rs[:8]:
        p=r["params"][g]; print("   s %.2f d %.2f g %.1f  err %.2f  idle %.2f  attacks %.2f"%(p["s"],p["d"],p["g"],mean(r["err"],g),mean(r["err"],g,["Ani_StandBy","Ani_TeamStandBy"]),mean(r["err"],g,["Ani_Skill01","Ani_Skill02","Ani_MazeAttack01"])))
    # current game defaults
    for (s,d,gg) in [(0.6,0.4,0.2),(0.5,0.3,0.5),(0.35,0.4,0.2),(0.2,0.3,0.5),(1,0.4,0)]:
        m=[r for r in rs if (r["params"][g]["s"],r["params"][g]["d"],r["params"][g]["g"])==(s,d,gg)]
        if m: print("   ref s %.2f d %.2f g %.1f err %.2f"%(s,d,gg,mean(m[0]["err"],g)))
