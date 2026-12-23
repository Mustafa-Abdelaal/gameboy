# global frame-to-frame shift (phase correlation), as % of frame height
import sys,subprocess
import numpy as np
ff=sys.argv[1]; W,H=320,180
def load(p):
    raw=subprocess.run([ff,'-v','error','-i',p,'-vf',f'scale={W}:{H}','-f','rawvideo','-pix_fmt','gray','-'],capture_output=True).stdout
    return np.frombuffer(raw,np.uint8).reshape(-1,H,W).astype(np.float32)
win=np.outer(np.hanning(H),np.hanning(W))
def shift(a,b):
    A=np.fft.rfft2((a-a.mean())*win); B=np.fft.rfft2((b-b.mean())*win)
    R=A*np.conj(B); R/=np.abs(R)+1e-6; c=np.fft.irfft2(R,s=(H,W))
    y,x=np.unravel_index(np.argmax(c),c.shape); q=c.max()
    return ((x+W//2)%W-W//2)/H*100, ((y+H//2)%H-H//2)/H*100, q
for spec in sys.argv[2:]:
    p,s,e=spec.split(':'); a=load(p)
    print(p, 'frames',s,e)
    print('  '+' '.join('%d:(%+.1f,%+.1f q%.2f)'%(i,*shift(a[i],a[i-1])) for i in range(int(s),int(e))))
