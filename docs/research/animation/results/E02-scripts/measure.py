"""A06 measurements on the project's Star Rail clips: start, peak and stop order of body parts,
overshoot and settle, hair/cloth lag, hand and weapon-tip arcs. Own code; reads only."""
import sys, os, re, json, numpy as np
sys.path.insert(0, os.path.dirname(__file__))
import fk
from fk import qmul, qinv, qlog, qangle, qrot, euler_yxz
REPO=fk.REPO
CHARS=["welt","saber","archer","mydei","phainon","gilgamesh","flame_reaver","aml_minion02","aml_minion03"]
WEAPON={  # skin weapon placement and Muzzle marker (tip), from content/skins and assets/weapons
 'saber':(np.array([-0.053,0.015,0.051]),np.array([0,-20,110]),np.array([0,-1.146,0])),
 'phainon':(np.array([-0.0006,0.0235,0.09]),np.array([2.3625,2.4652,92.4387]),np.array([0,1.5295,0])),
 'welt':(np.array([0.102,0.04,0.013]),np.array([0,40,-90]),np.array([0,-1.069,0])),
}
def catalog():
    txt=open(f'{REPO}/content/shared_moves/catalog.tres').read()
    out={}
    for blk in txt.split('[sub_resource')[1:]:
        m=re.search(r'moment = &"(\w+)"',blk); s=re.search(r'source = "([^"]+)"',blk)
        if m and s: out[s.group(1)]=m.group(1)
    return out
CAT=catalog()

def ang_speed(Q):  # degrees per frame between successive quats
    return np.array([qangle(Q[i],Q[i+1]) for i in range(len(Q)-1)]+[0.0])

def chain(side):
    S='Right' if side=='R' else 'Left'
    return ['Hips','Spine','Chest','UpperChest','Neck','Head',S+'Shoulder',S+'UpperArm',S+'LowerArm',S+'Hand']

def strikes(sp, min_peak=5.0, rel=0.3, gap=15):
    """frames of strike peaks in a hand speed curve (m/s)"""
    top=sp.max(); out=[]
    for i in np.argsort(-sp):
        if sp[i]<max(min_peak,rel*top): break
        if all(abs(i-j)>=gap for j in out): out.append(int(i))
    return sorted(out)

def onset(sp,pk,frac=0.25,lo=None):
    i=pk; th=frac*sp[pk]; lo=0 if lo is None else lo
    while i>lo and sp[i-1]>=th: i-=1
    return i
def valley(sp,pk,lo=0):
    """start of the move that peaks at pk: walk back while the speed keeps falling (5 % slack)"""
    i=pk
    while i>lo and sp[i-1]<=sp[i]*1.05+0.05: i-=1
    return i
def offset(sp,pk,frac=0.25,hi=None):
    i=pk; th=frac*sp[pk]; hi=len(sp)-1 if hi is None else hi
    while i<hi and sp[i+1]>=th: i+=1
    return i

def hold_frame(spd,start,still=0.5,run=6):
    """first frame >= start where the part stays slower than `still` deg/frame for `run` frames"""
    for i in range(start,len(spd)-run):
        if (spd[i:i+run]<still).all(): return i
    return None

def overshoot(Q,f_on,f_pk,f_hold):
    """degrees the part goes past its hold pose, along its direction of travel; bounces; settle frames"""
    qh=Q[f_hold]; u=qlog(qmul(qinv(qh),Q[f_on])); travel=np.degrees(np.linalg.norm(u))
    if travel<3: return None
    u=u/np.linalg.norm(u)
    proj=np.array([np.degrees(np.dot(qlog(qmul(qinv(qh),Q[i])),u)) for i in range(f_pk,f_hold+1)])
    dev=np.array([qangle(qh,Q[i]) for i in range(f_pk,f_hold+1)])
    over=max(0.0,-proj.min())
    # direction changes of the projected curve (ignore wiggles under 0.5 deg)
    d=np.diff(proj); sgn=0; flips=0; acc=0.0
    for x in d:
        s=np.sign(x)
        if s==0: continue
        if sgn==0: sgn=s; continue
        if s!=sgn:
            acc+=abs(x)
            if acc>0.5: flips+=1; sgn=s; acc=0.0
        else: acc=0.0
    tol=max(1.0,0.05*travel)
    far=np.where(dev>tol)[0]
    settle=int(far[-1]+1) if len(far) else 0   # frames after the part's own peak until it stays within tolerance
    second=0.0
    if over>0:
        k=int(np.argmin(proj)); after=proj[k:]
        second=max(0.0,float(after.max())) if len(after) else 0.0   # swing back to the start side of the held pose
    return dict(travel=travel,over=over,over_pct=100*over/travel,flips=flips,settle=settle,second=second,
                over_frame=int(np.argmin(proj)) if over>0 else None)

