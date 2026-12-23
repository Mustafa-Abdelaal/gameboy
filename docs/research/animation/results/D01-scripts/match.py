import sys, numpy as np, collections
sys.path.insert(0,'/root/scratchD01/py')
from a06feat import analyse
res=analyse(sys.argv[1])
for g in ["coat","belt","hair"]:
    ref={(f["clip"],f["chain"],f["k"]):f for f in res["REF"][g]}
    rows=[]
    for k,G in res.items():
        if k=="REF": continue
        fs=[f for f in G[g] if (f["clip"],f["chain"],f["k"]) in ref]
        if not fs: continue
        ratio=np.median([f["swing"]/max(ref[(f["clip"],f["chain"],f["k"])]["swing"],1) for f in fs])
        logr=np.median([abs(np.log(max(f["swing"],0.5)/max(ref[(f["clip"],f["chain"],f["k"])]["swing"],0.5))) for f in fs])
        lag=np.median([f["lag"] for f in fs])
        vmx=np.percentile([f["vmax"] for f in fs],95)
        rows.append((logr,ratio,lag,vmx,k))
    rows.sort()
    rl=np.median([f["lag"] for f in res["REF"][g]]); rv=np.percentile([f["vmax"] for f in res["REF"][g]],95)
    print("==",g,"REF lag %.0f  vmax95 %.1f  n=%d"%(rl,rv,len(ref)))
    for r in rows[:10]: print("   s %.2f d %.2f g %.1f  |log ratio| %.2f  swing x%.2f  lag %.0f  vmax95 %.1f"%(r[4][0],r[4][1],r[4][2],r[0],r[1],r[2],r[3]))
    for want in [(0.75,0.4,0.2),(0.5,0.3,0.5),(0.35,0.4,0.2),(0.2,0.3,0.5)]:
        m=[r for r in rows if r[4]==want]
        if m: r=m[0]; print("   game-like s %.2f d %.2f g %.1f  |log ratio| %.2f  swing x%.2f  lag %.0f  vmax95 %.1f  rank %d"%(r[4][0],r[4][1],r[4][2],r[0],r[1],r[2],r[3],rows.index(r)+1))
