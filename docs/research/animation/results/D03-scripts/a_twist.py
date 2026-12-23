"""D03 T1 summary: how much of the hand roll ElbowPart1 carries, roll and wrist percentiles per hero. Usage: python3 -I a_twist.py t1_all.json"""
import json,sys,numpy as np
d=json.load(open(sys.argv[1]))
for cid,v in d.items():
    H=[];E=[];L=[];FL=[];DV=[]
    for clip,r in v['clips'].items():
        for f in r['frames']:
            for S in ('Left','Right'):
                x=f[S]; 
                if x['tw_ep'] is None: continue
                H.append(x['tw_hand']);E.append(x['tw_ep']);L.append(x['tw_low']);FL.append(x['flex']);DV.append(x['dev'])
    H,E,L,FL,DV=map(np.array,(H,E,L,FL,DV))
    # share of hand roll that shows in ElbowPart1 (ElbowPart1 is a child of the forearm bone)
    m=np.abs(H)>20
    k=np.sum(E[m]*H[m])/np.sum(H[m]**2)
    res=E[m]-k*H[m]
    print(f"{cid:10s} n={len(H)} ElbowPart1 twist / hand twist slope {k:.3f}  resid sd {res.std():.1f}  corr {np.corrcoef(E[m],H[m])[0,1]:.3f}")
    T=H+L
    pct=lambda a:np.round(np.percentile(a,[1,5,50,95,99]),1)
    print('   hand roll pct',pct(H),' forearm-bone roll pct',pct(L),' total',pct(T))
    print('   flex pct',pct(FL),' dev pct',pct(DV))
