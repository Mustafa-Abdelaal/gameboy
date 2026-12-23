"""C06 test T1: how the game's own clips move per weapon. 60 fps, metres, degrees.
Usage: python3 -I measure.py <repo>"""
import sys, re, json, numpy as np
import os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from fk import Char, qmul, qinv, qrot
REPO=sys.argv[1]
def eul(v):
    x,y,z=np.radians(v)
    Rx=np.array([[1,0,0],[0,np.cos(x),-np.sin(x)],[0,np.sin(x),np.cos(x)]])
    Ry=np.array([[np.cos(y),0,np.sin(y)],[0,1,0],[-np.sin(y),0,np.cos(y)]])
    Rz=np.array([[np.cos(z),-np.sin(z),0],[np.sin(z),np.cos(z),0],[0,0,1]])
    return Ry@Rx@Rz
def qm(q):
    x,y,z,w=q
    return np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]])
W={ # character: (weapon class, skin offset, rotation, tip in weapon space, pommel)
 'saber':('sword (long, two hands at times)',(-0.053,0.015,0.051),(0,-20,110),(0,-1.146,0),(0,0.136,0)),
 'phainon':('greatsword 1.91 m',(-0.0006,0.0235,0.09),(2.3625,2.4652,92.4387),(0,1.53,0),(0,-0.385,0)),
 'welt':('cane (short staff)',(0.102,0.04,0.013),(0,40,-90),(0,-1.069,0),(0,0.068,0)),
 'archer':('twin short swords (no weapon mesh)',None,None,None,None),
 'mydei':('bare fists',None,None,None,None),
}
def ang(q): return np.degrees(2*np.arccos(min(1.0,abs(q[3]))))
def yaw(q):
    f=qrot(q,np.array([0,0,1.0])); return np.degrees(np.arctan2(f[0],f[2]))
out={}
for cid,(cls,off,rot,tip,pom) in W.items():
    c=Char(cid)
    t=open(f'{REPO}/content/clip_marks/{cid}.tres').read()
    marks={m.group(1):[float(x) for x in m.group(2).split(',')] for m in re.finditer(r'"imported/(\w+)": PackedFloat32Array\(([^)]*)\)',t)}
    fr0=c.sample('Ani_StandBy')
    P,G,_=fr0[0]
    height=P['Head'][1]-min(P['LeftFoot'][1],P['RightFoot'][1])+0.12
    hip_rest=P['Hips'][1]
    def stance(P):
        lf,rf=P['LeftFoot'],P['RightFoot']
        return float(np.hypot(lf[0]-rf[0],lf[2]-rf[2]))
    def tipw(P,G):
        if tip is None: return None
        R=qm(G['RightHand'])@eul(rot)
        return P['RightHand']+qm(G['RightHand'])@np.array(off)+R@np.array(tip)
    rec={'class':cls,'height':round(height,2),'idle':{}}
    # idle
    gaps=[np.linalg.norm(f[0]['LeftHand']-f[0]['RightHand']) for f in fr0]
    tw=tipw(P,G)
    rec['idle']={'stance_m':round(stance(P),3),'stance_over_height':round(stance(P)/height,3),
      'hands_gap_m':round(float(np.mean(gaps)),3),
      'tip_below_hand_m':None if tw is None else round(float(P['RightHand'][1]-tw[1]),3),
      'tip_above_floor_m':None if tw is None else round(float(tw[1]-min(P['LeftFoot'][1],P['RightFoot'][1])+0.08),3),
      'hand_above_floor_m':round(float(P['RightHand'][1]-min(P['LeftFoot'][1],P['RightFoot'][1])+0.08),3)}
    rec['moves']=[]
    for clip in ('Ani_Skill01','Ani_Skill02','Ani_MazeAttack01'):
        if clip not in marks: continue
        fr=c.sample(clip); n=len(fr)
        hip=np.array([f[0]['Hips'] for f in fr])
        H={h:np.array([f[0][h] for f in fr])-hip for h in ('LeftHand','RightHand')}
        sp={h:np.r_[np.linalg.norm(np.diff(a,axis=0),axis=1)*60,0] for h,a in H.items()}
        tips=None
        if tip is not None:
            tips=np.array([tipw(f[0],f[1]) for f in fr])-hip
            tsp=np.r_[np.linalg.norm(np.diff(tips,axis=0),axis=1)*60,0]
        for m in marks[clip]:
            k=min(n-2,int(round(m*60)))
            h=max(sp,key=lambda h: sp[h][max(0,k-8):k+1].max())
            s=sp[h]; lo=max(0,k-8); pk=lo+int(np.argmax(s[lo:k+1])); peak=s[pk]
            # burst: frames above 25% of peak around pk
            a=pk
            while a>0 and s[a-1]>0.25*peak: a-=1
            b=pk
            while b<n-1 and s[b+1]>0.25*peak: b+=1
            # wind-up start: last frame before burst where hand is near still (<0.5 m/s)
            w=a
            while w>0 and s[w-1]>0.5: w-=1
            # wind-up: the hand moved away from the target first? distance travelled before burst
            gap=[np.linalg.norm(H['LeftHand'][i]-H['RightHand'][i]) for i in range(max(0,pk-10),min(n,pk+6))]
            dip=hip_rest-hip[k,1]
            fl=fr[k][0]
            row={'clip':clip,'contact_f':k,'hand':h[0],'peak_hand_ms':round(float(peak),1),
                 'burst_f':int(b-a+1),'contact_minus_burststart_f':int(k-a),
                 'move_start_f':int(w),'hands_gap_strike_m':round(float(np.mean(gap)),3),
                 'hands_gap_sd':round(float(np.std(gap)),3),
                 'hip_drop_at_contact_m':round(float(dip),3),'hip_drop_over_height':round(float(dip/height),3),
                 'stance_at_contact_m':round(stance(fl),3),'stance_over_height':round(stance(fl)/height,3),
                 'chest_yaw_vs_hips_deg':round(float((yaw(fr[k][1]['UpperChest'])-yaw(fr[k][1]['Hips'])+180)%360-180),1)}
            if tips is not None:
                ts=tsp; tp=max(0,k-8)+int(np.argmax(ts[max(0,k-8):k+1]))
                row['peak_tip_ms']=round(float(ts[tp]),1)
                # tip path: total turn of the blade direction during burst
                bd=[]
                for i in range(a,b+1):
                    R=qm(fr[i][1]['RightHand'])@eul(rot); bd.append(R@np.array(tip)/np.linalg.norm(tip))
                row['blade_turn_in_burst_deg']=round(float(np.degrees(np.arccos(np.clip(np.dot(bd[0],bd[-1]),-1,1)))),0)
            rec['moves'].append(row)
        # recovery: from last contact to last frame where any hand > 0.5 m/s
        last=int(round(max(marks[clip])*60))
        busy=[i for i in range(last,n-1) if max(sp['LeftHand'][i],sp['RightHand'][i])>0.5]
        rec['moves'][-1]['clip_len_f']=n-1
        rec['moves'][-1]['moving_after_last_contact_f']=(busy[-1]-last) if busy else 0
    out[cid]=rec
print(json.dumps(out,indent=1))
