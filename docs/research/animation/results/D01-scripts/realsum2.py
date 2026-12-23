import json, sys, statistics as st
for m in sys.argv[1:]:
    R=json.load(open(f"/root/scratchD01/out/real4_{m}.json"))
    print("=====",m)
    groups=sorted({g for v in R.values() for c in v.values() for g in c})
    for g in groups:
        print("  --",g,"  idle-swing | attack swing max (median of clips) | spikes>30deg/frame per 1000 chain-frames | worst speed | Die end dev | poke-through worst cm, share>1cm")
        for vn,v in R.items():
            idle=v.get("Ani_StandBy",{}).get(g,{}).get("swing_med",float('nan'))
            att=[c[g]["swing_max"] for cn,c in v.items() if g in c and cn not in ("Ani_StandBy","Ani_Die")]
            spk=sum(c[g]["spk"] for c in v.values() if g in c); nfr=sum(c[g]["nfr"] for c in v.values() if g in c)
            spd=max(c[g]["speed"] for c in v.values() if g in c)
            die=v.get("Ani_Die",{}).get(g,{}).get("final_med",float('nan'))
            pen=max(c[g]["pen_max"] for c in v.values() if g in c)*100
            share=st.mean(c[g]["pen_share"] for c in v.values() if g in c)
            print("     %-30s idle %5.1f  attack %5.1f  spikes %6.1f  worst %5.0f  die %5.1f  pen %4.1f %.2f"%(vn,idle,st.median(att),1000*spk/max(nfr,1),spd,die,pen,share))
