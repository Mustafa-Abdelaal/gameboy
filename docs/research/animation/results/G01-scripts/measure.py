# usage: measure.py ffmpeg video...  -> cuts, shot lengths, flash frames, still runs, repeated frames
import sys,subprocess,re,json
import numpy as np
ff=sys.argv[1]
W,H=160,90
for path in sys.argv[2:]:
    info=subprocess.run([ff,'-hide_banner','-i',path],capture_output=True,text=True).stderr
    fps=float(re.search(r'([\d.]+) fps',info).group(1))
    raw=subprocess.run([ff,'-v','error','-i',path,'-vf',f'scale={W}:{H}','-f','rawvideo','-pix_fmt','rgb24','-'],capture_output=True).stdout
    a=np.frombuffer(raw,np.uint8).reshape(-1,H,W,3).astype(np.float32)
    n=len(a); g=a.mean(axis=3)
    lum=g.mean(axis=(1,2))
    diff=np.r_[0,np.abs(np.diff(g,axis=0)).mean(axis=(1,2))]
    hist=np.array([np.concatenate([np.histogram(f[...,c],16,(0,256))[0] for c in range(3)])/(W*H) for f in a])
    hd=np.r_[0,np.abs(np.diff(hist,axis=0)).sum(axis=1)/6]
    sat=(a.max(axis=3)-a.min(axis=3)).mean(axis=(1,2))
    # candidate cuts
    cuts=[]
    for i in range(1,n):
        lo,hi=max(1,i-6),min(n,i+7)
        med=np.median(np.r_[diff[lo:i],diff[i+1:hi]]) if hi-lo>2 else 0
        if diff[i]>18 and diff[i]>2.2*med and hd[i]>0.18:
            if not cuts or i-cuts[-1]>4: cuts.append(i)
    # flash / impact frames: short spike in brightness or loss of colour vs. +-6 frames
    flashes=[]
    for i in range(6,n-6):
        base=np.median(np.r_[lum[i-6:i-2],lum[i+3:i+7]]); bs=np.median(np.r_[sat[i-6:i-2],sat[i+3:i+7]])
        if lum[i]-base>50 or (bs>20 and sat[i]<0.3*bs) : flashes.append(i)
    groups=[]
    for i in flashes:
        if groups and i-groups[-1][1]<=3: groups[-1][1]=i
        else: groups.append([i,i])
    still=diff<1.0
    runs=[];s=None
    for i in range(1,n):
        if still[i] and s is None: s=i
        if not still[i] and s is not None:
            if i-s>=int(fps*0.25): runs.append((round(s/fps,2),round((i-s)/fps,2)))
            s=None
    lens=np.diff([0]+cuts+[n])/fps
    name=path.split('/')[-1]
    print(f'== {name} fps={fps} frames={n} dur={n/fps:.1f}s')
    print(f'   cuts={len(cuts)} shots={len(lens)} shot_s median={np.median(lens):.2f} min={lens.min():.2f} max={lens.max():.2f}')
    print('   cut times', [round(c/fps,2) for c in cuts])
    print('   flash/impact groups (start s, frames):', [(round(x/fps,2),y-x+1) for x,y in groups][:20])
    print('   still>=0.25s:',len(runs),runs[:8], ' repeated-frame share=%.2f'%(np.mean(diff[1:]<0.6)))
    print('   motion diff median=%.1f p10=%.1f p90=%.1f'%(np.median(diff[1:]),np.percentile(diff[1:],10),np.percentile(diff[1:],90)))
