import json, numpy as np, sys
def load(f):
    d=json.load(open(f)); B=d['rest'].keys()
    F={b:np.array([fr[b] for fr in d['frames']]) for b in B}
    R={b:np.array(d['rest'][b]) for b in B}; return R,F
def L(R,a,b): return np.linalg.norm(R[a]-R[b])
def stats(f):
    R,F=load(f); n=len(F['Hips'])
    arm=L(R,'RightUpperArm','RightLowerArm')+L(R,'RightLowerArm','RightHand'); leg=L(R,'RightUpperLeg','RightLowerLeg')+L(R,'RightLowerLeg','RightFoot')
    sw=L(R,'LeftUpperArm','RightUpperArm'); hy=R['Hips'][1]; head=L(R,'Head','Neck')
    hr=F['RightHand']-F['Hips']; sp=np.linalg.norm(np.diff(hr,axis=0),axis=1); pk=int(np.argmax(sp))+1
    hh=np.linalg.norm(F['RightHand']-F['LeftHand'],axis=1)
    feet=np.linalg.norm((F['RightFoot']-F['LeftFoot'])*[1,0,1],axis=1)
    # hand to chest centre line (between UpperChest and Hips), horizontal distance
    def torso_d(h):
        c=(F['UpperChest']+F['Hips'])/2; return np.linalg.norm((F[h]-c)*[1,0,1],axis=1)
    td=np.minimum(torso_d('RightHand'),torso_d('LeftHand'))
    return dict(hipsY=hy,arm=arm,shoulder=sw,head=head,peak_frame=pk,peak_speed_per_arm=sp.max()/arm,
        hands_apart_min_per_shoulder=hh.min()/sw, hands_apart_at_peak_per_shoulder=hh[pk]/sw,
        stance_max_per_leg=feet.max()/leg, contact_hand_height_per_hips=F['RightHand'][pk][1]/hy,
        hand_to_torso_min_per_shoulder=td.min()/sw)
for a,b in [('pose_saber_Ani_Skill01.json','pose_gintoki_HSR_Saber_Basic.json'),('pose_phainon_Ani_Skill01.json','pose_gintoki_HSR_Phainon_Basic.json')]:
    s=stats(a); t=stats(b)
    print(a,'->',b)
    for k in s: print(f'  {k:34} {s[k]:7.3f} {t[k]:7.3f}  ratio {t[k]/s[k] if s[k] else 0:5.2f}')
