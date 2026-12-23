import json, sys, statistics as st
for m in sys.argv[1:]:
    R=json.load(open(f"/root/scratchD01/out/real_{m}.json"))
    print("=====",m)
    groups=sorted({g for v in R.values() for c in v.values() for g in c})
    for g in groups:
        print("  --",g, "   (idle swing med | attacks swing max med | worst speed deg/frame | Die final dev | worst poke-through cm | share of frames >1cm)")
        for vn,v in R.items():
            idle=v.get("Ani_StandBy",{}).get(g,{}).get("swing_med",float('nan'))
            att=[c[g]["swing_max"] for cn,c in v.items() if g in c and cn not in ("Ani_StandBy","Ani_Die")]
            spd=max(c[g]["speed"] for c in v.values() if g in c)
            die=v.get("Ani_Die",{}).get(g,{}).get("final_med",float('nan'))
            pen=max(c[g]["pen_max"] for c in v.values() if g in c)*100
            share=st.mean(c[g]["pen_share"] for c in v.values() if g in c)
            print("     %-20s idle %5.1f  attack %5.1f  speed %6.1f  die %5.1f  pen %5.1f  share %.2f"%(vn,idle,st.median(att),spd,die,pen,share))
