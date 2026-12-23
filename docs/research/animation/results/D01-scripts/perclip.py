import json, glob, sys, collections
mode=sys.argv[1]; group=sys.argv[2]
want=[tuple(map(float,x.split(","))) for x in sys.argv[3:]]
runs=[]
for f in sorted(glob.glob("/root/scratchD01/out/welt_%s_*.json"%mode)):
    o=json.load(open(f)); clips=o["clips"]; segs=o["segments"]; base=o["base"]; runs+=o["runs"]
nseg=collections.Counter(s["group"] for s in segs)[group]
off=[r for r in runs if "off" in r["params"]][0]
hdr="%-20s %6s %6s"%("clip","bind","target")+"".join(" %13s"%("%g/%g/%g"%w) for w in want)
print(hdr)
for c in clips:
    n=c["scored"]*nseg; k=c["name"]+"|"+group
    row="%-20s %6.1f %6.1f"%(c["name"],base[k]/n,off["err"][k]/n)
    for w in want:
        r=[r for r in runs if "off" not in r["params"] and (r["params"][group]["s"],r["params"][group]["d"],r["params"][group]["g"])==w][0]
        row+=" %13.1f"%(r["err"][k]/n)
    print(row)
