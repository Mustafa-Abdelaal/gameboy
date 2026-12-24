"""Runs the general checks on hand-made anime face clips (Live2D's own samples)."""
import sys,collections; sys.path.insert(0,'.')
import facetrack as F, m3, numpy as np, os
MAP={'ParamMouthForm':('Mouth_form',2),'ParamBrowLY':('Brow_y_L',2),'ParamBrowRY':('Brow_y_R',2),'ParamBrowLForm':('Brow_f_L',2),'ParamBrowRForm':('Brow_f_R',2),'ParamBrowLAngle':('Brow_a_L',2),'ParamBrowRAngle':('Brow_a_R',2),
'ParamEyeLOpen':('Eye_Wink_L',-1),'ParamEyeROpen':('Eye_Wink_R',-1),'ParamEyeBallX':('gaze_yaw',.05),'ParamEyeBallY':('gaze_pitch',.05),'ParamAngleX':('head_turn',1),'ParamAngleY':('head_nod',1),'ParamAngleZ':('head_tilt',1)}
cnt=collections.Counter(); n=0; tot=0; rep=[]; peak=[]; still=[]; pop=[]
for p in m3.files():
    if 'Wanko' in p: continue
    T,r=m3.load(p); C={}
    norm=lambda k:''.join(w.capitalize() if k.isupper() else w for w in k.split('_')) if k.isupper() else k
    for k,(t,x,ks,kd) in r.items():
        kk=k if not k.isupper() else 'Param'+''.join(w.capitalize() for w in k.split('_')[1:])
        if kk in MAP:
            nm,d=MAP[kk]; x=np.array(x)
            C[nm]=list(1-np.clip(x,0,1)) if d==-1 else list(x/d)
    if not any(c.startswith(('Mouth','Brow')) for c in C) or not any(np.ptp(x)>.05 for c,x in C.items() if c.startswith(('Mouth','Brow'))): continue
    m=min(len(x) for x in C.values()); C={c:x[:m] for c,x in C.items()}
    n+=1; res=F.lint({'start':0,'end':m-1,'curves':C},generic=True); cs={(lv,c) for lv,c,_,_ in res}
    for c in cs: cnt[c]+=1
    for lv,c,f,msg in res:
        if lv=='FAIL': rep.append((os.path.basename(p),c,msg))
    pop.append(max(np.abs(np.diff(x)).max() for c,x in C.items() if c.startswith(('Mouth','Brow'))))
print(n,'clips',dict(cnt)); [print(*x) for x in rep[:40]]
print('largest one-frame step brow/mouth pct 50/75/90/100',np.percentile(pop,[50,75,90,100]).round(3))
