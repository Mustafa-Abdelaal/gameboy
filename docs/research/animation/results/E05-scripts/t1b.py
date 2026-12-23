import sys; sys.path.insert(0,"/home/user/e05")
import json, numpy as np
rows=[r for r in json.load(open('t1_phases.json')) if r['strike']>=3]
print(len(rows),'clips')
print('speed  strike<3  step>0.70m  wait<4(of those with a wait)  strike>8  median strike  median step')
for s in [0.5,0.67,0.8,0.85,1.0,1.15,1.2,1.3,1.5,1.6,2.0]:
    st=[r['strike']/s for r in rows]; stp=[r['peak']*s for r in rows]
    w=[r['wait']/s for r in rows if r['wait']>0]
    print(f"{s:4}  {sum(x<3 for x in st):3}  {sum(x>0.70 for x in stp):3}  {sum(x<4 for x in w):3}/{len(w)}  {sum(x>8 for x in st):3}  {np.median(st):5.1f}  {np.median(stp):.3f}")
for r in rows: print(r['char'],r['clip'],r['strike'],r['wait'],r['peak'])
