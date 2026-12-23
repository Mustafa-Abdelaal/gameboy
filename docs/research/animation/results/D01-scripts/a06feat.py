"""A06-style secondary-motion features on direction series (ref = keyed Star Rail clip, sims = Godot springs).
Per non-idle clip, per chain segment: lag of the segment's speed peak after the body part's speed peak,
swing (largest angle from the pose 60 frames later), damping ratio and period from the first two
opposite extremes along the main swing axis, settle (frames until speed stays under 0.5 deg/frame)."""
import json, glob, sys, numpy as np, collections
def load(prefix):
    out=[]
    for f in sorted(glob.glob(prefix+"_*.json")):
        o=json.load(open(f))
        nseg=len(o["segments"]); ni=o["n_inst"]
        raw=np.fromfile(f+".bin",dtype=np.float32)
        nf=raw.size//(ni*nseg*3)
        D=raw.reshape(nf,ni,nseg,3)
        npar=len(o["parents"])
        PQ=np.fromfile(f+".bin.pq",dtype=np.float32).reshape(nf,npar,4)
        out.append((o,D,PQ))
    return out
def qspeed(Q):
    d=np.abs((Q[1:]*Q[:-1]).sum(-1)).clip(0,1)
    return np.concatenate([[0],np.degrees(2*np.arccos(d))])
def dspeed(V):
    d=(V[1:]*V[:-1]).sum(-1).clip(-1,1)
    return np.concatenate([[0],np.degrees(np.arccos(d))])
def feats(V,sp,dpk,n):
    w1=min(n,dpk+25); pk=dpk+int(np.argmax(sp[dpk:w1]))
    end=min(n-1,dpk+60)
    ve=V[end]
    seg=V[dpk:end+1]
    dev=np.degrees(np.arccos((seg*ve).sum(-1).clip(-1,1)))
    swing=float(dev.max())
    # main axis: direction of the largest deviation, projected on the plane normal to ve
    i=int(np.argmax(dev)); u=seg[i]-ve*(seg[i]@ve); nu=np.linalg.norm(u)
    zeta=per=None
    if nu>1e-6 and swing>2:
        u/=nu
        proj=np.degrees(np.arcsin((seg@u).clip(-1,1)))
        ext=[(j,proj[j]) for j in range(1,len(proj)-1) if (proj[j]-proj[j-1])*(proj[j+1]-proj[j])<0 and abs(proj[j])>0.5]
        # first big extreme, then the next one of opposite sign
        big=[e for e in ext if abs(e[1])>=0.3*swing]
        if big:
            e1=big[0]; opp=[e for e in ext if e[0]>e1[0] and np.sign(e[1])!=np.sign(e1[1])]
            if opp:
                e2=opp[0]; r=abs(e2[1]/e1[1])
                if 0<r<1:
                    L=np.log(r); zeta=float(-L/np.sqrt(np.pi**2+L**2)); per=2*(e2[0]-e1[0])
                elif r>=1: zeta=0.0; per=2*(e2[0]-e1[0])
            else:
                zeta=1.0  # no swing back: over-damped
    settle=None
    for f in range(pk+1,n-8):
        if (sp[f:f+8]<0.5).all(): settle=f-dpk; break
    return dict(lag=pk-dpk,swing=swing,zeta=zeta,period=per,settle=settle,vmax=float(sp[dpk:end+1].max()))
def analyse(prefix, idle=("Ani_StandBy","Ani_TeamStandBy","Ani_Skill01_Ready"), firstseg_only=False):
    res=collections.defaultdict(lambda: collections.defaultdict(list))  # res[inst_key][group] -> list of feat dicts
    params={}
    for fi,(o,D,PQ) in enumerate(load(prefix)):
        segs=o["segments"]; sp_of=o["seg_parent"]; clips=o["clips"]
        keys=["REF"]+[("off" if "off" in r["params"] else (r["params"]["coat"]["s"],r["params"]["coat"]["d"],r["params"]["coat"]["g"])) for r in o["runs"]]
        for c in clips:
            if c["name"] in idle: continue
            a,n=c["start"],c["frames"]
            for si,s in enumerate(segs):
                if firstseg_only and s["k"]!=0: continue
                body=qspeed(PQ[a:a+n,sp_of[si]])
                if body.max()<4: continue
                dpk=int(np.argmax(body))
                if dpk<3 or dpk>n-20: continue
                for ii,k in enumerate(keys):
                    if k=="off": continue
                    if k=="REF" and (ii>0 or fi>0): continue
                    V=D[a:a+n,ii,si]
                    sp=dspeed(V)
                    if k=="REF" and sp[dpk:min(n,dpk+25)].max()<0.5: continue
                    f=feats(V,sp,dpk,n); f["clip"]=c["name"]; f["chain"]=s["chain"]; f["k"]=s["k"]
                    res[k][s["group"]].append(f)
    return res
def summ(L):
    def med(key):
        v=[f[key] for f in L if f[key] is not None]
        return (float(np.median(v)) if v else float("nan"), len(v))
    return {k:med(k) for k in ["lag","swing","zeta","period","settle","vmax"]}
if __name__=="__main__":
    res=analyse(sys.argv[1])
    for g in ["hair","coat","belt"]:
        r=summ(res["REF"][g]); print("REF",g,{k:(round(v[0],2),v[1]) for k,v in r.items()})
