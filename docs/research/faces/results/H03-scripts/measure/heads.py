import sys; ch=sys.argv[1]; sys.argv=['gaze.py',ch]; exec(open('/root/w/s/gaze.py').read().split("if __name__=='__main__':")[0])
A=load(); C=['Hips','Spine','Chest','UpperChest','Neck','Head']
def headrot(d,t):
    M=np.tile(np.eye(3),(len(t),1,1))
    for b in C:
        if (b,'rot') in d: M=M@np.stack([qmat(q) for q in lerp(d[(b,'rot')],t)])
    return M
an=lambda a,b: np.degrees(np.arccos(np.clip((np.trace(a.T@b)-1)/2,-1,1)))
for n,(ln,d) in A.items():
    if ('eye_L','rot') not in d: continue
    t=np.arange(0,ln+1e-6,1/60); y,p,_=gaze(d,t,'L')
    if max(np.ptp(y),np.ptp(p))<1.5: continue
    v=np.hypot(np.diff(y),np.diff(p)); M=headrot(d,t); hs=np.array([an(M[i],M[i+1]) for i in range(len(M)-1)])
    # merge: a gaze move = run of speed >.35 deg/frame, gaps<=2 joined
    mv=list(v>.35)
    for i in range(1,len(mv)-2):
        if mv[i-1] and not mv[i] and (mv[i+1] or mv[i+2]): mv[i]=True
    i=0
    while i<len(v):
        if mv[i]:
            k=i
            while k<len(v) and mv[k]: k+=1
            amp=np.hypot(y[k]-y[i],p[k]-p[i])
            if amp>=2 and i>0:
                on=[q for q in range(max(1,i-15),min(len(hs),i+25)) if hs[q]>1.0 and hs[q-1]<=1.0]
                pk=i+int(np.argmax(v[i:k])); hw=hs[max(0,i-10):i+30]; hp=max(0,i-10)+int(np.argmax(hw))
                print(f"{ch}|{n}|f{i}|{k-i}fr|{amp:.0f}deg|to {y[k]:.0f},{p[k]:.0f}|peak eye f{pk} {v[i:k].max():.1f}/fr|peak head f{hp} {hw.max():.1f}/fr|head starts {[o-i for o in on]}")
            i=k
        i+=1