def follow(Q,f_on,f0,f_end):
    """strike angle (start of move to contact) and follow-through (how far it carries on past contact, same direction)"""
    if f_end<=f0: return None
    u=qlog(qmul(qinv(Q[f0]),Q[f_on])); strike=np.degrees(np.linalg.norm(u))
    if strike<3: return None
    u=u/np.linalg.norm(u)
    proj=[np.degrees(np.dot(qlog(qmul(qinv(Q[f0]),Q[i])),u)) for i in range(f0,f_end+1)]
    k=int(np.argmin(proj)); ft=max(0.0,-proj[k])
    return dict(strike=strike,follow=ft,ratio=ft/strike,frames=k)

def tip_path(c,G,P,side='R'):
    if c.cid not in WEAPON or side!='R': return None
    off,rot,tip=WEAPON[c.cid]; qr=euler_yxz(rot); b='RightHand'
    return np.array([P[b][i]+qrot(G[b][i], off+qrot(qr,tip)) for i in range(len(P[b]))])

def arc_metrics(path,i0,i1):
    seg=path[i0:i1+1]
    if len(seg)<3: return None
    chord=np.linalg.norm(seg[-1]-seg[0]); length=np.linalg.norm(np.diff(seg,axis=0),axis=1).sum()
    if length<0.05: return None
    a,b=seg[0],seg[-1]
    if chord>1e-6:
        d=(b-a)/chord; dist=[np.linalg.norm((p-a)-np.dot(p-a,d)*d) for p in seg]
    else: dist=[np.linalg.norm(p-a) for p in seg]
    c0=seg.mean(axis=0); _,s,vt=np.linalg.svd(seg-c0); n=vt[2]
    plan=np.sqrt(np.mean(((seg-c0)@n)**2))
    steps=np.diff(seg,axis=0); L=np.linalg.norm(steps,axis=1)
    turns=[]
    for k in range(len(steps)-1):
        if L[k]>0.01 and L[k+1]>0.01:
            cosv=np.dot(steps[k],steps[k+1])/(L[k]*L[k+1]); turns.append(np.degrees(np.arccos(np.clip(cosv,-1,1))))
    turns=np.array(turns) if turns else np.array([0.0])
    jumps=np.abs(np.diff(turns)) if len(turns)>1 else np.array([0.0])
    spike=0.0
    for k in range(1,len(turns)-1):
        spike=max(spike, turns[k]-0.5*(turns[k-1]+turns[k+1]))
    # the same, only where the part moves fast (both steps above a quarter of the fastest step): bends inside the swing
    fast=0.0; tf=[]
    top=L.max()
    for k in range(len(steps)-1):
        if L[k]>0.25*top and L[k+1]>0.25*top:
            tf.append((k,np.degrees(np.arccos(np.clip(np.dot(steps[k],steps[k+1])/(L[k]*L[k+1]),-1,1)))))
    for j in range(1,len(tf)-1):
        if tf[j-1][0]==tf[j][0]-1 and tf[j+1][0]==tf[j][0]+1:
            fast=max(fast, tf[j][1]-0.5*(tf[j-1][1]+tf[j+1][1]))
    fast_turn_max=max([t for _,t in tf],default=0.0)
    return dict(chord=chord,length=length,bow=max(dist)/max(chord,1e-6),bow_len=max(dist)/length,
                plan=plan/length,turn_max=turns.max(),turn_med=float(np.median(turns)),turn_jump=jumps.max(),spike=float(spike),fast_spike=float(fast),fast_turn_max=float(fast_turn_max),
                step_ratio=float(max(L[k+1]/L[k] for k in range(len(L)-1) if L[k]>0.005) if len(L)>1 else 1))

