"""Retime the project's Hit.json to Strive's level-3 hurt rhythm (1,2,4,3,2,2,2 frames), kept smooth.
Pose shapes come from Hit.json: its first key is the peak; its last key is where it settles."""
import json, sys
src=json.load(open(sys.argv[1])); out=sys.argv[2]
F=1/60
# (frame, share of the peak pose, ease that ARRIVES at this key)
plan=[(0,0.65,None),(3,0.9,'snap'),(7,0.85,'out'),(10,0.63,'inout'),(14,0.36,'inout'),(20,0.13,'inout'),(36,0.0,'inout')]
keys={}
for ch,ks in src['keys'].items():
    scalar = ch.endswith('_curl')
    peak = ks[0][1:]; rest = ks[-1][1:]
    if len(ks)==1: rest=peak
    row=[]
    for f,w,e in plan:
        v=[round(r+(p-r)*w,4) for p,r in zip(peak,rest)]
        k=[round(f*F,4)]+v
        if e: k.append(e)
        row.append(k)
    keys[ch]=row
r=dict(src); r['name']='B08HitLv3'; r['interp']='eased'; r['length']=round(36*F,4); r['keys']=keys
json.dump(r,open(out,'w'),indent=1)
print('wrote',out,'length',r['length'])
