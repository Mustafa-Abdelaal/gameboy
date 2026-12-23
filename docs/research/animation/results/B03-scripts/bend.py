"""B03: how far elbows and knees bend in our imported clips (0 deg = straight limb)."""
import sys, os, json, numpy as np
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import fk
LIMBS={'elbow_L':('LeftUpperArm','LeftLowerArm','LeftHand'),'elbow_R':('RightUpperArm','RightLowerArm','RightHand'),
       'knee_L':('LeftUpperLeg','LeftLowerLeg','LeftFoot'),'knee_R':('RightUpperLeg','RightLowerLeg','RightFoot')}
def bend(P,a,b,c):
    u=P[b]-P[a]; v=P[c]-P[b]
    cos=(u*v).sum(1)/np.linalg.norm(u,axis=1)/np.linalg.norm(v,axis=1)
    return np.degrees(np.arccos(np.clip(cos,-1,1)))
def main():
    out={}
    for cid in sys.argv[1:]:
        ch=fk.Char(cid)
        res={}
        for clip in ch.clips:
            rot,pos,n=ch.sample(clip)
            G,P=ch.fk(rot,pos,n,bones=['LeftHand','RightHand','LeftFoot','RightFoot'])
            r={}
            for k,(a,b,c) in LIMBS.items():
                if not all(x in P for x in (a,b,c)): continue
                ang=bend(P,a,b,c)
                r[k]=dict(max=round(float(ang.max()),1),over90=int((ang>90).sum()),over140=int((ang>140).sum()),frames=n)
            res[clip]=r
        out[cid]=res
    json.dump(out,open(os.environ.get('B03_OUT','bend.json'),'w'),indent=1)
    for cid,res in out.items():
        print('==',cid)
        tot={k:[0,0,0] for k in LIMBS}; mx={k:0 for k in LIMBS}
        for clip,r in res.items():
            line=[clip]
            for k,v in r.items():
                tot[k][0]+=v['frames']; tot[k][1]+=v['over90']; tot[k][2]+=v['over140']; mx[k]=max(mx[k],v['max'])
                line.append('%s %.0f'%(k,v['max']))
            print('  ',' | '.join(line))
        for k,(f,a,b) in tot.items():
            if f: print('  TOTAL %s: max %.0f, >90 in %.1f%% of frames, >140 in %.1f%%'%(k,mx[k],100*a/f,100*b/f))

if __name__=='__main__': main()
