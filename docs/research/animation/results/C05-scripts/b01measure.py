import sys, math, json
import os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import godot_res as g
MAIN=['Hips','Spine','Chest','UpperChest','Neck','Head','LeftShoulder','LeftUpperArm','LeftLowerArm','LeftHand',
 'RightShoulder','RightUpperArm','RightLowerArm','RightHand','LeftUpperLeg','LeftLowerLeg','LeftFoot','RightUpperLeg','RightLowerLeg','RightFoot']
def qdot(a,b): return abs(sum(x*y for x,y in zip(a,b)))
def ang(a,b):
    ax,ay,az,aw=a; bx,by,bz,bw=b
    # r = conj(a)*b
    rw=aw*bw+ax*bx+ay*by+az*bz
    rx=aw*bx-ax*bw-ay*bz+az*by
    ry=aw*by+ax*bz-ay*bw-az*bx
    rz=aw*bz-ax*by+ay*bx-az*bw
    return 2*math.degrees(math.atan2(math.sqrt(rx*rx+ry*ry+rz*rz),abs(rw)))
def load_clip(props):
    bones={}; hips_pos=None
    for t,path,k in g.tracks(props):
        name=path.split(':')[-1]
        if t=='rotation_3d':
            n=len(k)//6; bones[name]=([k[i*6] for i in range(n)],[tuple(k[i*6+2:i*6+6]) for i in range(n)])
        elif t=='position_3d':
            n=len(k)//5; hips_pos=([k[i*5] for i in range(n)],[tuple(k[i*5+2:i*5+5]) for i in range(n)])
    return bones,hips_pos
def speeds(q):  # deg per sample
    return [0.0]+[ang(q[i-1],q[i]) for i in range(1,len(q))]
def classify(name):
    n=name.lower()
    if name in MAIN: return 'main'
    if 'hair' in n: return 'hair'
    if 'cloth' in n or 'belt' in n or 'skirt' in n or 'cape' in n or 'ribbon' in n or 'coat' in n or 'tail' in n: return 'cloth'
    if any(f in name for f in ('Thumb','Index','Middle','Ring','Little')): return 'finger'
    if 'part' in n: return 'helper'
    return 'other'
def analyse(props, name):
    bones,hp=load_clip(props)
    if 'Hips' not in bones: return None
    times=bones['Hips'][0]; N=len(times)
    dt=[round((times[i]-times[i-1])*60,3) for i in range(1,N)]
    sp={b:speeds(q) for b,(t,q) in bones.items() if len(q)==N}
    groups={}
    for b in sp:
        rng=max(ang(bones[b][1][0],x) for x in bones[b][1])
        groups.setdefault(classify(b),[]).append((b,rng))
    mainmax=[max(sp[b][i] for b in MAIN if b in sp) for i in range(N)]
    exact=[i for i in range(1,N) if mainmax[i]<0.02]
    near=[i for i in range(1,N) if mainmax[i]<0.3]
    def runs(idx):
        r=[];s=None;p=None
        for i in idx:
            if s is None: s=p=i
            elif i==p+1: p=i
            else: r.append((s,p)); s=p=i
        if s is not None: r.append((s,p))
        return r
    er=runs(exact); nr=runs(near)
    sec=[b for b,_ in groups.get('hair',[])+groups.get('cloth',[])]
    secmov=None
    if near and sec:
        secmov=sum(max(sp[b][i] for b in sec) for i in near)/len(near)
    # odd/even second-difference test on fastest main bone
    fb=max((b for b in MAIN if b in sp), key=lambda b: max(sp[b]))
    s=sp[fb]
    acc=[abs(s[i+1]-s[i]) for i in range(1,N-1)]
    odd=sum(acc[i] for i in range(0,len(acc),2)); even=sum(acc[i] for i in range(1,len(acc),2))
    out=dict(clip=name,frames=N-1,dt=sorted(set(dt))[:3],fastest=fb,peak_deg_per_frame=round(max(s),1),
             exact_hold_frames=len(exact),longest_exact=max([b-a+1 for a,b in er] or [0]),
             near_hold_frames=len(near),longest_near=max([b-a+1 for a,b in nr] or [0]),
             secondary_deg_per_frame_during_near_holds=None if secmov is None else round(secmov,2),
             fingers_moving=sum(1 for b,r in groups.get('finger',[]) if r>10),
             fingers_total=len(groups.get('finger',[])),
             hair_moving=sum(1 for b,r in groups.get('hair',[]) if r>5), hair_total=len(groups.get('hair',[])),
             cloth_moving=sum(1 for b,r in groups.get('cloth',[]) if r>5), cloth_total=len(groups.get('cloth',[])),
             helper=[(b,round(r,1)) for b,r in groups.get('helper',[])][:6],
             acc_odd_even=(round(odd,1),round(even,1)))
    return out
if __name__=='__main__':
    lib=g.animations(sys.argv[1])
    for n in (sys.argv[2:] or lib):
        r=analyse(lib[n],n)
        print(json.dumps(r))
