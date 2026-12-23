import sys, os, json, math, statistics as st
sys.path.insert(0, 'docs/research/animation/results/B01-scripts')
import godot_res as g, measure as m, keyposes as kp
HEROES=['archer','gilgamesh','mydei','phainon','saber','welt']
ARMS=['LeftUpperArm','LeftLowerArm','RightUpperArm','RightLowerArm','LeftHand','RightHand','LeftShoulder','RightShoulder']
TORSO=['Hips','Spine','Chest','UpperChest','Neck','Head']
LEGS=['LeftUpperLeg','LeftLowerLeg','LeftFoot','RightUpperLeg','RightLowerLeg','RightFoot']
def pose(b,i): return {x:b[x][1][min(i,len(b[x][1])-1)] for x in m.MAIN if x in b}
def d(p,q,bones): 
    v=[m.ang(p[x],q[x]) for x in bones if x in p and x in q]; return st.mean(v) if v else float('nan')
res={}
for c in HEROES:
    lib=g.animations(f'assets/characters/{c}/{c}_imported.res')
    idle,_=m.load_clip(lib['Ani_StandBy']); P0=pose(idle,0)
    res[c]={}
    for n in ['Ani_Skill01','Ani_Skill02','Ani_MazeAttack01','Ani_Hit_L','Ani_Hit_H']:
        if n not in lib: continue
        b,hp=m.load_clip(lib[n]); A,sp=kp.activity(b); S=kp.smooth(A,1)
        N=len(S); pk=max(range(N),key=lambda i:S[i])
        # first strong peak = first local max above 60% of max
        first=next(i for i in range(1,N-1) if S[i]>=0.6*max(S) and S[i]>=S[i-1] and S[i]>=S[i+1])
        P=pose(b,first+2)
        # hips travel
        hpos=hp[1] if hp else None
        trav=max(math.dist(hpos[0],p) for p in hpos) if hpos else None
        res[c][n]={'frames':N-1,'first_peak':first,'max_peak':pk,'pose':P,
                   'from_idle':{'all':d(P,P0,m.MAIN),'arms':d(P,P0,ARMS),'torso':d(P,P0,TORSO),'legs':d(P,P0,LEGS)},
                   'hip_travel_m':trav}
rows=[]
for c in HEROES:
    r=res[c]; a=r['Ani_Skill01']; s=r['Ani_Skill02']
    bs={'all':d(a['pose'],s['pose'],m.MAIN),'arms':d(a['pose'],s['pose'],ARMS),'torso':d(a['pose'],s['pose'],TORSO),'legs':d(a['pose'],s['pose'],LEGS)}
    print(f"{c:10s} basic {a['frames']:4d}f peak@{a['first_peak']:3d} idle->{a['from_idle']['all']:5.1f}  skill {s['frames']:4d}f peak@{s['first_peak']:3d} idle->{s['from_idle']['all']:5.1f} | basic-vs-skill all {bs['all']:5.1f} arms {bs['arms']:5.1f} torso {bs['torso']:5.1f} legs {bs['legs']:5.1f} | hip travel b {a['hip_travel_m']:.2f} s {s['hip_travel_m']:.2f}")
    rows.append(bs)
# across heroes: compare idle-relative strike deltas? use pose difference of basic strike vs other heroes' basic strike (local rotations; rest differences included)
print()
for k in ['all','arms','torso','legs']:
    print(k,'basic vs skill median', round(st.median(r[k] for r in rows),1), 'range', round(min(r[k] for r in rows),1), round(max(r[k] for r in rows),1))
# hit L vs H within hero
for c in HEROES:
    r=res[c]
    if 'Ani_Hit_L' in r and 'Ani_Hit_H' in r:
        print(c,'hitL',r['Ani_Hit_L']['frames'],'hitH',r['Ani_Hit_H']['frames'],'L-vs-H pose', round(d(r['Ani_Hit_L']['pose'],r['Ani_Hit_H']['pose'],m.MAIN),1), 'idle->L',round(r['Ani_Hit_L']['from_idle']['all'],1),'idle->H',round(r['Ani_Hit_H']['from_idle']['all'],1))
json.dump({c:{n:{k:v for k,v in x.items() if k!='pose'} for n,x in r.items()} for c,r in res.items()},open('docs/research/animation/results/C08-scripts/m2_out.json','w'),indent=1)
