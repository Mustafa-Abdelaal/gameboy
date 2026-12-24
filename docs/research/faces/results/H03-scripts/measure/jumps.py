import sys; ch=sys.argv[1]; sys.argv=['gaze.py',ch]; exec(open('/root/w/s/gaze.py').read().split("if __name__=='__main__':")[0])
A=load(); J=[]; H=[]; lid=[]; hb=[b for b in G.name if b in('Head','Head_M','head')]
piv=G.g[idx['eye_L']][:3,3]; end=G.g[idx['eyeEnd_L']][:3,3]; 
print(ch,'pivot to iris bone mm',round(1000*np.linalg.norm(end-piv),1),'eye corner width mm',round(1000*np.linalg.norm(G.g[idx['eyeconner_out_L']][:3,3]-G.g[idx['eyeconner_inn_L']][:3,3]),1),'lid gap mm',round(1000*(G.g[idx['eyeup_M_L']][1,3]-G.g[idx['eyedn_M_L']][1,3]),1),'head bones',hb, 'scale tracks', {b for c in A.values() for (b,k) in c[1] if k=='sca'})
def headdir(d,t):
    # head facing in model space from chain
    ch_=[];b=idx[[x for x in G.name if x.lower() in('head','head_m')][0]]
    while b in G.parent: ch_.append(b); b=G.parent[b]
    ch_.append(b); M=np.tile(np.eye(4),(len(t),1,1)); 
    for i in reversed(ch_): M=M@locmats(d,G.name[i],t)
    R0=G.g[ch_[0]][:3,:3]; R0=R0/np.linalg.norm(R0,axis=0); m=M[:,:3,:3]/np.linalg.norm(M[:,:3,:3],axis=1,keepdims=True)
    D=np.einsum('nij,kj->nik',m,R0); return D@np.array([0,0,1.])
for n,(ln,d) in A.items():
    if ('eye_L','rot') not in d: continue
    t=np.arange(0,ln+1e-6,1/60); y,p,_=gaze(d,t,'L')
    if max(np.ptp(y),np.ptp(p))<1.5: continue
    v=np.hypot(np.diff(y),np.diff(p)); mv=v>.35; i=0; last=0
    hd=headdir(d,t); hs=np.degrees(np.arccos(np.clip((hd[1:]*hd[:-1]).sum(1),-1,1)))
    lids=None
    if ('eyeup_M_L','pos') in d: u=lerp(d[('eyeup_M_L','pos')],t); w=lerp(d[('eyedn_M_L','pos')],t); lids=(u[:,1]-w[:,1])*1000 if abs(u[:,1]-w[:,1]).max()>.0 else None; 
    while i<len(v):
        if mv[i]:
            k=i
            while k<len(v) and mv[k]: k+=1
            amp=np.hypot(y[k]-y[i],p[k]-p[i])
            if amp>=2:
                # head speed around; head move onset within +-12 frames
                win=hs[max(0,i-12):k+13]; on=None
                fast=np.where(hs>1.0)[0]; near=fast[(fast>=i-10)&(fast<=i+20)]
                on=int(near[0]-i) if len(near) else None
                ho=np.degrees(np.arccos(np.clip(hd[max(0,i-10)]@hd[min(len(hd)-1,i+30)],-1,1)))
                J.append((n,i,k-i,round(float(amp),1),round(float(v[i:k].max()),1),round(float(y[k]),0),round(float(p[k]),0),i-last,on,round(float(ho),0),None if lids is None else (round(float(lids[i]),1),round(float(lids[i:min(len(lids),k+8)].min()),1),round(float(lids[min(len(lids)-1,k+8)]),1))))
                last=k
            i=k
        i+=1
for j in J: print(*j,sep=' | ')
