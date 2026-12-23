"""C06 test T2: per-frame hand speed, blade turn and two-fist gap of a recipe's hand keys.
Linear between keys (the builder curves the path, so in-between frames are approximate).
Usage: python3 -I check_twohand.py <recipe.json>"""
import json, sys, math
r=json.load(open(sys.argv[1])); n=int(round(r['length']*60))
def at(keys,f,vals):
    t=f/60.0
    pts=[(k[0],k[2:2+vals] if isinstance(k[1],str) else k[1:1+vals]) for k in keys]
    if t<=pts[0][0]: return pts[0][1]
    for (t0,a),(t1,b) in zip(pts,pts[1:]):
        if t0<=t<=t1:
            u=(t-t0)/(t1-t0); return [a[i]+(b[i]-a[i])*u for i in range(vals)]
    return pts[-1][1]
K=r['keys']; first=K['R_HandPos'][0][0]; last=K['R_HandPos'][-1][0]
prev=None; rows=[]
for f in range(int(first*60),int(last*60)+1):
    R=at(K['R_HandPos'],f,3); L=at(K['L_HandPos'],f,3); B=at(K['R_Blade'],f,3)
    nb=math.sqrt(sum(c*c for c in B)); B=[c/nb for c in B]
    gap=math.dist(R,L)
    if prev:
        sp=math.dist(R,prev[0])*60; turn=math.degrees(math.acos(max(-1,min(1,sum(B[i]*prev[1][i] for i in range(3))))))
        rows.append((f,round(sp,2),round(turn,1),round(gap,3)))
    prev=(R,B)
print("frame hand_m_per_s blade_turn_deg_per_frame fist_gap_m")
for row in rows: print(*row)
burst=[x for x in rows if x[1]>0.25*max(y[1] for y in rows)]
print("fastest hand %.2f m/s at frame %d; fast frames %d-%d; fist gap %.3f-%.3f m"%(max(x[1] for x in rows),max(rows,key=lambda x:x[1])[0],burst[0][0],burst[-1][0],min(x[3] for x in rows),max(x[3] for x in rows)))
