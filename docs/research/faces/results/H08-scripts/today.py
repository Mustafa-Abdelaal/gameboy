"""Today's player rebuilt: whole-face straight-line fade over 5 frames, 0.2 s blink that sets other eye shapes to 0."""
import json, os
E=json.load(open(os.path.expanduser('~/w/repo/pipeline/alice/face_shapes.json')))['expressions']
def flat(n):
    d={}
    for m,w in E[n]['shapes'].items():
        for k,v in w.items(): d[k]=v
    return d
def today(cues,a,z,blinks,fade=5):
    n=z-a+1; names=sorted({k for e in E for k in flat(e)}|{'Eye_WinkB_L','Eye_WinkB_R','eye_shut_l','eye_shut_r'}); C={k:[0.0]*n for k in names}; cur={k:0 for k in names}
    for i,(f,nm) in enumerate(cues):
        t=flat(nm); i0=f-a
        for k in names:
            v0=cur[k]; v=t.get(k,0)
            for j in range(i0,n): C[k][j]=v0+(v-v0)*min(1,(j-i0)/fade)
            cur[k]=v
    for f in blinks:
        for j in range(13):
            b=min(1,j/3.6) if j<=6 else max(0,1-(j-6)/6)
            i=f-a+j
            if 0<=i<n:
                for k in names:
                    if k.startswith(('Eye_','eye_')): C[k][i]=b if k in('Eye_WinkB_L','Eye_WinkB_R','eye_shut_l','eye_shut_r') else C[k][i]*(1-min(1,j/4.8))*(j<=6) + (C[k][i]*(j-6)/6 if j>6 else 0)
    return {'move':'today','start':a,'end':z,'fps':60,'curves':C}
HEAVY=today([(-208,'half_smile'),(-104,'delighted'),(-30,'surprised'),(76,'neutral'),(110,'innocent_smile')],-208,192,[78,94])
