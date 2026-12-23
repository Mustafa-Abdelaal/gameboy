# B12 scratch test v2: frame counts converted to 60 fps; body-hold threshold scaled to the clip's rate
import sys, json
sys.path.insert(0, sys.argv[1])
import godot_res as g, measure as m
want = sys.argv[2].split(',')
CH = {'R_arm':['RightUpperArm','RightLowerArm','RightHand'],'L_arm':['LeftUpperArm','LeftLowerArm','LeftHand'],
      'R_leg':['RightUpperLeg','RightLowerLeg','RightFoot'],'L_leg':['LeftUpperLeg','LeftLowerLeg','LeftFoot']}
out=[]
for lp in sys.argv[3:]:
    for name, props in g.animations(lp).items():
        if name not in want: continue
        bones, hp = m.load_clip(props)
        t = bones['Hips'][0]; N = len(t)
        fps = (N-1)/(t[-1]-t[0]); k = 60.0/fps
        sp = {b: m.speeds(q) for b,(tt,q) in bones.items() if len(q)==N}
        best=None
        for c,bl in CH.items():
            if not all(b in sp for b in bl): continue
            s=[sum(sp[b][i] for b in bl) for i in range(N)]
            pk=max(range(N), key=lambda i:s[i])
            if best is None or s[pk]>best[2]: best=(c,s,s[pk],pk)
        c,s,peak,pk=best
        a=pk
        while a>0 and s[a-1]>=0.25*peak: a-=1
        b=pk
        while b<N-1 and s[b+1]>=0.25*peak: b+=1
        w=0; i=a-1
        while i>=0 and s[i]<0.15*peak: w+=1; i-=1
        mains=[x for x in m.MAIN if x in sp]
        h=0; i=b+1
        while i<N and max(sp[x][i] for x in mains)<1.0*k: h+=1; i+=1
        out.append(dict(clip=name, src_fps=round(fps), chain=c, peak_deg_per_60th=round(peak/k,1),
            rise_60=round(( pk-a)*k), fall_60=round((b-pk)*k), quiet_before_60=round(w*k), body_hold_after_60=round(h*k), peak_at_s=round(t[pk]-t[0],2), length_s=round(t[-1]-t[0],2)))
print(json.dumps(out, indent=0))