def analyse_clip(c,clip,moment):
    rot,pos,n=c.sample(clip)
    names=set(c.order)
    res=[]
    for side in 'RL':
        if (('RightHand' if side=='R' else 'LeftHand') not in names): return res
    G,P=c.fk(rot,pos,n)
    hipsP=P['Hips']
    hand={s:P['RightHand' if s=='R' else 'LeftHand']-hipsP for s in 'RL'}
    hsp={s:np.r_[np.linalg.norm(np.diff(hand[s],axis=0),axis=1)*60,0] for s in 'RL'}
    side='R' if hsp['R'].max()>=hsp['L'].max() else 'L'
    sp=hsp[side]
    hips_jump=np.r_[np.linalg.norm(np.diff(hipsP,axis=0),axis=1),0]
    tp=tip_path(c,G,P,side)
    out=[]
    for f0 in strikes(sp):
        on=onset(sp,f0); off=offset(sp,f0)
        burst=off-on+1
        if burst<=1 or hips_jump[max(0,f0-3):f0+4].max()>0.25 or f0<8 or f0>n-10: continue
        row=dict(char=c.cid,clip=clip,moment=moment,side=side,f0=f0,burst=burst,peak=float(sp[f0]),parts={})
        lo=max(0,f0-30); hi=min(n-1,f0+20)
        for b in chain(side):
            if b not in names: continue
            for kind in ('local','global'):
                Q=(rot[b] if b in rot else None) if kind=='local' else G[b]
                if Q is None: continue
                spd=ang_speed(Q)
                win=spd[max(0,f0-20):min(n,f0+7)]
                if win.max()<1.0: continue
                pk=int(np.argmax(win))+max(0,f0-20)
                o=onset(spd,pk,0.25,lo); e=offset(spd,pk,0.25,hi)
                hf=hold_frame(spd,pk+2)
                ov=overshoot(Q,o,pk,hf) if hf and hf-pk<90 else None
                vl=valley(spd,pk,lo)
                ft=follow(Q,vl,f0,hf if hf else min(n-1,f0+40))
                row['parts'].setdefault(b,{})[kind]=dict(start=vl-f0,peak=pk-f0,on=o-f0,off=e-f0,hold=(hf-f0) if hf else None,
                    peakspd=float(spd[pk]),ov=ov,follow=ft,settle_end=(pk-f0+ov['settle']) if ov else None,
                    spd_at_f0=float(spd[f0]/spd[pk]) if spd[pk]>0 else None)
        # hand linear and tip linear speed timing
        for nm,path in (('hand_lin',hand[side]),('tip_lin',None if tp is None else tp-hipsP)):
            if path is None: continue
            s2=np.r_[np.linalg.norm(np.diff(path,axis=0),axis=1)*60,0]
            win=s2[max(0,f0-20):min(n,f0+7)]; pk=int(np.argmax(win))+max(0,f0-20)
            row['parts'][nm]=dict(peak=pk-f0,on=onset(s2,pk,0.25,lo)-f0,off=offset(s2,pk,0.25,hi)-f0,peakspd=float(s2[pk]))
        # arcs: world paths of the hand and tip over the burst, widened by 2 frames
        i0=max(0,on-2); i1=min(n-1,off+2)
        row['arc_hand']=arc_metrics(P['RightHand' if side=='R' else 'LeftHand'],i0,i1)
        row['arc_hand_rel']=arc_metrics(hand[side],i0,i1)
        if tp is not None:
            row['arc_tip']=arc_metrics(tp,i0,i1); row['arc_tip_rel']=arc_metrics(tp-hipsP,i0,i1)
        out.append(row)
    return out

SKIP=re.compile(r'(Ready|Loop|StandBy|Stun|Hit|Die|Revive|Victory|Enter|Idle|Born|Standby)',re.I)
ULT=re.compile(r'(Skill03|Ultimate|Ult)',re.I)
if __name__=='__main__':
    rows=[]
    for cid in CHARS:
        c=fk.Char(cid)
        for clip in c.clips:
            mom=CAT.get(f'{cid}/{clip}')
            if mom in ('basic','light','heavy','ultimate') or (mom is None and not SKIP.search(clip)):
                mom=mom or ('ultimate?' if ULT.search(clip) else 'attack?')
                try: rows+=analyse_clip(c,clip,mom)
                except Exception as e: print('ERR',cid,clip,e,file=sys.stderr)
        print(cid,len(rows),file=sys.stderr)
    json.dump(rows,open(sys.argv[1] if len(sys.argv)>1 else 'out/strikes.json','w'),default=float,indent=0)
